#include "pipewire_connection.h"

#include <spa/param/param.h>
#include <spa/utils/dict.h>
#include <unistd.h>

#include <algorithm>
#include <cctype>
#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <utility>

#include "spa_formats.h"

namespace zx_camera {

namespace {

/// How long to wait for the formats of cameras that just came.
constexpr int64_t kListingNs = 2000000000;

}  // namespace

struct PipeWireConnection::Node {
  PipeWireConnection* owner = nullptr;
  uint32_t id = 0;
  pw_proxy* proxy = nullptr;
  spa_hook node_listener = {};
  spa_hook proxy_listener = {};
  std::map<std::string, std::string> props;
  /// Its props came: whether it is a camera is known.
  bool known = false;
  bool camera = false;
  /// Its formats came.
  bool ready = false;
  int seq = -1;
  std::vector<Format> formats;
  std::vector<Format> coming;

  /// Off the lists of its proxy before its memory goes, and the proxy with it.
  ~Node() {
    if (proxy == nullptr) return;
    spa_hook_remove(&node_listener);
    spa_hook_remove(&proxy_listener);
    owner->api_->pw_proxy_destroy(proxy);
  }

  std::string Prop(const char* key) const {
    const auto found = props.find(key);
    return found == props.end() ? std::string() : found->second;
  }
};

bool PipeWire::IsAvailable() { return PipeWireApi::Get() != nullptr; }

std::shared_ptr<PipeWire> PipeWire::Connect(int fd, Which which,
                                            std::function<void()> on_change) {
  return PipeWireConnection::Open(fd, which, std::move(on_change));
}

std::shared_ptr<PipeWireConnection> PipeWireConnection::Open(
    int fd, Which which, std::function<void()> on_change) {
  const PipeWireApi* api = PipeWireApi::Get();
  if (api == nullptr) {
    if (fd >= 0) close(fd);
    return nullptr;
  }
  std::shared_ptr<PipeWireConnection> pipewire(
      new PipeWireConnection(api, which, std::move(on_change)));
  pipewire->loop_ = api->pw_thread_loop_new("zx_camera_pw", nullptr);
  if (pipewire->loop_ == nullptr) {
    if (fd >= 0) close(fd);
    return nullptr;
  }
  pipewire->context_ = api->pw_context_new(
      api->pw_thread_loop_get_loop(pipewire->loop_), nullptr, 0);
  if (pipewire->context_ == nullptr ||
      api->pw_thread_loop_start(pipewire->loop_) != 0) {
    if (fd >= 0) close(fd);
    return nullptr;
  }
  PipeWireConnection* self = pipewire.get();
  LoopLock lock(api, self->loop_);
  self->core_ = fd >= 0
                    ? api->pw_context_connect_fd(self->context_, fd, nullptr, 0)
                    : api->pw_context_connect(self->context_, nullptr, 0);
  if (self->core_ == nullptr) return nullptr;
  self->connected_ = true;

  static pw_core_events core_events = [] {
    pw_core_events events = {};
    events.version = PW_VERSION_CORE_EVENTS;
    events.done = OnCoreDone;
    events.error = OnCoreError;
    return events;
  }();
  pw_core_add_listener(self->core_, &self->core_listener_, &core_events, self);
  self->registry_ = pw_core_get_registry(self->core_, PW_VERSION_REGISTRY, 0);
  static pw_registry_events registry_events = [] {
    pw_registry_events events = {};
    events.version = PW_VERSION_REGISTRY_EVENTS;
    events.global = OnGlobal;
    events.global_remove = OnGlobalRemove;
    return events;
  }();
  pw_registry_add_listener(self->registry_, &self->registry_listener_,
                           &registry_events, self);
  // When it is done, every node that is there now has been told.
  self->listed_seq_ = pw_core_sync(self->core_, PW_ID_CORE, 0);
  return pipewire;
}

PipeWireConnection::PipeWireConnection(const PipeWireApi* api, Which which,
                                       std::function<void()> on_change)
    : api_(api), which_(which), on_change_(std::move(on_change)) {}

PipeWireConnection::~PipeWireConnection() {
  if (loop_ != nullptr) api_->pw_thread_loop_stop(loop_);
  // Nothing runs on its thread any more.
  nodes_.clear();
  if (registry_ != nullptr) {
    spa_hook_remove(&registry_listener_);
    api_->pw_proxy_destroy(reinterpret_cast<pw_proxy*>(registry_));
  }
  if (core_ != nullptr) {
    spa_hook_remove(&core_listener_);
    api_->pw_core_disconnect(core_);
  }
  if (context_ != nullptr) api_->pw_context_destroy(context_);
  if (loop_ != nullptr) api_->pw_thread_loop_destroy(loop_);
}

bool PipeWireConnection::IsConnected() {
  LoopLock lock(api_, loop_);
  return connected_;
}

std::vector<Device> PipeWireConnection::Cameras() {
  LoopLock lock(api_, loop_);
  timespec deadline;
  api_->pw_thread_loop_get_time(loop_, &deadline, kListingNs);
  const auto settled = [this] {
    if (!connected_) return true;
    if (!listed_) return false;
    return std::all_of(nodes_.begin(), nodes_.end(), [](const auto& entry) {
      const Node& node = *entry.second;
      return node.known && (!node.camera || node.ready);
    });
  };
  while (!settled()) {
    if (api_->pw_thread_loop_timed_wait_full(loop_, &deadline) != 0) break;
  }
  if (!connected_) return {};
  std::vector<const Node*> cameras;
  for (const auto& [id, node] : nodes_) {
    // As of V4L2: not those without frames the plugin reads.
    if (node->camera && node->ready && !node->formats.empty()) {
      cameras.push_back(node.get());
    }
  }
  // The session's default first, as WirePlumber ranks them.
  std::stable_sort(cameras.begin(), cameras.end(), [](auto* a, auto* b) {
    return std::atoi(a->Prop("priority.session").c_str()) >
           std::atoi(b->Prop("priority.session").c_str());
  });
  std::vector<Device> devices;
  std::map<std::string, int> seen;
  for (const Node* node : cameras) {
    Device device = DeviceOf(*node);
    const int index = seen[device.id]++;
    if (index > 0) device.id += "#" + std::to_string(index);
    devices.push_back(std::move(device));
  }
  return devices;
}

bool PipeWireConnection::IsWanted(const Node& node) const {
  if (node.Prop(PW_KEY_MEDIA_CLASS) != "Video/Source" ||
      node.Prop(PW_KEY_MEDIA_ROLE) != "Camera") {
    return false;
  }
  if (which_ == Which::kAll) return true;
  return node.Prop("device.api") == "libcamera" &&
         !IsLibcameraUvc(node.Prop("api.libcamera.path"));
}

Device PipeWireConnection::DeviceOf(const Node& node) const {
  Device device;
  device.node = node.Prop(PW_KEY_NODE_NAME);
  // A camera of V4L2 that the portal gives: by its connection, as without it.
  const std::string bus = node.Prop("api.v4l2.cap.bus_info");
  device.id = !bus.empty() ? bus : "pipewire:" + device.node;
  for (const char* key : {"api.v4l2.cap.card", PW_KEY_NODE_DESCRIPTION,
                          PW_KEY_NODE_NICK, PW_KEY_NODE_NAME}) {
    device.name = node.Prop(key);
    if (!device.name.empty()) break;
  }
  const std::string location = node.Prop("api.libcamera.location");
  const std::string path = node.Prop("api.v4l2.path");
  if (location == "front") {
    device.facing = ZX_CAMERA_FACING_MESSAGE_FRONT;
  } else if (location == "back") {
    device.facing = ZX_CAMERA_FACING_MESSAGE_BACK;
  } else if (path.rfind("/dev/", 0) == 0) {
    device.facing = devices::FacingOfNode(path.substr(5));
  } else {
    device.facing = ZX_CAMERA_FACING_MESSAGE_EXTERNAL;
  }
  device.formats = node.formats;
  return device;
}

void PipeWireConnection::Changed() {
  api_->pw_thread_loop_signal(loop_, false);
  if (on_change_) on_change_();
}

void PipeWireConnection::OnGlobal(void* data, uint32_t id, uint32_t,
                                  const char* type, uint32_t,
                                  const spa_dict* props) {
  auto* self = static_cast<PipeWireConnection*>(data);
  if (std::strcmp(type, PW_TYPE_INTERFACE_Node) != 0 || props == nullptr) {
    return;
  }
  const char* media_class = spa_dict_lookup(props, PW_KEY_MEDIA_CLASS);
  if (media_class == nullptr || std::strcmp(media_class, "Video/Source") != 0) {
    return;
  }
  // One announced again, as a client of the portal gets its permissions after
  // it connected: bound anew.
  self->nodes_.erase(id);
  auto node = std::make_unique<Node>();
  node->owner = self;
  node->id = id;
  node->proxy = static_cast<pw_proxy*>(pw_registry_bind(
      self->registry_, id, PW_TYPE_INTERFACE_Node, PW_VERSION_NODE, 0));
  if (node->proxy == nullptr) return;
  static pw_node_events node_events = [] {
    pw_node_events events = {};
    events.version = PW_VERSION_NODE_EVENTS;
    events.info = OnNodeInfo;
    events.param = OnNodeParam;
    return events;
  }();
  static pw_proxy_events proxy_events = [] {
    pw_proxy_events events = {};
    events.version = PW_VERSION_PROXY_EVENTS;
    events.done = OnProxyDone;
    return events;
  }();
  pw_node_add_listener(reinterpret_cast<pw_node*>(node->proxy),
                       &node->node_listener, &node_events, node.get());
  self->api_->pw_proxy_add_listener(node->proxy, &node->proxy_listener,
                                    &proxy_events, node.get());
  self->nodes_[id] = std::move(node);
}

void PipeWireConnection::OnGlobalRemove(void* data, uint32_t id) {
  auto* self = static_cast<PipeWireConnection*>(data);
  const auto found = self->nodes_.find(id);
  if (found == self->nodes_.end()) return;
  Node& node = *found->second;
  const bool was_camera = node.camera && node.ready;
  self->nodes_.erase(found);
  if (was_camera) {
    self->Changed();
  } else {
    self->api_->pw_thread_loop_signal(self->loop_, false);
  }
}

void PipeWireConnection::OnCoreDone(void* data, uint32_t id, int seq) {
  auto* self = static_cast<PipeWireConnection*>(data);
  if (id == PW_ID_CORE && seq == self->listed_seq_) {
    self->listed_ = true;
    self->api_->pw_thread_loop_signal(self->loop_, false);
  }
}

void PipeWireConnection::OnCoreError(void* data, uint32_t id, int, int res,
                                     const char*) {
  auto* self = static_cast<PipeWireConnection*>(data);
  // Of the connection itself: the daemon is gone, or the portal closed it.
  if (id == PW_ID_CORE && res == -EPIPE && self->connected_) {
    self->connected_ = false;
    self->Changed();
  }
}

void PipeWireConnection::OnNodeInfo(void* data, const pw_node_info* info) {
  auto* node = static_cast<Node*>(data);
  PipeWireConnection* self = node->owner;
  if ((info->change_mask & PW_NODE_CHANGE_MASK_PROPS) != 0 &&
      info->props != nullptr) {
    const spa_dict_item* item;
    spa_dict_for_each(item, info->props) {
      node->props[item->key] = item->value != nullptr ? item->value : "";
    }
  }
  if (node->known) return;
  node->known = true;
  node->camera = self->IsWanted(*node);
  if (!node->camera) {
    self->api_->pw_thread_loop_signal(self->loop_, false);
    return;
  }
  // Its formats, and then a sync: when it is done, they all came.
  pw_node_enum_params(reinterpret_cast<pw_node*>(node->proxy), 0,
                      SPA_PARAM_EnumFormat, 0, UINT32_MAX, nullptr);
  node->seq = self->api_->pw_proxy_sync(node->proxy, 0);
}

void PipeWireConnection::OnNodeParam(void* data, int, uint32_t id, uint32_t,
                                     uint32_t, const spa_pod* param) {
  auto* node = static_cast<Node*>(data);
  if (id == SPA_PARAM_EnumFormat) ReadEnumFormat(param, &node->coming);
}

void PipeWireConnection::OnProxyDone(void* data, int seq) {
  auto* node = static_cast<Node*>(data);
  if (seq != node->seq || node->ready) return;
  node->formats = std::move(node->coming);
  node->coming.clear();
  node->ready = true;
  node->owner->Changed();
}

}  // namespace zx_camera
