#!/bin/sh
# Zero Gunner 2 on the Pinedra SPEC VR2 core: the daemon starts this when that core is loaded as "p_Zero Gunner 2"
# (pinedra/cores.txt). The program is the arcade game itself, built to run on the ARM; the core draws for it.
# Nothing of the game is in Pinedra's package: the program comes from its own repository when the game is
# installed (source.txt), into port/ here.
#
# The data folder (settings.sh's pnd_data, /media/fat/games/pinedra/zerogunner2 unless Pinedra Collection moved it)
# holds the player's own zerogu2.zip as MAME names it, and what the program writes: zg2.ini (its settings), zg2.sram
# and zg2.eeprom (the board's backup RAM and EEPROM: settings and scores), states/, screenshots/ and crash_*.log.
cd "$(dirname "$0")"
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-zerogunner2}"
PKG=$PWD
D=${pnd_data:-$PWD/data}
[ "${pnd_data_ok-1}" ] || exit 1
[ -f "$D/zerogu2.zip" ] || { echo "run.sh: no zerogu2.zip in $D"; exit 1; }
[ -x "$PKG/port/zg2" ] || { echo "run.sh: the game's program is not installed ($PKG/port/zg2)"; exit 1; }
# The ROM set checked, where it is not yet: Pinedra Collection does this right after its install (prepare.sh). Here
# for a folder filled by hand: a few seconds before the game appears, and the core shows black meanwhile
out=$(sh "$PKG/prepare.sh") || { echo "$out" | tail -n 1; exit 1; }
# The processor's clock while the game runs: the player's choice in Pinedra Collection (settings/all.cfg's cpu_mhz=;
# this game's own line wins, settings.sh's PND_CPU_FORCE), set through Pinedra's library and put back when the game
# ends, as crazytaxi/run.sh does
pnd_clock() {
    python3 - "$1" 2> /dev/null << 'PY'
import ctypes, sys
try:
    lib = ctypes.CDLL("/media/fat/pinedra/lib/libGL.so.1")
    was = lib.pnd_gl_cpu_mhz()
    want = int(sys.argv[1] or 0) if sys.argv[1].isdigit() else 0
    if want in (800, 1000, 1200) and want != was:
        lib.pnd_gl_cpu_set(want)
    print(was)
except Exception:
    pass
PY
}
want=${PND_CPU_FORCE-$(sed -n 's/^cpu_mhz=\([0-9]*\).*/\1/p' /media/fat/pinedra/settings/all.cfg 2> /dev/null | tail -n 1)}
was=$(pnd_clock "$want")
back() { [ -z "$was" ] || pnd_clock "$was" > /dev/null; was=; }
trap 'back; exit 143' TERM HUP INT
# The program has a clock of its own (zg2.ini's cpu_mhz, 1000 where nothing is said), for a start without Pinedra
# Collection. PND_CPU_MHZ goes before it, and 0 leaves the clock as it was set above: the player's tested choice
export PND_CPU_MHZ=0
# The core's start animation, which this program has none of: once after the core was loaded, not with Start animation
# off in Pinedra Collection (ports/vr2core/splash.c). 3 and 75: another core was loaded meanwhile
if [ -x "$PKG/../vr2core/splash" ]; then
    "$PKG/../vr2core/splash"
    case $? in 3 | 75) back; exit 75 ;; esac
fi
# the port's own libraries (Pinedra's SDL with its drivers), as its PORT.txt starts it; --data first: everything it
# writes goes there, and it looks for the ROMs there too (roms/zerogu2/ when prepare.py wrote them out)
LD_LIBRARY_PATH="$PKG/port/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "$PKG/port/zg2" --data "$D" "$D/zerogu2.zip"
s=$?
back
# 75: another core was loaded, the daemon's own code for that. The program's 6 (its core stopped answering) and 7
# (it did not start) are faults, with the log's last line saying so
exit "$s"
