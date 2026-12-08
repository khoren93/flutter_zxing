# The tests of the Linux plugin's own logic, which needs no camera:
#
#   cmake -S linux/test -B build/linux && cmake --build build/linux
#   ctest --test-dir build/linux --output-on-failure
#
# or `make linux-test`. -DSANITIZE=address,undefined builds them with
# sanitizers. Those of PipeWire are built where its headers are.
cmake_minimum_required(VERSION 3.20)
project(zx_camera_linux_tests C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(SANITIZE "" CACHE STRING "Sanitizers, as -fsanitize takes them")
if(SANITIZE)
  add_compile_options(-fsanitize=${SANITIZE} -fno-omit-frame-pointer -g
                      -fno-sanitize-recover=all)
  add_link_options(-fsanitize=${SANITIZE})
endif()

find_package(PkgConfig REQUIRED)
pkg_check_modules(JPEG REQUIRED IMPORTED_TARGET libjpeg)
# For the types of the messages only: nothing of GTK is linked.
pkg_check_modules(GTK REQUIRED gtk+-3.0)
# D-Bus, for the portal the permissions of a Flatpak app come from.
pkg_check_modules(GIO REQUIRED IMPORTED_TARGET gio-unix-2.0)
set(FLUTTER_LINUX_HEADERS "" CACHE PATH
  "The folder with flutter_linux/, of the engine's artifacts")
if(NOT FLUTTER_LINUX_HEADERS)
  find_program(FLUTTER flutter REQUIRED)
  get_filename_component(FLUTTER_BIN "${FLUTTER}" REALPATH)
  get_filename_component(FLUTTER_BIN "${FLUTTER_BIN}" DIRECTORY)
  file(GLOB FLUTTER_LINUX_HEADERS LIST_DIRECTORIES true
    "${FLUTTER_BIN}/cache/artifacts/engine/linux-*/flutter_linux")
  list(GET FLUTTER_LINUX_HEADERS 0 FLUTTER_LINUX_HEADERS)
  get_filename_component(FLUTTER_LINUX_HEADERS "${FLUTTER_LINUX_HEADERS}"
    DIRECTORY)
endif()

# The core, which reads the frames as the app's does.
find_package(Threads REQUIRED)
add_library(zxc STATIC ../../src/zxc_camera.c ../../src/zxc_image.c
  ../../src/zxc_os.c ../../src/zxc_task.c)
set_target_properties(zxc PROPERTIES C_STANDARD 11 C_EXTENSIONS OFF)
target_include_directories(zxc PUBLIC ../../src ../../src/include)
target_link_libraries(zxc PUBLIC Threads::Threads)

add_executable(linux_test linux_test.cc ../mode_choice.cc ../pixels.cc
  ../permission.cc ../portal.cc)
target_include_directories(linux_test PRIVATE .. ../../src/test
  ${FLUTTER_LINUX_HEADERS} ${GTK_INCLUDE_DIRS})
target_compile_options(linux_test PRIVATE -Wall -Wextra -Werror)
target_link_libraries(linux_test PRIVATE zxc PkgConfig::JPEG PkgConfig::GIO)

enable_testing()
add_test(NAME linux COMMAND linux_test)

# What PipeWire tells, read: only with its headers, as the plugin.
pkg_check_modules(PIPEWIRE QUIET libpipewire-0.3)
if(PIPEWIRE_FOUND)
  add_executable(pipewire_test pipewire_test.cc ../spa_formats.cc
    ../mode_choice.cc ../pixels.cc)
  target_include_directories(pipewire_test PRIVATE .. ../../src/test
    ${PIPEWIRE_INCLUDE_DIRS} ${FLUTTER_LINUX_HEADERS} ${GTK_INCLUDE_DIRS})
  target_compile_options(pipewire_test PRIVATE -Wall -Wextra -Werror
    ${PIPEWIRE_CFLAGS_OTHER})
  target_link_libraries(pipewire_test PRIVATE zxc PkgConfig::JPEG)
  add_test(NAME pipewire COMMAND pipewire_test)
else()
  message(STATUS "No libpipewire-0.3 headers: no tests of PipeWire")
endif()
