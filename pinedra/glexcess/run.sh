#!/bin/sh
# GLExcess on the Pinedra GPU (the Pinedra core loaded): Paolo Martella's OpenGL demo of 2001, its
# twelve scenes in a loop, one step a frame at 60 fps and by the clock below, or with its music. Space
# or the gamepad's A: the next scene; a and z: the step a frame up and down; Escape, Back or Start: quit.
# Its files lie in its data folder (settings.sh's pnd_data, /media/fat/games/pinedra/glexcess unless
# Pinedra Collection moved it), as Pinedra Collection's Get the game puts them there from glexcess.com:
# data/ (the textures, which the demo reads from the folder it runs in) and music/ (the original
# soundtrack; without it the demo runs silent, its scenes by the clock).
cd "$(dirname "$0")"
PKG=$PWD
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-glexcess}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
[ -f "$D/data/logoxs.raw" ] || { echo "run.sh: no data/logoxs.raw in $D (Pinedra Collection's Get the game)" >&2; exit 1; }
[ -f "$D/music/intro.mp3" ] && export GLXS_MUSIC="$D/music"
cd "$D"
# the desktop SDL reports: the largest picture the core shows (the window is the demo's size)
export PND_MODE=1920x1080
# the size: Pinedra Collection's, else 640 x 480 (arguments: windowed, width, height, depth, refresh)
exec "$PKG/glexcess" 0 "${pnd_w:-640}" "${pnd_h:-480}" 24 60
