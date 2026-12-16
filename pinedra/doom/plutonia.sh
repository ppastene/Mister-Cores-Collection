#!/bin/sh
# Final Doom: The Plutonia Experiment on the Pinedra GPU: run.sh with its data (plutonia/plutonia.wad beside this script: Pinedra
# Config's Install). Arguments go to the engine.
export PND_GAME="${PND_GAME:-plutonia}"       # its own settings (settings.sh) and saved games
export PND_IWAD=plutonia/plutonia.wad
exec "$(dirname "$0")/run.sh" "$@"
