#!/bin/sh
# prepare.sh - Chaos Field: the game's files made from the player's own, where they are not yet. Pinedra Collection
# runs it right after it has installed the game's files and its program (pinedra_engine.py, which shows the lines
# below as its progress), so that no start of the game has to; run.sh runs it for a folder that was filled by hand.
#
# The work is the program's own (`chaosfield-vr2 --unpack`, the port's host/unpack.c): it finds the game's image on
# the GD-ROM's dump (gdl-0025.chd), decrypts it with the key in cfield.zip's PIC and writes the game's program image
# (data/main.bin, last: with it the data is whole) and the disc's files (data/romfs), about 380 MB, in two minutes.
# First a line "expect N", the lines to come; a line of the program that says what is wrong is the last one, and
# the status is 1.
cd "$(dirname "$0")"
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-chaosfield}"
PKG=$PWD
D=${pnd_data:-$PWD/data}
[ "${pnd_data_ok-1}" ] || exit 0
want=
[ -f "$D/data/main.bin" ] || { [ -f "$D/gdl-0025.chd" ] && [ -x "$PKG/chaosfield-vr2" ] && want=1; }
echo "expect $(( ${want:+24} + 0 ))"
if [ "$want" ]; then
    mkdir -p "$D/data" || exit 1
    "$PKG/chaosfield-vr2" --unpack "$D" "$D/data" 2>&1 || exit 1
fi
exit 0
