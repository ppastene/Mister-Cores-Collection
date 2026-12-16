#!/bin/sh
# Quake II on the Pinedra GPU (the Pinedra core loaded). Arguments go to quake2, e.g.
# +set game q2demo +set ogg_enable 0 +set timedemo 1 +demomap q2demo1.dm2 (the benchmark: the demo
# data in q2demo/, without the full game's music)
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
# the game's data folder (settings.sh's pnd_data, /media/fat/games/pinedra/q2 unless Pinedra Collection
# moved it): the game's files and all it writes (config.cfg, saves, screenshots, the console's
# history). The package's files stay here: quake2, ref_gl1.so (the engine's own folder), the game
# libraries (baseq2/, xatrix/, rogue/game.so) and the demo's data (q2demo/)
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-q2}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
# the game's directory, where it keeps its config.cfg (reckoning.sh: +set game xatrix); without the
# full game the demo's (q2demo/: its pak0.pak is not the full game's, so it lies beside baseq2/)
g=baseq2 p=
for a; do [ "$p" = game ] && g=$a; p=$a; done
if [ "$g" = baseq2 ] && [ ! -f "$D/baseq2/pak0.pak" ] && [ -f q2demo/pak0.pak ]; then
    g=q2demo
    set -- +set game q2demo "$@"
fi
# multisampling (smoothed edges), the port's default since 0.2.1: the engine turns GL_MULTISAMPLE
# off at its start unless r_msaa_samples asks for it, and the driver follows that since 0.5.49
# (before, the frames were multisampled whatever the engine said). Once, for a configuration saved
# with the engine's default 0 (yq2.cfg gives a new one 2); a value chosen in the menu since stays
if [ ! -f "$D/$g/.pinedra-msaa" ] && [ -d "$D/$g" ]; then
    [ ! -f "$D/$g/config.cfg" ] || sed -i 's/^set r_msaa_samples "0"$/set r_msaa_samples "2"/' "$D/$g/config.cfg"
    : > "$D/$g/.pinedra-msaa"
fi
command -v pnd_keep_by > /dev/null && pnd_keep_by "$g/config.cfg" '^set r_mode '
# the size: the one the game keeps (its menu's or Pinedra Collection's), else Config's or 640 x 480
[ -n "$pnd_keep" ] || set -- +set r_mode -1 +set r_customwidth "${pnd_w:-640}" +set r_customheight "${pnd_h:-480}" "$@"
# the frame counter as Pinedra Collection sets it (+set applies again after config.cfg and autoexec.cfg)
[ -z "$pnd_fps" ] || set -- +set cl_showfps "$pnd_fps" "$@"
# Invert look (Collection 0.35.0): the gamepad's pitch speed negative, as the game's own menu inverts it
# (joy_pitchspeed; the mouse's is m_pitch), its size the one the game keeps (120 as it comes)
if [ -n "$pnd_invert_set" ]; then
    _ps=$(sed -n 's/^set joy_pitchspeed "-\{0,1\}\([0-9.]*\)".*/\1/p' "$D/$g/config.cfg" 2> /dev/null | tail -n 1)
    _ps=${_ps:-120}
    [ "$pnd_invert_set" = 1 ] && _ps=-$_ps
    set -- +set joy_pitchspeed "$_ps" "$@"
fi
# Yamagi's home, where it writes, is $HOME/-cfgdir: the data folder; -datadir adds it to the search
# path after the engine's own folder (here: the game libraries and the demo). Without -portable the
# libraries are tried in the home first, then here: none of the package's lie in the data folder
export HOME="${D%/*}"
exec ./quake2 -cfgdir "${D##*/}" -datadir "$D" +set vid_renderer gl1 +set vid_fullscreen 0 "$@"
