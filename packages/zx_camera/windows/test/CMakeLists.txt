# The tests of the Windows plugin's own logic, which needs no camera:
#
#   cmake -S windows/test -B build/windows && cmake --build build/windows
#   ctest --test-dir build/windows -C Debug --output-on-failure
cmake_minimum_required(VERSION 3.20)
project(zx_camera_windows_tests CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_executable(windows_test windows_test.cpp ../mode_choice.cpp ../nv12.cpp)
target_include_directories(windows_test PRIVATE .. ../../src/include ../../src/test)
target_compile_options(windows_test PRIVATE /W4 /WX /utf-8)

enable_testing()
add_test(NAME windows COMMAND windows_test)
