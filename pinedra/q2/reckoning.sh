#!/bin/sh
# Quake II Mission Pack: The Reckoning (Xatrix) on the Pinedra GPU: run.sh with the pack's game
# (xatrix/: its pak0.pak and the game code). Arguments go to quake2.
export PND_GAME="${PND_GAME:-reckoning}"   # its own settings (settings.sh)
exec "$(dirname "$0")/run.sh" +set game xatrix "$@"
