# The tests of the Linux plugin's own logic, which needs no camera:
#
#   cmake -S linux/test -B build/linux && cmake --build build/linux
#   ctest --test-dir build/linux --output-on-failure
cmake_minimum_required(VERSION 3.20)
project(zx_camera_linux_tests C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(PkgConfig REQUIRED)
pkg_check_modules(JPEG REQUIRED IMPORTED_TARGET libjpeg)
# For the types of the messages only: nothing of GTK is linked.
pkg_check_modules(GTK REQUIRED gtk+-3.0)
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
  ../permission.cc)
target_include_directories(linux_test PRIVATE .. ../../src/test
  ${FLUTTER_LINUX_HEADERS} ${GTK_INCLUDE_DIRS})
target_compile_options(linux_test PRIVATE -Wall -Wextra -Werror)
target_link_libraries(linux_test PRIVATE zxc PkgConfig::JPEG)

enable_testing()
add_test(NAME linux COMMAND linux_test)
