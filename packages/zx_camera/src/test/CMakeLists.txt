# The tests of the core, for the computer they are built on:
#
#   cmake -S src/test -B build/core && cmake --build build/core
#   ctest --test-dir build/core --output-on-failure
#
# -DSANITIZE=address,undefined or -DSANITIZE=thread builds them with sanitizers.
cmake_minimum_required(VERSION 3.20)
project(zxc_tests C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release)
endif()

set(SANITIZE "" CACHE STRING "Sanitizers, as -fsanitize takes them")
if(SANITIZE)
  add_compile_options(-fsanitize=${SANITIZE} -fno-omit-frame-pointer -g
                      -fno-sanitize-recover=all)
  add_link_options(-fsanitize=${SANITIZE})
endif()

if(MSVC)
  add_compile_options(/W4 /utf-8)
else()
  add_compile_options(-Wall -Wextra -Wpedantic -Wshadow -Werror)
endif()

find_package(Threads REQUIRED)

add_library(zxc STATIC ../zxc_apple.c ../zxc_camera.c ../zxc_image.c ../zxc_os.c
                       ../zxc_task.c)
target_include_directories(zxc PUBLIC .. ../include)
target_link_libraries(zxc PUBLIC Threads::Threads)
if(NOT MSVC)
  target_compile_options(zxc PRIVATE -Wconversion -Wstrict-prototypes
                                     -Wmissing-prototypes)
endif()

# The header a processor needs, in the oldest languages, and the example of one.
add_library(zxc_header_c OBJECT zxc_header.c
                                ../../example/native/mean_brightness.c)
add_library(zxc_header_cpp OBJECT zxc_header.cpp)
foreach(header zxc_header_c zxc_header_cpp)
  target_include_directories(${header} PRIVATE ../include)
  set_target_properties(${header} PROPERTIES C_STANDARD 99 CXX_STANDARD 11
                                             CXX_EXTENSIONS OFF)
endforeach()

enable_testing()
set(tests processor core image stress)
if(APPLE)
  target_link_libraries(zxc PUBLIC "-framework CoreFoundation"
                                   "-framework CoreVideo")
  list(APPEND tests apple)
endif()
foreach(test ${tests})
  add_executable(zxc_${test}_test zxc_${test}_test.c)
  target_link_libraries(zxc_${test}_test PRIVATE zxc)
  if(NOT MSVC)
    target_link_libraries(zxc_${test}_test PRIVATE m)
  endif()
  add_test(NAME ${test} COMMAND zxc_${test}_test)
  set_tests_properties(${test} PROPERTIES TIMEOUT 300)
endforeach()

add_executable(zxc_cpp_test zxc_cpp_test.cpp)
target_link_libraries(zxc_cpp_test PRIVATE zxc)
add_test(NAME cpp COMMAND zxc_cpp_test)
