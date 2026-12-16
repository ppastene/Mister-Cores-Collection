#!/bin/sh
# run.sh - Pinedra Collection on the Pinedra core (the core loaded): the size its screen setting says
# (640 x 480 without one, which a 15 kHz CRT shows whole; --size WxH another); no start animation,
# it has its own scene. Pinedra's files: /media/fat/pinedra (--root DIR).
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
export PND_MODE=1920x1080
export PND_SPLASH=0
# the driver's overlay for Config itself (PND_HUD, driver 0.5.21: 1 the frame rate and where a
# frame's time goes, 2 notices, 3 both): hud= in Config's own settings/config.cfg, written by hand
# as in a game's file (ports/launcher/settings.sh), which Config keeps when it saves its rows; no
# row. all.cfg's hud= is the games'
if [ -z "${PND_HUD+x}" ] && [ -f /media/fat/pinedra/settings/config.cfg ]; then
    hud=$(tr -d '\r' < /media/fat/pinedra/settings/config.cfg | sed -n 's/^hud=\([0-3]\)$/\1/p' | tail -n 1)
    [ -z "$hud" ] || export PND_HUD=$hud
fi
# the games' Performance overlay (all.cfg's overlay=, which the driver reads without PND_HUD) is not
# Collection's: off here unless the line above set it (Alt + Print Screen still switches it)
[ -n "${PND_HUD+x}" ] || export PND_HUD=0
# Collection sets its own clock (the visualizer's, the clock test): not the player's choice at its start
export PND_CPU_FORCE=0
exec ./pinedra-config "$@"
