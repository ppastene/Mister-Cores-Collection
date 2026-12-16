#!/bin/sh
# Voodoo Lights on the Pinedra GPU (the Pinedra core loaded): Sérgio Duarte's 3dfx screensaver of 1997,
# sparks, flares and streaks of light in a slow flight, 25 frames a second as on the Voodoo. Any key or
# button ends it (not in its first 2 seconds). Its five textures (.3df, as the original read them) lie in
# its data folder's textures/ (settings.sh's pnd_data, /media/fat/games/pinedra/voodoo-lights unless
# Pinedra Collection moved it), as Pinedra Collection's Get the game puts them there. Arguments go to
# the program (--seconds N ends it after N seconds).
cd "$(dirname "$0")"
PKG=$PWD
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-voodoo-lights}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
[ -f "$D/textures/title.3df" ] || { echo "run.sh: no textures/title.3df in $D (Pinedra Collection's Get the game)" >&2; exit 1; }
# the textures, where the original's own variable names them
export VoodooLights_Texture_Path="$D/textures"
# the desktop SDL reports: the largest picture the core shows (the window is the size below)
export PND_MODE=1920x1080
# the size: Pinedra Collection's, else 640 x 480; the original's 800 x 600 is drawn into it at 4:3
exec "$PKG/voodoo-lights" -s "${pnd_w:-640}x${pnd_h:-480}" "$@"
