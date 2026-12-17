cmake_minimum_required(VERSION 3.25)
project(Backtest LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON CACHE BOOL "Export the compilation database")

option(BACKTEST_BUILD_BENCHMARKS "Build performance benchmarks" OFF)
option(BACKTEST_WARNINGS_AS_ERRORS "Treat project warnings as errors" OFF)
option(BACKTEST_ASAN_UBSAN "Enable address and undefined behavior sanitizers" OFF)
option(BACKTEST_TSAN "Enable the thread sanitizer" OFF)

include(CTest)
include(cmake/ProjectOptions.cmake)
include(cmake/Dependencies.cmake)

# Add each subdirectory with its first real target.
