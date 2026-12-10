# The engine's zx_camera processor (fzx_camera.cpp) on zx_camera's core, for
# the sanitizers: frames from one thread, messages and results from another.
# Apps never use it; `make camera-tsan` runs it:
#
#   cmake -S native/test -B build/native-test -DSANITIZE=thread
#   cmake --build build/native-test && ctest --test-dir build/native-test
cmake_minimum_required(VERSION 3.20)
project(fzx_tests C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 20)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE RelWithDebInfo)
endif()

set(SANITIZE "" CACHE STRING "Sanitizers, as -fsanitize takes them")
if(SANITIZE)
  add_compile_options(-fsanitize=${SANITIZE} -fno-omit-frame-pointer -g
                      -fno-sanitize-recover=all)
  add_link_options(-fsanitize=${SANITIZE})
endif()

set(ROOT ${CMAKE_CURRENT_SOURCE_DIR}/../..)
set(ZXC ${ROOT}/packages/zx_camera/src)

# zxing-cpp as native/CMakeLists.txt builds it.
set(ZXING_READERS ON CACHE BOOL "" FORCE)
set(ZXING_WRITERS NEW CACHE STRING "" FORCE)
set(ZXING_C_API OFF CACHE BOOL "" FORCE)
set(ZXING_EXPERIMENTAL_API OFF CACHE BOOL "" FORCE)
set(BUILD_SHARED_LIBS OFF)
add_subdirectory(${ROOT}/third_party/zxing-cpp/core ${CMAKE_BINARY_DIR}/zxing)

find_package(Threads REQUIRED)
add_library(zxc STATIC ${ZXC}/zxc_apple.c ${ZXC}/zxc_camera.c
                       ${ZXC}/zxc_image.c ${ZXC}/zxc_os.c ${ZXC}/zxc_task.c)
target_include_directories(zxc PUBLIC ${ZXC} ${ZXC}/include)
target_link_libraries(zxc PUBLIC Threads::Threads)
if(APPLE)
  target_link_libraries(zxc PUBLIC "-framework CoreFoundation"
                                   "-framework CoreVideo")
endif()

add_executable(fzx_camera_test fzx_camera_test.cpp ../fzx.cpp
                               ../fzx_camera.cpp)
target_include_directories(fzx_camera_test PRIVATE .. ${ROOT}/third_party/stb)
target_compile_definitions(fzx_camera_test PRIVATE ZXING_INTERNAL)
target_link_libraries(fzx_camera_test PRIVATE ZXing::ZXing zxc)

enable_testing()
add_test(NAME fzx_camera
         COMMAND fzx_camera_test
                 ${ROOT}/third_party/zxing-cpp/test/samples/qrcode-2/33.png)
set_tests_properties(fzx_camera PROPERTIES TIMEOUT 600)
