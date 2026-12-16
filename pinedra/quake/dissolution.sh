#!/bin/sh
# Quake Mission Pack 2: Dissolution of Eternity (Rogue) on the Pinedra GPU: run.sh with the pack
# (rogue/: its pak0.pak and music). Arguments go to the engine.
export PND_GAME="${PND_GAME:-dissolution}"   # its own settings (settings.sh)
exec "$(dirname "$0")/run.sh" -rogue "$@"
