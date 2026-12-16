#!/bin/sh
# Tyrian (OpenTyrian) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the engine.
# The game's files, the freeware's folder tyrian21 (tyrian1.lvl and the rest), lie in the game's data
# folder (settings.sh's pnd_data, /media/fat/games/pinedra/tyrian unless Pinedra Collection moved
# it): Pinedra Collection's Get the game puts them there, or a player copies them in (the folder's
# contents, or the folder tyrian21 itself; Tyrian 2000's files work too). The engine keeps its
# settings and saved games in the data folder as well (home/.config/opentyrian).
cd "$(dirname "$0")"
PKG=$PWD
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-tyrian}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
[ -f "$D/tyrian1.lvl" ] || [ ! -f "$D/tyrian21/tyrian1.lvl" ] || D=$D/tyrian21
[ -f "$D/tyrian1.lvl" ] || { echo "run.sh: no tyrian1.lvl in $D (Pinedra Collection's Get the game)" >&2; exit 1; }
export HOME="${pnd_data:-$PWD}/home"
C=$HOME/.config/opentyrian
mkdir -p "$C"
# the first start's settings: the whole screen (the window is the size below), the game's 320 x 200
# picture handed over as it is and enlarged by the GPU in whole steps (the engine's Scale2x costs the
# CPU 5 ms a frame), and the gamepad with the game's menu on Start and pause on Select (the engine's
# own choice for a pad of this many buttons: the menu on L, pause on R, Start and Select unused).
# A player's changes in the game's own menus are kept (the engine writes the file when it quits)
#   A  fire    B  change the rear weapon's mode    X, L  left sidekick    Y, R  right sidekick
#   Start  the menu    Select  pause    d-pad and left stick  move, through the menus
[ -f "$C/opentyrian.cfg" ] || cat > "$C/opentyrian.cfg" << 'CFG'
section 'video'
	item 'fullscreen' '0'
	item 'scaler' 'None'
	item 'scaling_mode' 'Integer'

section 'joystick' 'MiSTer gamepad'
	item 'analog' 'no'
	item 'sensitivity' '5'
	item 'threshold' '5'
	list 'up' 'AX 2-'
	list 'up' 'H 1Y-'
	list 'right' 'AX 1+'
	list 'right' 'H 1X+'
	list 'down' 'AX 2+'
	list 'down' 'H 1Y+'
	list 'left' 'AX 1-'
	list 'left' 'H 1X-'
	list 'fire' 'BTN 1'
	list 'change fire' 'BTN 2'
	list 'left sidekick' 'BTN 3'
	list 'left sidekick' 'BTN 5'
	list 'right sidekick' 'BTN 4'
	list 'right sidekick' 'BTN 6'
	list 'menu' 'BTN 8'
	list 'pause' 'BTN 7'

CFG
# the size: Pinedra Collection's, the whole screen as the desktop SDL reports. The picture is the
# largest whole multiple of 320 x 200 that fits, centred (640 x 400 in 640 x 480, 960 x 600 in 960 x
# 720 and 1280 x 720). 640 x 240 is 640 x 480 with the driver's PND_240P (settings.sh), every game
# line one line of the framebuffer. A CRT's visible area makes 640 x 480 smaller (settings.sh), a size
# whose whole multiple of the picture would be 320 x 200 alone: 640 x 480 then, which the driver draws
# reduced into the area
case "${pnd_w:-640}x${pnd_h:-480}" in
640x480 | 960x720 | 1280x720) export PND_MODE=${pnd_w:-640}x${pnd_h:-480} ;;
*) export PND_MODE=640x480 ;;
esac
# Pinedra Collection's Ship inertia (settings/tyrian.cfg's inertia=, read here: the shared settings.sh
# knows no title's own rows): Off takes the inertia out of the ship's own movement (the port's patch,
# TYRIAN_INERTIA; the game's demos keep it)
_inertia=$(sed -n 's/^inertia=\([01]\).*$/\1/p' "/media/fat/pinedra/settings/${PND_GAME:-tyrian}.cfg" 2> /dev/null | tail -n 1)
[ "${_inertia:-1}" = 0 ] && export TYRIAN_INERTIA="${TYRIAN_INERTIA-0}"
# Pinedra Collection's Show FPS: the driver's counter (the engine has none)
[ "${pnd_fps:-0}" = 1 ] && export PND_HUD="${PND_HUD-1}"
exec "$PKG/opentyrian" --data="$D" "$@"
