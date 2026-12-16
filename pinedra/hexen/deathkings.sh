#!/bin/sh
# Hexen: Deathkings of the Dark Citadel on the Pinedra GPU: run.sh with the expansion's
# deathkings/hexdd.wad loaded over the game's hexen.wad (Pinedra Collection's Install puts both there).
# Arguments go to the engine; its first level is -warp 1.
export PND_GAME="${PND_GAME:-deathkings}"  # its own settings (settings.sh) and saved games
export PND_PWAD=deathkings/hexdd.wad
exec "$(dirname "$0")/run.sh" "$@"
