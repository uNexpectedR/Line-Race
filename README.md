# Line Race

A race for up to 20 on one straight line, for Logos Basecamp. Hold to run, let go to brake, jump over what comes. On the way
you pick up a cork gun, thunder, a stink cloud, an eraser and more, and use them when it hurts most.

| Do | How |
| --- | --- |
| Run | Hold D, Right or the mouse button |
| Brake | Let go |
| Jump | W or Up, or a double click |
| Use the item | Space or right click |
| Say something | Enter; 1 to 4 are ready-made |
| Menu | Esc |

**High Score Run** is the same line, alone and without an end. An eraser comes after you, faster all the time, and every mistake
costs you some of your lead. The metres you get go on the leaderboard, where every run is checked.

## Install

In Basecamp, open **Settings > Package Repositories**, add this address and install Line Race under **Applications**:

```text
https://raw.githubusercontent.com/uNexpectedR/Line-Race/main/logos-repo.json
```

For macOS (Apple chips) and Linux (x86_64 and arm64, glibc 2.38 or newer).

## How it works

- **Your runner lives on your machine,** so it never waits for the network. The host keeps the clock, starts and ends
  races, checks what it is told and passes it on (`core/src/race.cpp`).
- **Obstacles depend only on the race clock** and one number for the track, so every screen shows the same
  (`ui/qml/rules.mjs`).
- **Light:** every other runner has a small picture of their own (`Crowd.qml`), moved all the time and painted anew in turns.
  A machine that stays under 45 pictures a second gets a coarser one by itself (`pace` in `Main.qml`).
- **Bots:** the host picks how many run along (0 to 7); until then they fill up to four runners. Two games against bots are
  always on the list (`BOT_ROOMS` in `ui/qml/words.mjs`); nothing runs until somebody clicks one, whose machine then hosts it.
- **Rooms** run over gamekit's real-time network (`core/rt`): direct when both networks allow it, else through a relay.
  Players who connect directly can see each other's internet address. Everybody sees the games people are in and joins with a click. When two people open the
  same room at once, whoever is alone moves over; when the host leaves, the others go back in by themselves.
- **The all-time board** travels over Logos Messaging (`core/src/standings.cpp`). Every total is signed by its runner. That
  proves who says it, not that it's true: a changed copy of the game could claim more.
- **The High Score Run** is moved by the core instead (`core/src/solo.cpp`): whole numbers only, 60 steps a second, one random
  seed. A run is its seed and the moments you pressed something, mostly under 200 bytes, so anybody can run it again and has to
  get the same metres. The seed comes from a public random number of that minute (drand) and a key made for that run.
  Every game checks every run on the board that way before showing it. `verifier/` is the same check as WebAssembly.
  It proves that the run followed the rules, not that a person's hands did it. Without internet you can run, but not for the board.
- **Sounds** are worked out in the core (`core/src/sound.cpp`); a view in Basecamp can't play any.
- **Runners** (bodies, hair, clothes, hats) are drawn in `ui/qml/figure.mjs`; what one wears is five bytes on the wire.

## Try and test

| Command | What it does |
| --- | --- |
| `./run.sh` | The game in a window, against bots, without sound or network |
| `./pack.sh packages` | Both Basecamp packages |
| `test/sim.sh` | 100 races of bots: nobody stuck, same seed same race |
| `core/test/run.sh` | The room's rules with 20 players on a bad line, cheating, the boards, the sounds, honest and faked runs |
| `verifier/check.sh` | The High Score Run's rules, and its checker built twice (native, WebAssembly) with the same answers |
| `test/run.sh BRIDGE OUT` | A High Score Run on screen against a real core (`core/test/build.sh DIR` makes the bridge) |
| `qmltestrunner -input test/keys.qml` | Keys: talking, names, running |
| `qmltestrunner -input test/alone.qml` | Playing alone still has sound |
| `qml test/gun.qml` | The gun: a jump or running past the shooter makes it miss |
| `qml test/wardrobe.qml -- OUT.png` | Every body, haircut, piece of clothing and hat on one sheet |
| `qmltestrunner -input test/menus.qml` | Every button, clicked with the mouse in a large and a small window |
| `HOW=click test/online.sh DIR 4 2 OUT` | Everybody clicks the same empty room at once |
| `test/online.sh DIR 4 1 OUT` | Four copies of the game click the same room and race through a relay on this machine |

Pushing to GitHub runs `core/test/run.sh` and builds both packages on Linux (amd64, arm64) and macOS
(`.github/workflows/build.yml`).

## What it opens, sends and stores

- **Opens:** connections of gamekit's real-time network (libp2p, inside the core) while the game is open, and Delivery's node
  for the board, if `delivery_module` is installed. `rln_module` is only asked whether there is a membership. Sound goes
  to AudioToolbox, PulseAudio or ALSA. When you start a High Score Run, one HTTPS request for the public random number, to
  `api.drand.sh`, `api2.drand.sh` or `drand.cloudflare.com`; runs on the board are checked against the same. They see your
  internet address, as every website does. No microphone, no files of yours, no other addresses.
- **Sends:** to the room: your name, looks, chat and where your runner is. To everybody, over Logos Messaging
  (`/line-race/1/standings/json`): your name, points, wins and races with a public key and a signature. Store nodes keep these for a while.
  On the same topic, at most about every half hour: the public address of a relay that answers, without a name or signature, so that
  players whose own search finds none can use it (`Standings::relay`, `core/src/search.h`).
  A new best High Score Run: your name, the metres, the whole run and a signature, on `/gk-line-race/1/scores/json`.
- **Stores:** in the module's own folder `runner.key` (the key that signs your points, readable only by you) and
  `standings.json`, and in `scores/` the High Score Run's board and your own runs; in Basecamp's settings your name, looks, records and choices.

Only the High Score Run can be checked. In races positions come from each player's own machine and the host only checks them for
plausibility, so the races' board is for fun and must not decide about anything of value.

## Borrowed code

`core/rt` and `core/gk` are copies from [gamekit](https://github.com/vpavlin/gamekit) at `dba21cc`, MIT or Apache-2.0.
`core/rt`, `core/gk`, `sdk/wasm` and `sdk/test` are unedited (`GAMEKIT/sdk/vendor.sh core --check`). When the core is built, `core/CMakeLists.txt`
changes one line of `delivery_node.cpp`: without an RLN membership it sets `enableKadDiscovery` to false, so that Delivery's
node also starts where `libp2p_module` isn't installed.
`core/src/speaker.*` comes from MixNet Hoops, by the same author. All drawings and sounds are made by the code in this repository.

## Licence

MIT or Apache-2.0, as you like.
