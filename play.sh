#!/usr/bin/env bash
# varp: start the game. The first time, give the game's folder (the
# one with game_scarlett_master.exe); it is saved for later starts:
#   ./play.sh /path/to/game
# Then just ./play.sh (also as a Steam "non-Steam game"). Options:
# varp-options.ini. Run ./linux/setup.sh once before the first start.
# All arguments go to linux/run.sh (./play.sh --help).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
exec "$here/linux/run.sh" "/home/vice/Game/GTA6.Xbox.v1.0.2.1-CYBERLEEK/game_scarlett_master.exe"
