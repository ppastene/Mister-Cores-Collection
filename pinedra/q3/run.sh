#!/bin/sh
# Quake III Arena (ioquake3) on the Pinedra GPU (the Pinedra core loaded). Arguments go to
# ioquake3, e.g. +set timedemo 1 +demo census. The data: demoq3/ (the demo's pak0.pk3) or
# baseq3/ (the full game) in the game's data folder (settings.sh's pnd_data,
# /media/fat/games/pinedra/q3 unless Pinedra Collection moved it); the configuration goes to its home/,
# where the port's first q3config.cfg (the gamepad) is put while the game has none. PND_Q3_GAME=missionpack
# (teamarena.sh): Team Arena, missionpack/ on top of the full game; PND_Q3_GAME=demoq3: the demo.
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
# OpenAL Soft's settings (alsoft.conf: a lighter mixer, at the game's rate)
[ -f alsoft.conf ] && export ALSOFT_CONF="$PWD/alsoft.conf"
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-q3}" "home/${PND_Q3_GAME:-baseq3}/q3config.cfg" '^seta r_mode '
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
# the demo's packaging adds newer game code as loose files (demoq3/vm/*.qvm, the ones ioquake3
# runs); a pure server would take the 1999 ones from pak0.pk3 instead, which ioquake3 refuses
# (PND_Q3_GAME=demoq3: the demo's data even beside the full game, as the benchmark's census demo
# needs)
if [ -f "$D/baseq3/pak0.pk3" ] && [ "$PND_Q3_GAME" != demoq3 ]; then
    game=baseq3 args=""
else
    game=demoq3 args="+set com_basegame demoq3 +set sv_pure 0"
fi
# the game code native (native/: ioquake3's game libraries, the 1.32 code the demo's QVMs are
# too, 5 % faster than the QVMs through the engine's compiler): in this directory's game folder
# (fs_basepath), which ioquake3 searches before the data folder's pk3s (fs_steampath, below), so
# that the libraries come before a pk3's QVMs; a pure server falls back to the QVMs. Never in the
# data folder: a USB drive is mounted without the right to run code from it
native=native
# Team Arena: its own game code (native/missionpack/) and configuration (home/missionpack/); not
# pure, so that a local game runs that code too, not the QVMs from 2000 in its pak0.pk3
if [ "$PND_Q3_GAME" = missionpack ]; then
    game=missionpack native=native/missionpack args="+set fs_game missionpack +set sv_pure 0"
fi
mkdir -p "$game"
for f in "$native"/*.so; do
    [ -f "$f" ] && { cmp -s "$f" "$game/${f##*/}" || cp "$f" "$game/"; }
done
args="$args +set vm_cgame 0 +set vm_game 0 +set vm_ui 0"
# 48 sound sources instead of ioquake3's 96: OpenAL Soft mixes each in SDL's audio thread, on core 1
# beside the driver's thread, and in busy fights the two filled it (timedemo four at 640 x 480:
# 438 of 1,259 frames over 16.7 ms held up by the CPU with 96, 158 with 48, 60.2 -> 64.9 fps).
# ioquake3 gives up the lowest priorities first: distant loops, other entities' sounds.
args="$args +set s_alSources 48"
mkdir -p "$D/home/$game"
[ -f "$D/home/$game/q3config.cfg" ] || cp q3config.cfg "$D/home/$game/q3config.cfg"
# Invert look (Collection 0.35.0): the right stick's two look binds swapped. The stick reaches the game as
# these binds (in_joystickUseAnalog), so a negative j_pitch does nothing (ioquake3 applies its sign twice).
# Only the binds as the port sets them: a player's own stay
case $pnd_invert_set in
1) sed -i -e 's/^bind PAD0_RIGHTSTICK_UP "+lookup"$/bind PAD0_RIGHTSTICK_UP "+lookdown"/' \
          -e 's/^bind PAD0_RIGHTSTICK_DOWN "+lookdown"$/bind PAD0_RIGHTSTICK_DOWN "+lookup"/' "$D/home/$game/q3config.cfg" ;;
0) sed -i -e 's/^bind PAD0_RIGHTSTICK_UP "+lookdown"$/bind PAD0_RIGHTSTICK_UP "+lookup"/' \
          -e 's/^bind PAD0_RIGHTSTICK_DOWN "+lookup"$/bind PAD0_RIGHTSTICK_DOWN "+lookdown"/' "$D/home/$game/q3config.cfg" ;;
esac
command -v pnd_keep_by > /dev/null && pnd_keep_by "home/$game/q3config.cfg" '^seta r_mode '
# the size: the one the game keeps (its menu's or Pinedra Collection's), else Config's or 640 x 480
[ -n "$pnd_keep" ] || set -- +set r_mode -1 +set r_customwidth "${pnd_w:-640}" +set r_customheight "${pnd_h:-480}" "$@"
# the frame counter as Pinedra Collection sets it (+set applies again after the configuration)
[ -z "$pnd_fps" ] || set -- +set cg_drawFPS "$pnd_fps" "$@"
# automatic downloads of a server's maps and mods, as Pinedra Collection sets them (on by default); over
# https with Downloader's certificate authorities, as Config's downloads: the MiSTer's libcurl has none
# of its own (http_cainfo.patch takes CURL_CA_BUNDLE)
[ -z "$pnd_dl" ] || set -- +set cl_allowDownload "$pnd_dl" "$@"
# a fixed frame rate of 75 a second and more (Pinedra Collection's Frame rate, the driver's PND_HZ): the
# engine's own cap, com_maxfps 85, is a frame of 11 ms at least and would hold the game under the
# screen's rate from 95 on and close to it before; 125 (8 ms) is out of the way of every rate, whose
# refreshes the driver's swap waits for. The game keeps what the command line sets, so the value it
# had is noted beside its configuration and set again at the first start without such a rate
was="$D/home/$game/maxfps_before"
if [ "${PND_HZ:-0}" -ge 75 ]; then
    [ -f "$was" ] || sed -n 's/^seta com_maxfps "\(.*\)"$/\1/p' "$D/home/$game/q3config.cfg" 2> /dev/null | head -n 1 > "$was"
    set -- +set com_maxfps 125 "$@"
elif [ -f "$was" ]; then
    v=$(cat "$was")
    rm -f "$was"
    set -- +set com_maxfps "${v:-85}" "$@"
fi
pem=/media/fat/Scripts/.config/downloader/cacert.pem
[ -f "$pem" ] || pem=/media/fat/pinedra/cacert.pem     # (update_all's, else Pinedra's)
[ -n "${CURL_CA_BUNDLE+x}" ] || [ ! -f "$pem" ] || export CURL_CA_BUNDLE="$pem"
# 16-bit textures (RGB565, RGBA4444; lightmaps stay 32-bit) unless the game's own menu chose 16 or 32
# bits (Setup, System, Texture Quality): the core reads half the bytes, the census timedemo at
# 640 x 480 +10.7 %, its frames over 16.7 ms 29 -> 15 %. The game keeps the value; its menu's
# "Default" (0) gets this again at the next start
grep -q '^seta r_texturebits "[1-9]' "$D/home/$game/q3config.cfg" 2> /dev/null || set -- +set r_texturebits 16 "$@"
# the data's pk3s through fs_steampath (empty on Linux otherwise), searched after fs_basepath; the
# home (configuration, the CD key, downloads) in the data folder's home/, not the data folder itself:
# a home equal to the steam path would take its place, and the QVMs would come before the libraries
exec ./ioquake3 +set fs_basepath "$PWD" +set fs_steampath "$D" +set fs_homepath "$D/home" $args +set r_fullscreen 0 \
    +set r_ignorehwgamma 1 "$@"
