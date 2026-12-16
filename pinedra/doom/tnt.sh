#!/bin/sh
# Final Doom: TNT Evilution on the Pinedra GPU: run.sh with its data (tnt/tnt.wad beside this script: Pinedra
# Config's Install). Arguments go to the engine.
export PND_GAME="${PND_GAME:-tnt}"       # its own settings (settings.sh) and saved games
export PND_IWAD=tnt/tnt.wad
exec "$(dirname "$0")/run.sh" "$@"
