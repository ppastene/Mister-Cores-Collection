#!/bin/sh
# Tomb Raider (OpenLara) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the engine,
# e.g. -l DATA/LEVEL2.PHD for a level. The game data (DATA/, FMV/, audio/) lie in the game's data
# folder (settings.sh's pnd_data, /media/fat/games/pinedra/openlara unless Pinedra Collection moved
# it; -d, the engine's content folder); the engine keeps its settings and saves in home/.openlara/
# there.
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-openlara}"
# Cull opaque room geometry outside the view or covered by another portal.
export OPENLARA_AUDIT_CULL_ROOM_RANGES="${OPENLARA_AUDIT_CULL_ROOM_RANGES:-trim}"
export OPENLARA_AUDIT_UNION_COVERED_OPAQUE="${OPENLARA_AUDIT_UNION_COVERED_OPAQUE:-1}"
# Drivers supporting indexed-triangle scissor rejection read this at startup.
export PND_SOA_SCISSOR="${PND_SOA_SCISSOR:-cull}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
# the desktop SDL reports: the largest picture the core shows
export PND_MODE=1920x1080
mkdir -p "$D/home"
export HOME="$D/home"
# GOG's music (the PC CD's tracks 2 to 10) as Pinedra Collection installed it until 0.20.0:
# track_02.mp3 to track_10.mp3, which OpenLara takes for its own track numbers (the PlayStation's),
# so that only the title theme came at its place. The PC CD's numbers are 002.mp3 to 010.mp3
# (ports/config/install.c, TR). Renamed once, when they are those nine and no pack of OpenLara's
# own numbering lies beside them (track_11 and up)
A="$D/audio/1" pack=
for f in "$A"/track_1[1-9]* "$A"/track_[2-9][0-9]*; do
    [ ! -e "$f" ] || pack=1
done
if [ -f "$A/track_02.mp3" ] && [ -f "$A/track_10.mp3" ] && [ ! -e "$A/002.mp3" ] && [ -z "$pack" ]; then
    for n in 02 03 04 05 06 07 08 09 10; do
        [ ! -f "$A/track_$n.mp3" ] || mv "$A/track_$n.mp3" "$A/0$n.mp3"
    done
fi
# the frame counter as Pinedra Collection sets it (the port's patch draws it at the top right)
export PND_SHOW_FPS="${pnd_fps:-1}"
# Saving where Lara stands, and loading it again, from the gamepad. The engine has both on keys
# alone: 5 saves on the spot (one such save a level, a new one takes its place; not with the
# inventory open, nor while Lara is dead, burning or using a key), 9 loads it. It leaves the
# presses of the two sticks unused, so the runtime's SDL presses 5 while the left stick is pressed
# and 9 for the right one (PND_PAD_KEYS; the pad stays the engine's controller for everything else).
export PND_PAD_KEYS="${PND_PAD_KEYS-l3=5,r3=9}"
# Use OpenLara's mip chains for opaque room textures.
case "${PND_MIPMAPS:-0}" in
    1) OPENLARA_WORLD_MIPMAPS=bilinear ;;
    2) OPENLARA_WORLD_MIPMAPS=trilinear ;;
    *) OPENLARA_WORLD_MIPMAPS=original ;;
esac
export OPENLARA_WORLD_MIPMAPS PND_MIPMAPS=0
# The engine checks that the Caves and Lara assets match before using padded textures.
export OPENLARA_RIDGE_GUARD=1 OPENLARA_LARA_HAIR_GUARD=1
# Optional shadow dithering for Tomb Raider.
if [ "${OPENLARA_SHADOW_DITHER+x}" != x ] &&
   [ -z "${OPENLARA_PROFILE_DIR:-}" ] &&
   grep -q '^enabled=1[[:space:]]*$' /media/fat/pinedra/settings/openlara-shadow-dither.cfg 2>/dev/null; then
    OPENLARA_SHADOW_DITHER=1
fi
export OPENLARA_SHADOW_DITHER="${OPENLARA_SHADOW_DITHER:-0}"
exec ./OpenLara -d "$D" -s "${pnd_w:-640}x${pnd_h:-480}" "$@"
