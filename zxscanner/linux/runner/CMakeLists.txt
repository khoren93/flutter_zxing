cmake_minimum_required(VERSION 3.13)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME}
  "desktop_menu.cc"
  "main.cc"
  "my_application.cc"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the application ID.
add_definitions(-DAPPLICATION_ID="${APPLICATION_ID}")

# Add dependency libraries. Add any application-specific dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter)
target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::GTK)

# The tray icon (desktop_menu.cc) needs AppIndicator at build time
# (libayatana-appindicator3-dev, or the older libappindicator3-dev). Without
# it the app builds and runs, with no tray icon.
pkg_check_modules(AYATANA_APPINDICATOR QUIET IMPORTED_TARGET
  ayatana-appindicator3-0.1)
pkg_check_modules(APPINDICATOR QUIET IMPORTED_TARGET appindicator3-0.1)
if(AYATANA_APPINDICATOR_FOUND)
  target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::AYATANA_APPINDICATOR)
  target_compile_definitions(${BINARY_NAME} PRIVATE HAVE_AYATANA_APPINDICATOR)
elseif(APPINDICATOR_FOUND)
  target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::APPINDICATOR)
  target_compile_definitions(${BINARY_NAME} PRIVATE HAVE_APPINDICATOR)
else()
  message(STATUS "AppIndicator not found: ZXScanner builds without its tray icon")
endif()

# The system-wide keys Ctrl+Alt+S and Ctrl+Alt+V, on X11 only.
pkg_check_modules(ZXS_X11 QUIET IMPORTED_TARGET x11 gtk+-x11-3.0)
if(ZXS_X11_FOUND)
  target_link_libraries(${BINARY_NAME} PRIVATE PkgConfig::ZXS_X11)
  target_compile_definitions(${BINARY_NAME} PRIVATE HAVE_X11)
else()
  message(STATUS "X11 not found: ZXScanner builds without system-wide keys")
endif()

# AppIndicator's headers may warn that parts of GTK are deprecated; those
# stay warnings.
set_source_files_properties("desktop_menu.cc" PROPERTIES
  COMPILE_OPTIONS "-Wno-deprecated-declarations;-Wno-error=cpp")

target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")
