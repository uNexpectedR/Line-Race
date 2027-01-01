cmake_minimum_required(VERSION 3.14)
project(LineRaceCoreModule LANGUAGES CXX)

if(DEFINED ENV{LOGOS_MODULE_BUILDER_ROOT})
    include($ENV{LOGOS_MODULE_BUILDER_ROOT}/cmake/LogosModule.cmake)
else()
    message(FATAL_ERROR "LogosModule.cmake not found. Set LOGOS_MODULE_BUILDER_ROOT.")
endif()

# rt/ is gamekit's real-time SDK, gk/ its connection to Logos Messaging. Both are copies, see README.md.
file(GLOB RT_SOURCES CONFIGURE_DEPENDS rt/*.cpp rt/*.h)
file(GLOB GK_SOURCES CONFIGURE_DEPENDS gk/*.cpp gk/*.h gk/*.hpp)
logos_module(
    NAME line_race_core
    SOURCES
        src/line_race_core_impl.h src/line_race_core_impl.cpp
        src/game.h src/game.cpp src/search.h src/race.h src/race.cpp src/standings.h src/standings.cpp
        src/sound.h src/sound.cpp src/speaker.h src/speaker.cpp src/base64.cpp
        ${RT_SOURCES} ${GK_SOURCES}
    INCLUDE_DIRS src rt gk lib
    EXTERNAL_LIBS libp2p
)
find_path(SODIUM_INCLUDE_DIR sodium.h REQUIRED)
find_library(SODIUM_LIBRARY NAMES sodium libsodium REQUIRED)
target_include_directories(line_race_core_module_plugin PRIVATE ${SODIUM_INCLUDE_DIR})
target_link_libraries(line_race_core_module_plugin PRIVATE ${SODIUM_LIBRARY} tinycbor ${CMAKE_DL_LIBS})
if(APPLE)      # the sound; on Linux PulseAudio or ALSA is loaded when it is there
    target_link_libraries(line_race_core_module_plugin PRIVATE "-framework AudioToolbox")
endif()
