# The Flutter tooling requires that developers have CMake 3.10 or later
# installed. You should not increase this version, as doing so will cause
# the plugin to fail to compile for some customers of the plugin.
cmake_minimum_required(VERSION 3.10)

# Project-level configuration.
set(PROJECT_NAME "zx_camera")
project(${PROJECT_NAME} LANGUAGES CXX)

# This value is used when generating builds using this plugin, so it must
# not be changed.
set(PLUGIN_NAME "zx_camera_plugin")

# Any new source files that you add to the plugin should be added here.
list(APPEND PLUGIN_SOURCES
  "camera.cc"
  "camera_error.cc"
  "camera_events.cc"
  "camera_host.cc"
  "core.cc"
  "devices.cc"
  "frame_output.cc"
  "messages.g.cc"
  "mode_choice.cc"
  "output.cc"
  "permission.cc"
  "pixels.cc"
  "portal.cc"
  "preview_texture.cc"
  "threads.cc"
  "zx_camera_plugin.cc"
)

# Cameras through PipeWire: those of the portal in the sandbox of Flatpak, and
# those that only libcamera drives. Only the headers are needed: libpipewire is
# loaded when the app runs, if it is there. Without them, none of those.
find_package(PkgConfig REQUIRED)
pkg_check_modules(ZX_CAMERA_PIPEWIRE QUIET libpipewire-0.3)
if(ZX_CAMERA_PIPEWIRE_FOUND)
  list(APPEND PLUGIN_SOURCES "pipewire_api.cc" "pipewire_connection.cc"
    "pipewire_output.cc" "spa_formats.cc")
else()
  message(STATUS "zx_camera: no libpipewire-0.3 headers, so no cameras of "
    "PipeWire: those of Flatpak's portal and of libcamera")
  list(APPEND PLUGIN_SOURCES "pipewire_none.cc")
endif()

# Define the plugin library target. Its name must not be changed (see comment
# on PLUGIN_NAME above).
add_library(${PLUGIN_NAME} SHARED
  ${PLUGIN_SOURCES}
)

# Apply a standard set of build settings that are configured in the
# application-level CMakeLists.txt. This can be removed for plugins that want
# full control over build settings.
apply_standard_settings(${PLUGIN_NAME})
target_compile_features(${PLUGIN_NAME} PRIVATE cxx_std_17)

# Symbols are hidden by default to reduce the chance of accidental conflicts
# between plugins. This should not be removed; any symbols that should be
# exported should be explicitly exported with the FLUTTER_PLUGIN_EXPORT macro.
set_target_properties(${PLUGIN_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden)
target_compile_definitions(${PLUGIN_NAME} PRIVATE FLUTTER_PLUGIN_IMPL)

# Source include directories and library dependencies. Add any plugin-specific
# dependencies here. The core, which a build hook builds into libzxc.so, is not
# linked: only its headers are shared. libjpeg decodes the frames of MJPEG.
find_package(Threads REQUIRED)
pkg_check_modules(ZX_CAMERA_JPEG REQUIRED IMPORTED_TARGET libjpeg)
target_include_directories(${PLUGIN_NAME} INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_include_directories(${PLUGIN_NAME} PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/../src"
  "${CMAKE_CURRENT_SOURCE_DIR}/../src/include")
if(ZX_CAMERA_PIPEWIRE_FOUND)
  target_include_directories(${PLUGIN_NAME} PRIVATE
    ${ZX_CAMERA_PIPEWIRE_INCLUDE_DIRS})
  target_compile_options(${PLUGIN_NAME} PRIVATE
    ${ZX_CAMERA_PIPEWIRE_CFLAGS_OTHER})
endif()
target_link_libraries(${PLUGIN_NAME} PRIVATE flutter PkgConfig::GTK
  PkgConfig::ZX_CAMERA_JPEG Threads::Threads ${CMAKE_DL_LIBS})

# List of absolute paths to libraries that should be bundled with the plugin.
# This list could contain prebuilt libraries, or libraries created by an
# external build triggered from this build file.
set(zx_camera_bundled_libraries
  ""
  PARENT_SCOPE
)
