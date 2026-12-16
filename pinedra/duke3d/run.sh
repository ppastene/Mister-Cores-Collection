#!/bin/sh
# Duke Nukem 3D (EDuke32) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the engine,
# e.g. -l2 -v1 -s2 (level 2 of episode 1, skill 2). The game data (DUKE3D.GRP, the shareware's or
# the full game's) lie in the game's data folder (settings.sh's pnd_data,
# /media/fat/games/pinedra/duke3d unless Pinedra Collection moved it); the engine keeps its
# configuration (eduke32.cfg, settings.cfg), saved games and its texture cache there (-usecwd, the
# current folder). The engine reads nothing from its own folder; the port's first configuration
# (pinedra.cfg, pinedra_settings.cfg) stays here.
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-duke3d}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
PKG=$PWD
cd "$D" || exit 1
# music: the game's is MIDI, played by the runtime's SDL2_mixer (its Timidity) with the instruments
# settings.sh names (TIMIDITY_CFG: EAWPats once pinedra_engine.py has downloaded them, else the
# package's FreePats, both in /media/fat/pinedra/timidity). Without them the game is silent but for
# its effects.
# the desktop SDL reports: the largest picture the core shows
export PND_MODE=1920x1080
# the first configuration: the port's (Polymost, the gamepad on, 48 kHz, always running)
[ -f eduke32.cfg ] || cp "$PKG/pinedra.cfg" eduke32.cfg
[ -f settings.cfg ] || cp "$PKG/pinedra_settings.cfg" settings.cfg
# the size: Pinedra Collection's at every start (640 x 480 without), Polymost (32 bits a pixel; 8 would
# be the software renderer). As a window (ScreenMode 0): the engine takes a window of any size, but
# full screen only the sizes SDL lists and the nearest of them otherwise (960 x 540 became
# 800 x 600, a CRT's reduced 640 x 480 the whole one); on the Pinedra GPU a window is the screen.
# The game's own video menu changes the size for one session.
sed -i -e "s/^ScreenWidth = .*/ScreenWidth = ${pnd_w:-640}/" -e "s/^ScreenHeight = .*/ScreenHeight = ${pnd_h:-480}/" \
    -e "s/^ScreenBPP = .*/ScreenBPP = 32/" -e "s/^ScreenMode = .*/ScreenMode = 0/" eduke32.cfg
# Invert look (Collection 0.35.0): the gamepad's look axis (the right stick's, axis 3) scaled negative,
# JoystickAnalogScale3 in [Controls], its size kept (the port's 9830 without the line); not the game's
# "Invert aiming", which turns the mouse over too
if [ -n "$pnd_invert_set" ]; then
    awk -v inv="$pnd_invert_set" '
    function put(v) { if (v ~ /^-/) v = substr(v, 2); if (v == "") v = 9830; return (inv == 1 && v != "0" ? "-" : "") v }
    /^\[/ { if (sect == "controls" && !done) { print "JoystickAnalogScale3 = " put(""); done = 1 }
             sect = tolower(substr($0, 2, index($0, "]") - 2)) }
    sect == "controls" && /^JoystickAnalogScale3[ \t]*=/ {
        v = $0; sub(/^[^=]*=[ \t]*/, "", v); sub(/[ \t\r]*$/, "", v)
        print "JoystickAnalogScale3 = " put(v); done = 1; next }
    { print }
    END { if (!done) { if (sect != "controls") print "[Controls]"; print "JoystickAnalogScale3 = " put("") } }
    ' eduke32.cfg > eduke32.cfg.new && mv eduke32.cfg.new eduke32.cfg
fi
# what Pinedra Collection sets at every start, over what the game keeps: the frame counter, and the
# vertical sync when Config's row says on or off (the engine runs autoexec.cfg after settings.cfg)
: > autoexec.cfg
[ -z "$pnd_fps" ] || echo "r_showfps $pnd_fps" >> autoexec.cfg
[ -z "$PND_VSYNC" ] || echo "r_swapinterval $PND_VSYNC" >> autoexec.cfg
# a fixed frame rate (Pinedra Collection's Frame rate, the driver's PND_HZ): a frame limit chosen in the
# game's video menu off (none is in force until that menu sets one), so that it cannot hold the game
# under the rate whose refreshes the driver's swap waits for
[ -z "$PND_HZ" ] || echo "r_maxfps 0" >> autoexec.cfg
# the shareware episode (Pinedra Collection's download, in shareware/) when the full game's file is not there
[ -f DUKE3D.GRP ] || [ ! -f shareware/DUKE3D.GRP ] || set -- -j shareware "$@"
exec "$PKG/eduke32" -usecwd -nosetup "$@"
