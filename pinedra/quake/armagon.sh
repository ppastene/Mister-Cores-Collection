#!/bin/sh
# Quake Mission Pack 1: Scourge of Armagon (Hipnotic) on the Pinedra GPU: run.sh with the pack
# (hipnotic/: its pak0.pak and music). Arguments go to the engine.
export PND_GAME="${PND_GAME:-armagon}"   # its own settings (settings.sh)
exec "$(dirname "$0")/run.sh" -hipnotic "$@"
