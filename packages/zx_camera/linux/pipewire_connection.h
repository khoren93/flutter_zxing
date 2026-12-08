#ifndef ZX_CAMERA_PIPEWIRE_CONNECTION_H_
#define ZX_CAMERA_PIPEWIRE_CONNECTION_H_

#include <functional>
#include <map>
#include <memory>
#include <string>
#include <vector>

#include "devices.h"
#include "pipewire.h"
#include "pipewire_api.h"

namespace zx_camera {

/// The connection to PipeWire, through libpipewire. Its own thread runs what
/// PipeWire tells.
class PipeWireConnection : public PipeWire {
 public:
  static std::shared_ptr<PipeWireConnection> Open(
      int fd, Which which, std::function<void()> on_change);
  ~PipeWireConnection() override;

  PipeWireConnection(const PipeWireConnection&) = delete;
  PipeWireConnection& operator=(const PipeWireConnection&) = delete;

  std::vector<Device> Cameras() override;
  bool IsConnected() override;

  const PipeWireApi* api() const { return api_; }
  pw_thread_loop* loop() const { return loop_; }
  /// Under the lock of the loop.
  pw_core* core() const { return core_; }

 private:
  struct Node;

  PipeWireConnection(const PipeWireApi* api, Which which,
                     std::function<void()> on_change);

  // On PipeWire's thread.
  static void OnGlobal(void* data, uint32_t id, uint32_t permissions,
                       const char* type, uint32_t version,
                       const spa_dict* props);
  static void OnGlobalRemove(void* data, uint32_t id);
  static void OnCoreDone(void* data, uint32_t id, int seq);
  static void OnCoreError(void* data, uint32_t id, int seq, int res,
                          const char* message);
  static void OnNodeInfo(void* data, const pw_node_info* info);
  static void OnNodeParam(void* data, int seq, uint32_t id, uint32_t index,
                          uint32_t next, const spa_pod* param);
  static void OnProxyDone(void* data, int seq);
  bool IsWanted(const Node& node) const;
  Device DeviceOf(const Node& node) const;
  void Changed();

  const PipeWireApi* const api_;
  const Which which_;
  const std::function<void()> on_change_;
  pw_thread_loop* loop_ = nullptr;
  pw_context* context_ = nullptr;

  // Under the lock of the loop.
  pw_core* core_ = nullptr;
  pw_registry* registry_ = nullptr;
  spa_hook core_listener_ = {};
  spa_hook registry_listener_ = {};
  int listed_seq_ = -1;
  bool listed_ = false;
  bool connected_ = false;
  std::map<uint32_t, std::unique_ptr<Node>> nodes_;
};

}  // namespace zx_camera

#endif  // ZX_CAMERA_PIPEWIRE_CONNECTION_H_
