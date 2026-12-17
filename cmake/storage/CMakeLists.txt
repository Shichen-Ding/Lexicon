cmake_minimum_required(VERSION 3.22)
project(LexiconStorage LANGUAGES C CXX)
include(FetchContent)
if(POLICY CMP0135)
    cmake_policy(SET CMP0135 NEW)
endif()
set(BROTLI_BUNDLED_MODE OFF)
set(MSGPACK_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)

set(CMAKE_AUTOMOC OFF)
set(CMAKE_AUTORCC OFF)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(BUILD_SHARED_LIBS OFF)
set(BROTLI_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_SHARED OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_PROGRAMS OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(ZSTD_MULTITHREAD_SUPPORT OFF CACHE BOOL "" FORCE)
set(ZSTD_BUILD_CONTRIB OFF CACHE BOOL "" FORCE)

FetchContent_Declare(brotli
    URL https://github.com/google/brotli/archive/v1.2.1.tar.gz
    URL_HASH SHA256=98d35d11a78dc453aebb7d10c3748f3f73ff78c8267c0dc697b8631f67bf7e8f)
FetchContent_Declare(msgpack
    URL https://github.com/msgpack/msgpack-c/archive/refs/tags/c-7.0.0.tar.gz
    URL_HASH SHA256=32a815a282f7cd2cd1bf832ea9c3becd7ccd0fa50ca76b79ae241eddd560b11b)
FetchContent_Declare(zstd
    URL https://github.com/facebook/zstd/archive/refs/tags/v1.5.7.tar.gz
    URL_HASH SHA256=37d7284556b20954e56e1ca85b80226768902e2edabd3b649e9e72c0c9012ee3
    SOURCE_SUBDIR build/cmake)
FetchContent_MakeAvailable(brotli msgpack zstd)
