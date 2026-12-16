#!/bin/sh
# Doom II on the Pinedra GPU: run.sh with its data (doom2/doom2.wad beside this script: Pinedra
# Config's Install). Arguments go to the engine.
export PND_GAME="${PND_GAME:-doom2}"       # its own settings (settings.sh) and saved games
export PND_IWAD=doom2/doom2.wad
exec "$(dirname "$0")/run.sh" "$@"
