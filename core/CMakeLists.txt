cmake_minimum_required(VERSION 3.14)
project(LineRaceCoreModule LANGUAGES CXX)

if(DEFINED ENV{LOGOS_MODULE_BUILDER_ROOT})
    include($ENV{LOGOS_MODULE_BUILDER_ROOT}/cmake/LogosModule.cmake)
else()
    message(FATAL_ERROR "LogosModule.cmake not found. Set LOGOS_MODULE_BUILDER_ROOT.")
endif()

# rt/ is gamekit's real-time SDK, gk/ the rest of it: scores, their check, Logos Messaging. Both are unedited copies.
file(GLOB RT_SOURCES CONFIGURE_DEPENDS rt/*.cpp rt/*.h)
file(GLOB GK_SOURCES CONFIGURE_DEPENDS gk/*.cpp gk/*.h gk/*.hpp)
# One setting of Delivery's node is ours: no peer search of its own, so that it starts without libp2p_module too
file(READ gk/delivery_node.cpp NODE)
set(NODE_WAS "else j[\"mode\"] = \"Edge\";")
string(FIND "${NODE}" "${NODE_WAS}" NODE_AT)
if(NODE_AT LESS 0)
    message(FATAL_ERROR "gk/delivery_node.cpp has changed: look at enableKadDiscovery again")
endif()
string(REPLACE "${NODE_WAS}" "else { j[\"mode\"] = \"Edge\"; j[\"enableKadDiscovery\"] = false; }" NODE "${NODE}")
file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/delivery_node.cpp "${NODE}")
list(FILTER GK_SOURCES EXCLUDE REGEX "/delivery_node\\.cpp$")
logos_module(
    NAME line_race_core
    SOURCES
        src/line_race_core_impl.h src/line_race_core_impl.cpp
        src/line.h src/line.cpp src/solo.h src/solo.cpp src/solo_host.h src/solo_host.cpp src/search.h src/race.h src/race.cpp src/standings.h src/standings.cpp
        src/sound.h src/sound.cpp src/speaker.h src/speaker.cpp
        ${RT_SOURCES} ${GK_SOURCES} ${CMAKE_CURRENT_BINARY_DIR}/delivery_node.cpp
    INCLUDE_DIRS src rt gk lib
    EXTERNAL_LIBS libp2p
)
find_path(SODIUM_INCLUDE_DIR sodium.h REQUIRED)
find_library(SODIUM_LIBRARY NAMES sodium libsodium REQUIRED)
target_include_directories(line_race_core_module_plugin PRIVATE ${SODIUM_INCLUDE_DIR})
target_link_libraries(line_race_core_module_plugin PRIVATE ${SODIUM_LIBRARY} tinycbor ${CMAKE_DL_LIBS})
find_package(CURL REQUIRED)      # the High Score Run asks for a number nobody knew before (gk/beacon.h)
target_link_libraries(line_race_core_module_plugin PRIVATE CURL::libcurl)
if(APPLE)      # the sound; on Linux PulseAudio or ALSA is loaded when it is there
    target_link_libraries(line_race_core_module_plugin PRIVATE "-framework AudioToolbox")
endif()
