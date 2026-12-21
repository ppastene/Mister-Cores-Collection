#!/bin/sh
# prepare.sh [arcade|dc] - Crazy Taxi: a version's files made from the player's own, where they are not yet; without
# a word, every version whose files are there. Pinedra Collection runs it right after it has installed the game's
# files and programs (pinedra_engine.py, which shows the lines below as its progress), so that no start of the game
# has to; run.sh runs it for the version it starts, for a folder that was filled by hand.
#
# The work is the programs' own prepare.py (the ports' packages, in arcade/ and dc/ here): the arcade game's makes
# the ROM board's image, the BIOS ROM and the machine as the BIOS hands it to the game from crzytaxi.zip and
# naomi.zip; the Dreamcast game's takes the disc's files out of the image in dc/disc. Each writes a file `prepared`
# last. First a line "expect N", the lines to come; a line of prepare.py that says what is wrong is the last one,
# and the status is 1.
cd "$(dirname "$0")"
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-crazytaxi}"
PKG=$PWD
D=${pnd_data:-$PWD/data}
[ "${pnd_data_ok-1}" ] || exit 0
want_a= want_d=
[ "$1" = dc ] || { [ -f "$D/arcade/crzytaxi.zip" ] && [ ! -f "$D/arcade/prepared" ] && [ -f "$PKG/arcade/prepare.py" ] && want_a=1; }
[ "$1" = arcade ] || { [ -d "$D/dc/disc" ] && [ ! -f "$D/dc/prepared" ] && [ -f "$PKG/dc/prepare.py" ] && want_d=1; }
echo "expect $(( ${want_a:+18} + ${want_d:+65} + 0 ))"
if [ "$want_a" ]; then
    python3 "$PKG/arcade/prepare.py" "$D/arcade/crzytaxi.zip" "$D/arcade/naomi.zip" "$D/arcade" || exit 1
fi
if [ "$want_d" ]; then
    python3 "$PKG/dc/prepare.py" "$D/dc/disc" "$D/dc" || exit 1
fi
exit 0
