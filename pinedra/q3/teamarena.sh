#!/bin/sh
# Quake III: Team Arena on the Pinedra GPU: run.sh with the expansion (missionpack/: its pak0.pk3,
# beside the full game's baseq3/). Arguments go to ioquake3.
export PND_GAME="${PND_GAME:-teamarena}"   # its own settings (settings.sh)
export PND_Q3_GAME=missionpack
exec "$(dirname "$0")/run.sh" "$@"
