#!/bin/sh
# Homeworld (Gardens of Kadesh) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the game,
# after the port's own (/window: on the Pinedra GPU a window is the screen; /vanilla with HW_VANILLA=1:
# the original 16 simulation updates a second). The game data (Homeworld.big, HW_Comp.vce, HW_Music.wxd:
# the English game, the Homeworld Remastered Collection's classic one or a CD version at 1.05 with its
# Update.big. The engine stops without one of the three) lie in the game's data folder (settings.sh's pnd_data,
# /media/fat/games/pinedra/homeworld unless Pinedra Collection moved it); the game keeps its settings,
# saved games and screenshots in settings/ there.
cd "$(dirname "$0")"
PKG=$PWD
# the package's lib/: FFmpeg's libraries for the cutscenes (LGPL, shared: replaceable)
export LD_LIBRARY_PATH="$PKG/lib:/media/fat/pinedra/lib"
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-homeworld}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
for f in Homeworld.big HW_Comp.vce HW_Music.wxd; do
    ls "$D" 2> /dev/null | grep -qix "$f" || { echo "run.sh: no $f in $D (Pinedra Collection's Get the game)" >&2; exit 1; }
done
export HW_Data="$D"
mkdir -p "$D/settings"
# the desktop SDL reports: the largest picture the core shows (the video menu offers the game's sizes
# that fit in it: 640 x 480, 800 x 600, 1024 x 768)
export PND_MODE=1920x1080
# the size: Pinedra Collection's at every start, the largest of the game's sizes of its shape that fits
# in it: 16:10 (960 x 600) for one wider than 4:3 and narrower than 1.69:1, 16:9 (960 x 540, 848 x 480)
# for a wider one, else 4:3 (1024 x 768, 800 x 600, 640 x 480; 640 x 480 without, and for a 16:10 size
# under 960 x 600); the game's own video menu changes it for one session
w=${pnd_w:-640} h=${pnd_h:-480}
if [ $((w * 3)) -gt $((h * 4)) ] && [ $((w * 100)) -lt $((h * 169)) ]; then
    if [ "$w" -ge 960 ] && [ "$h" -ge 600 ]; then size=/960x600; else size=/640; fi
elif [ $((w * 3)) -gt $((h * 4)) ]; then
    if [ "$w" -ge 960 ] && [ "$h" -ge 540 ]; then size=/960x540; else size=/848x480; fi
elif [ "$w" -ge 1024 ] && [ "$h" -ge 768 ]; then size=/1024
elif [ "$w" -ge 800 ] && [ "$h" -ge 600 ]; then size=/800
else size=/640
fi
# the game world: the engine's 64 updates a second, ships moving smoothly between frames (about 3.5 times
# the simulation's time of the original 16, measured at 1000 MHz); HW_VANILLA=1: the original 16
# (/vanilla, also the original gun aiming), for a slower processor clock or the largest battles
vanilla=
[ "${HW_VANILLA:-0}" = 1 ] && vanilla=/vanilla
exec "$PKG/homeworld" $vanilla /window $size /settingspath "$D/settings" "$@"
