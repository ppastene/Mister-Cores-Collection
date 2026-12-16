#!/bin/sh
# Heretic on the Pinedra GPU: run.sh with its data in heretic/ of the game's data folder: the full
# game's heretic.wad (Shadow of the Serpent Riders: Pinedra Collection's Install) or the shareware
# episode's shareware/heretic1.wad (its Get the demo), the first found (run.sh). Arguments go to the
# engine.
export PND_GAME="${PND_GAME:-heretic}"     # its own settings (settings.sh) and saved games
export PND_IWADS="heretic/heretic.wad heretic/shareware/heretic1.wad"
# -heretic: the engine knows the game by the name heretic.wad alone, not the shareware's
exec "$(dirname "$0")/run.sh" -heretic "$@"
