#!/bin/sh
# Cave Story (NXEngine-evo) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the engine.
# The game's files, the freeware's folder CaveStory (Doukutsu.exe, data/, Manual/), lie in the game's
# data folder (settings.sh's pnd_data, /media/fat/games/pinedra/cavestory unless Pinedra Collection
# moved it): Pinedra Collection's Get the game puts them there, or a player copies them in (the
# folder's contents, or the folder CaveStory itself). At the first start nxextract takes the music,
# the sounds and the stages out of Doukutsu.exe into data/ there, as the engine's own install does.
# The engine keeps its settings and saved games (settings.dat, profile*.dat) in the data folder as
# well (NXE_HOME, the port's patch); its own data (fonts, menus, widescreen backgrounds) stays here
# beside the program, and the game's files of the same name win.
cd "$(dirname "$0")"
PKG=$PWD
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-cavestory}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
[ -f "$D/Doukutsu.exe" ] || [ ! -f "$D/CaveStory/Doukutsu.exe" ] || D=$D/CaveStory
[ -f "$D/Doukutsu.exe" ] || { echo "run.sh: no Doukutsu.exe in $D (Pinedra Collection's Get the game)" >&2; exit 1; }
if [ ! -f "$D/data/stage.dat" ] || [ ! -f "$D/data/wavetable.dat" ]; then
    (cd "$D" && "$PKG/nxextract" > nxextract.log 2>&1) || { echo "run.sh: nxextract failed ($D/nxextract.log)" >&2; exit 1; }
fi
export NXE_HOME="$D"
export HOME="$D/home"
mkdir -p "$HOME"
# the desktop SDL reports: the largest picture the core shows (the engine's menu lists the sizes up to it)
export PND_MODE=1920x1080
# the size: Pinedra Collection's, which offers sizes of the engine's table (640 x 480 without); a
# CRT's visible area makes 640 x 480 smaller (settings.sh), a size the table hasn't got: 640 x 480
# then, which the driver draws reduced into the area
case "${pnd_w:-640}x${pnd_h:-480}" in
640x480 | 960x540 | 960x720 | 1280x720 | 1920x1080) export NXE_W=${pnd_w:-640} NXE_H=${pnd_h:-480} ;;
*) export NXE_W=640 NXE_H=480 ;;
esac
# Pinedra Collection's Show FPS: the engine's frame counter (the port's patch sets its option)
export NXE_FPS="${pnd_fps:-0}"
# the gamepad: the engine has no defaults for a gamepad on Linux, so the runtime's SDL presses the
# keyboard's keys it has for each function (PND_PAD_KEYS, doc/SDL2.md):
#   B  jump (Z)        A  fire (X)          Y  inventory (Q)      X  map (W)
#   L  previous weapon (A)   R  next weapon (S)   Start  the menu (Escape)   Select  Enter
#   d-pad and left stick  move, look up and down, through the menus
export PND_PAD_KEYS="${PND_PAD_KEYS-b=z,a=x,y=q,x=w,l=a,r=s,start=escape,select=return,up=up,down=down,left=left,right=right,lsup=up,lsdown=down,lsleft=left,lsright=right}"
exec "$PKG/nxengine-evo" "$@"
