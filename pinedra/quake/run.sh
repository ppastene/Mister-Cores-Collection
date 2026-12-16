#!/bin/sh
# Quake (QuakeSpasm) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the engine, e.g.
# +timedemo demo1. The game data (id1/pak0.pak, the full game's pak1.pak too) lie in the game's
# data folder (settings.sh's pnd_data: /media/fat/games/pinedra/quake unless Pinedra Collection moved
# it); the engine writes its configuration there (id1/config.cfg, a mission pack's in its own
# directory: armagon.sh's -hipnotic, dissolution.sh's -rogue), its saves, screenshots and
# history.txt too: -userdir (the port is built with DO_USERDIRS=1). The package's id1/pinedra.cfg
# stays here, in -basedir, which the engine searches before the data folder.
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
g=id1
for a; do case $a in -hipnotic | -rogue) g=${a#-} ;; esac; done
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-quake}" "$g/config.cfg" '^vid_width '
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
# a fixed frame rate (Pinedra Collection's Frame rate, the driver's PND_HZ): 70 a second at most on HDMI.
# The engine draws and steps its physics 72 times a second at most (host_maxfps; more "breaks
# physics", it says itself), and a faster screen would show its frames unevenly (Config's list ends
# there for Quake)
[ "${PND_HZ:-0}" -le 70 ] || export PND_HZ=70
# the desktop SDL reports: the largest picture the core shows, so that a window up to 1920 x 1080
# can be made (SDL gives a window no larger than the desktop)
export PND_MODE=1920x1080
# the size: the one the game keeps (its menu's or Pinedra Collection's), else Config's or 640 x 480
case " $* " in *" -width "*) pnd_keep=1 ;; esac
[ -n "$pnd_keep" ] || set -- -width "${pnd_w:-640}" -height "${pnd_h:-480}" "$@"
# the frame counter as Pinedra Collection sets it: through PND_QUAKE_CMDS, which the port's patch runs
# at the start in the shareware too (the command line's + commands count in the registered game only)
# Invert look the same way (Collection 0.35.0): joy_invert, the gamepad's look alone (the mouse's is m_pitch)
_cmds=
[ -z "$pnd_fps" ] || _cmds="scr_showfps $pnd_fps"
[ -z "$pnd_invert_set" ] || _cmds="${_cmds:+$_cmds; }joy_invert $pnd_invert_set"
[ -z "$_cmds" ] || export PND_QUAKE_CMDS="$_cmds"
# the core plays 48 kHz: the game mixes at that rate and SDL has nothing to resample (as Quake II)
exec ./quakespasm -basedir "$PWD" -userdir "$D" -window -mixspeed 48000 "$@"
