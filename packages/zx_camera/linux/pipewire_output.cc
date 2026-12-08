#include "pipewire_output.h"

#include <spa/buffer/buffer.h>
#include <spa/param/buffers.h>
#include <spa/pod/builder.h>

#include <algorithm>
#include <cctype>
#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <utility>

#include "spa_formats.h"

namespace zx_camera {

namespace {

/// Buffers of the stream: some for the camera to fill while one is read.
constexpr int kBuffers = 4;

}  // namespace

std::unique_ptr<Output> NewPipeWireOutput(
    std::shared_ptr<PipeWire> pipewire, const Core* core, zxc_session* session,
    std::shared_ptr<PreviewTexture> texture, bool mirrored,
    Output::Listener listener) {
  return std::make_unique<PipeWireOutput>(
      std::static_pointer_cast<PipeWireConnection>(std::move(pipewire)), core,
      session, std::move(texture), mirrored, std::move(listener));
}

PipeWireOutput::PipeWireOutput(std::shared_ptr<PipeWireConnection> pipewire,
                               const Core* core, zxc_session* session,
                               std::shared_ptr<PreviewTexture> texture,
                               bool mirrored, Listener listener)
    : pipewire_(std::move(pipewire)),
      sink_(core, session, std::move(texture), mirrored, std::move(listener)) {}

PipeWireOutput::~PipeWireOutput() { Stop(); }

int PipeWireOutput::Start(const Device& device, const Format& format,
                          double rate, std::function<void()> on_first,
                          std::function<void(int error)> on_error,
                          std::string* doing, int32_t* width, int32_t* height) {
  Stop();
  if (ended_) return EINVAL;
  *doing = device.name + " cannot be opened";
  if (!pipewire_->IsConnected()) return ENODEV;
  const PipeWireApi* api = pipewire_->api();
  sink_.Arm(std::move(on_first), std::move(on_error));
  int error = 0;
  {
    LoopLock lock(api, pipewire_->loop());
    pw_properties* props = api->pw_properties_new(
        PW_KEY_MEDIA_TYPE, "Video", PW_KEY_MEDIA_CATEGORY, "Capture",
        PW_KEY_MEDIA_ROLE, "Camera", PW_KEY_TARGET_OBJECT, device.node.c_str(),
        // That one, or none: not another camera when it goes.
        "node.dont-fallback", "true", "node.dont-reconnect", "true", nullptr);
    stream_ = api->pw_stream_new(pipewire_->core(), "zx_camera", props);
    if (stream_ == nullptr) {
      error = errno != 0 ? errno : ENOMEM;
    } else {
      static pw_stream_events events = [] {
        pw_stream_events e = {};
        e.version = PW_VERSION_STREAM_EVENTS;
        e.state_changed = OnStateChanged;
        e.param_changed = OnParamChanged;
        e.process = OnProcess;
        return e;
      }();
      api->pw_stream_add_listener(stream_, &stream_listener_, &events, this);
      uint8_t memory[1024];
      spa_pod_builder builder = SPA_POD_BUILDER_INIT(memory, sizeof memory);
      const spa_pod* params[1] = {BuildFormat(&builder, format, rate)};
      *doing = device.name + " refuses the format";
      const int result = api->pw_stream_connect(
          stream_, PW_DIRECTION_INPUT, PW_ID_ANY,
          static_cast<pw_stream_flags>(PW_STREAM_FLAG_AUTOCONNECT |
                                       PW_STREAM_FLAG_MAP_BUFFERS |
                                       PW_STREAM_FLAG_DONT_RECONNECT),
          params, 1);
      if (result < 0) error = -result;
    }
  }
  if (error != 0) {
    Stop();
    return error;
  }
  *width = format.width;
  *height = format.height;
  return 0;
}

void PipeWireOutput::Stop() {
  sink_.Silence();
  if (stream_ != nullptr) {
    const PipeWireApi* api = pipewire_->api();
    LoopLock lock(api, pipewire_->loop());
    spa_hook_remove(&stream_listener_);
    api->pw_stream_disconnect(stream_);
    api->pw_stream_destroy(stream_);
    stream_ = nullptr;
    has_layout_ = false;
    was_on_ = false;
  }
  sink_.Disarm();
}

void PipeWireOutput::End() {
  Stop();
  ended_ = true;
  sink_.End();
}

void PipeWireOutput::Want(bool wanted) { sink_.Want(wanted); }

void PipeWireOutput::OnStateChanged(void* data, pw_stream_state,
                                    pw_stream_state state, const char* error) {
  auto* self = static_cast<PipeWireOutput*>(data);
  switch (state) {
    case PW_STREAM_STATE_ERROR:
      self->sink_.Fail(ErrnoOfPipeWire(error));
      break;
    case PW_STREAM_STATE_STREAMING:
      self->was_on_ = true;
      break;
    case PW_STREAM_STATE_UNCONNECTED:
      // Its node went.
      if (self->was_on_) self->sink_.Fail(ENODEV);
      break;
    default:
      break;
  }
}

void PipeWireOutput::OnParamChanged(void* data, uint32_t id,
                                    const spa_pod* param) {
  auto* self = static_cast<PipeWireOutput*>(data);
  if (id != SPA_PARAM_Format || param == nullptr) return;
  self->has_layout_ = ReadFormat(param, &self->layout_);
  if (!self->has_layout_) {
    self->sink_.Fail(EINVAL);
    return;
  }
  // Buffers in memory that can be read: not those only the GPU reads.
  uint8_t memory[256];
  spa_pod_builder builder = SPA_POD_BUILDER_INIT(memory, sizeof memory);
  const spa_pod* params[1] = {
      static_cast<const spa_pod*>(spa_pod_builder_add_object(
          &builder, SPA_TYPE_OBJECT_ParamBuffers, SPA_PARAM_Buffers,
          SPA_PARAM_BUFFERS_buffers, SPA_POD_CHOICE_RANGE_Int(kBuffers, 2, 16),
          SPA_PARAM_BUFFERS_dataType,
          SPA_POD_CHOICE_FLAGS_Int((1 << SPA_DATA_MemPtr) |
                                   (1 << SPA_DATA_MemFd) |
                                   (1 << SPA_DATA_DmaBuf))))};
  self->pipewire_->api()->pw_stream_update_params(self->stream_, params, 1);
}

void PipeWireOutput::OnProcess(void* data) {
  auto* self = static_cast<PipeWireOutput*>(data);
  const PipeWireApi* api = self->pipewire_->api();
  // The newest: those before it are late.
  pw_buffer* newest = nullptr;
  while (pw_buffer* buffer = api->pw_stream_dequeue_buffer(self->stream_)) {
    if (newest != nullptr) api->pw_stream_queue_buffer(self->stream_, newest);
    newest = buffer;
  }
  if (newest == nullptr) return;
  if (self->has_layout_ && newest->buffer != nullptr) {
    self->Deliver(*newest->buffer);
  }
  api->pw_stream_queue_buffer(self->stream_, newest);
}

void PipeWireOutput::Deliver(const spa_buffer& buffer) {
  const bool for_core = sink_.ForCore();
  zxc_frame frame = {};
  if (!sink_.has_preview() && !for_core) {
    sink_.Hand(&frame, false, nullptr, nullptr);
    return;
  }
  Layout layout = layout_;
  Bytes bytes[kMaxBuffers];
  const int count = static_cast<int>(
      std::min<uint32_t>(buffer.n_datas, static_cast<uint32_t>(kMaxBuffers)));
  bool readable = count > 0 && buffer.n_datas <= kMaxBuffers;
  for (int i = 0; readable && i < count; i++) {
    const spa_data& plane = buffer.datas[i];
    const spa_chunk* chunk = plane.chunk;
    if (plane.data == nullptr || chunk == nullptr ||
        (chunk->flags & SPA_CHUNK_FLAG_CORRUPTED) != 0 ||
        chunk->offset > plane.maxsize) {
      readable = false;
      break;
    }
    const uint32_t size =
        std::min<uint32_t>(chunk->size, plane.maxsize - chunk->offset);
    bytes[i] =
        Bytes{static_cast<const uint8_t*>(plane.data) + chunk->offset, size};
    layout.strides[i] = chunk->stride > 0 ? chunk->stride : 0;
  }
  if (readable && layout.strides[0] <= 0) {
    layout.strides[0] = DefaultStride(layout.pixel_format, layout.width);
  }
  if (readable && count > 1) {
    // A data for each plane.
    layout.pixel_format = InPlanesOf(layout.pixel_format);
    readable = layout.pixel_format != 0;
  }
  // A copy for the core, as it reads it or turned into what it reads.
  const size_t size = CopySize(layout);
  void* copy = nullptr;
  if (readable && size != 0) {
    copy = std::malloc(size);
    readable =
        copy != nullptr &&
        ReadFrame(layout, bytes, count, static_cast<uint8_t*>(copy), &frame);
  } else if (readable) {
    size_t total = 0;
    for (int i = 0; i < count; i++) total += bytes[i].used;
    copy = std::malloc(total);
    readable = copy != nullptr;
    size_t at = 0;
    for (int i = 0; readable && i < count; i++) {
      std::memcpy(static_cast<uint8_t*>(copy) + at, bytes[i].data,
                  bytes[i].used);
      bytes[i].data = static_cast<uint8_t*>(copy) + at;
      at += bytes[i].used;
    }
    readable = readable && ReadFrame(layout, bytes, count, nullptr, &frame);
  }
  if (!readable) {
    std::free(copy);
    sink_.Unreadable();
    return;
  }
  sink_.Hand(&frame, for_core, std::free, copy);
}

}  // namespace zx_camera
