#pragma once

#include <string>
#include "logos_module_context.h"

struct LineRaceCorePrivate;

/**
 * LineRaceCoreImpl - what is behind the Line Race view: rooms and races between players over gamekit's
 * real-time network, the sounds, and the all-time board over Logos Messaging. See line.h and solo_host.h.
 *
 * Module glue rules: every public method returns a JSON string, no default arguments.
 */
class LineRaceCoreImpl : public LogosModuleContext {
public:
    LineRaceCoreImpl();
    ~LineRaceCoreImpl() override;

    // Rooms, relays, the state we're in and the board.
    std::string lobby();

    // Host, join, leave, chat: see gk::rt::Room::command.
    std::string command(const std::string& commandJson);

    // This machine's runners in, everybody else's out. About 20 times a second.
    std::string frame(const std::string& inputJson);

    // The High Score Run: one of gamekit's methods (newGame, frame, abandon, record, postScore, leaderboard,
    // setNickname) and its arguments, a JSON list of texts.
    std::string run(const std::string& method, const std::string& argsJson);

private:
    LineRaceCorePrivate* d;
};
