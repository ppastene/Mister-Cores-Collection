# settings.sh GAME [CONFIG PATTERN] - Sourced by a game's run.sh (/media/fat/pinedra/settings.sh):
# what Pinedra Collection set for the entry GAME (/media/fat/pinedra/settings/GAME.cfg, key=value
# lines) as the driver's variables and the window's size. Only the keys and values Config writes
# count; a variable the caller has set already stays as it is.
#   res=WxH          the game's window at its first start: pnd_w, pnd_h for run.sh (640 x 480
#                    without: the size a 15 kHz CRT shows whole, and many have nothing else)
#   vsync=game|0|1   the game's own choice, or PND_VSYNC (without the line on for Doom's games, as
#                    in Config, the game's own choice for the others)
#   msaa=0           no multisampling: PND_MSAA=0 (any other value: the driver's default, on; the
#                    core's two samples a pixel since core 1.0.0, four before). No row in Config
#                    since 0.7.12: written into the file by hand, and Config keeps the line when it
#                    saves the file
#   fps=0|1          the game's own frame counter: pnd_fps for run.sh, which sets the game's option
#                    at every start, over what the game keeps (without the line 1 for Quake's and
#                    Quake II's games, Tomb Raider, Duke Nukem 3D and Doom's games, as in Config, 0 for the others; the benchmarks,
#                    PND_GAME=bench, get none and keep the game's)
#   dl=1|0           Quake III's games: automatic downloads of a server's maps and mods, pnd_dl
#                    for run.sh, which sets cl_allowDownload at every start (without the line 1,
#                    as in Config; none for the benchmarks)
#   mipmaps=0|1|2    Config's Mipmaps row (Off, Fast, Smooth): the driver's PND_MIPMAPS for a game
#                    that draws its textures without mipmaps (driver 0.5.20). Tomb Raider's, where
#                    no line means 1; not for the benchmarks
#   invert_look=0|1  Config's Invert look row (the shooters, 0.35.0): pnd_invert_set for run.sh, which
#                    applies it at every start in the game's own way (the gamepad's right stick only,
#                    never the mouse): 1 inverted; 0 back to as the game came, only where Pinedra
#                    inverted it before (the mark settings/GAME.invert: a player who inverted it by
#                    hand in the game's own files keeps that); none for the benchmarks
#   addon=NAME       Config's Selected Add-on row (the games on the Doom engine, Collection 0.19.0): pnd_addon,
#                    an entry in addons/ of the game's data folder (a .wad, a .deh or .bex, a folder),
#                    which run.sh loads (ports/doom, ports/hexen); not for the benchmarks. A name with
#                    a slash is not taken
#   hud=             no longer read (the notifications stay off): the driver's overlay (PND_HUD,
#                    driver 0.5.21) only by the variable itself, for tests
#   tex16=0|1|2      Config's Textures row (32 bit, Smart 16 bit, 16 bit all): the driver's PND_TEX16
#                    (driver 0.5.11: mipmapped textures in 16 bits, 1 where the alpha stays exact,
#                    2 all). No row for Quake III's engine's games, which keep their textures in 16
#                    bits themselves, nor where it does nothing (Duke Nukem 3D, Tomb Raider); the
#                    benchmarks run as the caller sets it
#   hz=N             Config's Frame rate (25 to 100 in fives; 0 or no line: the screen as it is):
#                    the driver's PND_HZ (driver 0.5.12), which has MiSTer's main program
#                    set the HDMI screen to that rate (twice the rate under 45) and waits for its
#                    refreshes, also when the game asks for no vertical sync; only vsync=0 leaves
#                    the wait out (driver 0.5.16: the screen at the rate, the game not waiting for
#                    it); rates other than 25, 30, 50 and 60 need a TV with
#                    FreeSync, and without one the driver says so in the log and leaves the screen
#   vrr=1            frames shown when they are finished (the driver's PND_VRR, driver 0.5.12: a
#                    core whose output can wait for frames and a TV with FreeSync; a TV tried did
#                    not show them well). No row in Config: for trials
#   cpu_mhz=N        the ARM's clock while the game runs, 800, 1000 or 1200 MHz (driver 0.5.17:
#                    the kernel's frequency driver; the clock found comes back when the game
#                    ends). What a board takes is the board's: one that does not take a clock freezes
#                    when the game starts. all.cfg's is Pinedra Collection's "Processor clock" (0.22.0,
#                    tested before it is kept), which the driver reads itself for Collection's games
#                    (0.5.57/0.5.59: it wins over a program's own PND_CPU_MHZ there, others' programs
#                    keep theirs); a game's own line, by hand,
#                    goes first (PND_CPU_FORCE). The benchmarks run at the clock the caller sets
#                    (PND_CPU_MHZ, as PND_CPU_FORCE) or as it is
#   audio_ms=N       the sound the runtime's SDL2 keeps queued for the core, in ms: PND_AUDIO_MS
#                    (the runtime; 32 without, about 21 to 256 taken). Longer for a game heard with
#                    gaps, at as much delay. No row in Config: written by hand, or by another's
#                    port's installer
# and what holds for every game (/media/fat/pinedra/settings/all.cfg):
#   splash=0         no start animation (PND_SPLASH=0): Pinedra Collection's Settings, General, Start
#                    animation (splash=1 its On: the driver's own way, once after a core load)
#   tv_game=0        the TV is not asked for its game mode (PND_TV_GAME=0; the driver asks a TV that
#                    names such a mode at every start, driver 0.5.13): Pinedra Collection's Settings,
#                    Display, TV game mode (0.31.0), which the driver reads itself too (0.5.72)
#   crt_area=N       a CRT's visible area (Config's Settings page: 99 to 80), for 640 x 480 only:
#                    PND_SAFE for the driver, and the window the game is told (pnd_w, pnd_h) 640 x 480
#                    N percent each way, as the driver rounds it (pinedra_area.h),
#                    which the driver shows unscaled in the middle of 640 x 480, black around it.
#                    Other sizes stay whole. A game that keeps its own size has it reduced by
#                    Config; the benchmarks (bench) get none.
#   crt_hpos=X       the analog picture's position, X pixels right (even, -32 to 30) and Y lines
#   crt_vpos=Y       down (-16 to 15), the core's: not read here, the daemon
#                    writes it at every core load (pinedrad.sh), Config while it changes
#   crt_mix=N        the interlaced 15 kHz modes' lines mixed against their flicker (Config's CRT
#                    flicker filter: 1 light, 2 full; cores from 0.12.0 on): the daemon's too
#   crt_240p=1       240p: the game's 640 x 480 drawn into 640 x 240, which a 15 kHz CRT shows without
#                    interlace (the driver's PND_240P, driver 0.5.15): a line in the game's own file,
#                    Config's "640 x 240 (240p)" in the game's Resolution row. Until Config 0.18.0 a
#                    second one in this file had to be there too (Config's Settings switch "Enable
#                    240p mode", which made the entry selectable): ignored now, and taken out by
#                    Config 0.21.0 (gibletto's launchers took it for 240p in every start). Not for
#                    the benchmarks
#   analog_scan=15   the game's own Analog video row in Pinedra Collection (0.28.0): the analog output's
#   analog_scan=31   signal for that game, 15 kHz or 31 kHz, over Settings, Display's. Not read here: the
#                    daemon holds it in the core at the game's load (pinedrad.sh, game_scan), as it holds
#                    Settings, Display's
# The size the game keeps in its own configuration (CONFIG, a path in the game's data folder) is
# the game's: changed in its menu, or by Config (ports/config/gamecfg.c). pnd_keep=1 when CONFIG has
# a line matching PATTERN (grep's) and the caller set no pnd_w (the benchmark does): run.sh passes no
# size then.
# The game's data folder (Pinedra Collection 0.9.0): the game's own files and everything it writes
# (its settings, saves, screenshots) are there, the package's files (the engine, its libraries, the
# scripts) in the game's directory, where run.sh is (the caller's PWD; PND_DIR names it where run.sh
# works in a folder below it). pnd_data, found as MiSTer finds a core's games folder (every USB
# drive is checked for games/pinedra/; MiSTer numbers the USB drives in the order it finds them, so
# a recorded /media/usbN can name another drive after a reboot): games/pinedra/DIR on the first USB
# drive that has it (usb0 to usb7), then on the network share; else settings/paths.cfg's data.DIR=
# (Config records it for every game folder: where the update moved a game's files, an install put
# them, Move game files took them), else the games folder (games=, /media/fat/games/pinedra without)
# and DIR. Pinedra Collection's data_path finds it the same way. pnd_data_ok=1 when it is there; a
# folder on a USB drive or the share that is not mounted (unplugged) is not made on the card's root,
# and run.sh starts nothing then.
# For every game too, and without a line in a file: the instruments the runtime's two mixers play
# MIDI music with are named for their Timidity, unless the caller named others: SDL2_mixer and
# SDL_mixer 1.2 look where TIMIDITY_CFG says and then in /etc, where the MiSTer has none, and a game's
# music then stays silent without a word. EAWPats when it is there (eawpats.cfg, which
# pinedra_engine.py instruments downloads with the first game that has MIDI music: all 128 General MIDI
# instruments), else the package's FreePats (timidity.cfg, the runtime's: 72 of them, a part of a
# tune without its instrument is silent).
if [ -z "${TIMIDITY_CFG+x}" ]; then
    for _pnd_t in eawpats.cfg timidity.cfg; do
        [ -f /media/fat/pinedra/timidity/$_pnd_t ] && { export TIMIDITY_CFG=/media/fat/pinedra/timidity/$_pnd_t; break; }
    done
fi
_pnd_dir=${PND_DIR:-${PWD##*/}}
pnd_data=
for _pnd_m in /media/usb0 /media/usb1 /media/usb2 /media/usb3 /media/usb4 /media/usb5 /media/usb6 /media/usb7 /media/fat/cifs; do
    if [ -d "$_pnd_m/games/pinedra/$_pnd_dir" ] && grep -q " $_pnd_m " /proc/mounts 2> /dev/null; then
        pnd_data=$_pnd_m/games/pinedra/$_pnd_dir
        break
    fi
done
[ -n "$pnd_data" ] || pnd_data=$(sed -n "s/^data\.$_pnd_dir=//p" /media/fat/pinedra/settings/paths.cfg 2> /dev/null | tail -n 1)
if [ -z "$pnd_data" ]; then
    _pnd_g=$(sed -n 's/^games=//p' /media/fat/pinedra/settings/paths.cfg 2> /dev/null | tail -n 1)
    pnd_data=${_pnd_g:-/media/fat/games/pinedra}/$_pnd_dir
fi
pnd_data=${pnd_data%/}
pnd_data_ok=
case $pnd_data in
/media/usb[0-9]/*) _pnd_m=${pnd_data%"${pnd_data#/media/usb?}"} ;;
/media/fat/cifs/*) _pnd_m=/media/fat/cifs ;;
*) _pnd_m= ;;
esac
if [ -z "$_pnd_m" ] || grep -q " $_pnd_m " /proc/mounts 2> /dev/null; then
    mkdir -p "$pnd_data" 2> /dev/null && [ -w "$pnd_data" ] && pnd_data_ok=1
fi
[ -n "$pnd_data_ok" ] || echo "settings.sh: the game's data folder $pnd_data is not there (a drive not connected?)" >&2
_pnd_cfg=/media/fat/pinedra/settings/$1.cfg
_pnd_set=${pnd_w:+1}
_pnd_240=
pnd_addon=
_pnd_inv=
case $1 in
bench) pnd_fps= ;;
quake | armagon | dissolution | q2 | reckoning | groundzero | openlara | duke3d | doom | doom2 | plutonia | tnt) pnd_fps=1 ;;
*) pnd_fps=0 ;;
esac
case $1 in
q3 | teamarena) pnd_dl=1 ;;
*) pnd_dl= ;;
esac
case $1 in
openlara) _pnd_mips=1 ;;
*) _pnd_mips= ;;
esac
# Vertical sync: the game's own choice unless set, on for Doom's games, Tomb Raider, Duke Nukem 3D,
# Hexen's three, Super Geometry Dust, Voodoo Lights and Homeworld (and for every new game); Pinedra
# Collection has the same list (vsync_default)
case $1 in
doom | doom2 | plutonia | tnt | openlara | duke3d | hexen | heretic | deathkings | super-geometry-dust | voodoo-lights | homeworld) _pnd_vsync=1 ;;
*) _pnd_vsync= ;;
esac
# A file written by hand counts as Config's does (the multisampling, which no row sets any more, is
# set that way): Windows line ends (the carriage return at a value's end goes) and a last line
# without its line end (read fails on it, but has read it) are taken too
_pnd_cr=$(printf '\r')
if [ -f "$_pnd_cfg" ]; then
    while IFS='=' read -r _pnd_k _pnd_v || [ -n "$_pnd_k" ]; do
        _pnd_v=${_pnd_v%"$_pnd_cr"}
        case "$_pnd_k=$_pnd_v" in
        res=[0-9]*x[0-9]*) [ -n "$_pnd_set" ] || { pnd_w=${_pnd_v%x*} pnd_h=${_pnd_v#*x}; } ;;
        vsync=0 | vsync=1) _pnd_vsync=$_pnd_v ;;
        vsync=game) _pnd_vsync= ;;
        msaa=0) [ -n "${PND_MSAA+x}" ] || export PND_MSAA=0 ;;
        fps=0 | fps=1) pnd_fps=$_pnd_v ;;
        dl=0 | dl=1) [ -z "$pnd_dl" ] || pnd_dl=$_pnd_v ;;
        tex16=[012]) [ -n "${PND_TEX16+x}" ] || export PND_TEX16=$_pnd_v ;;
        mipmaps=[012]) _pnd_mips=$_pnd_v ;;
        addon=*/*) ;;
        addon=*) [ "$1" = bench ] || pnd_addon=$_pnd_v ;;
        invert_look=0 | invert_look=1) [ "$1" = bench ] || _pnd_inv=$_pnd_v ;;
        crt_240p=1) _pnd_240=1 ;;
        vrr=1) [ -n "${PND_VRR+x}" ] || export PND_VRR=1 ;;
        hz=25 | hz=[3-9][05] | hz=100) [ -n "${PND_HZ+x}" ] || export PND_HZ=$_pnd_v ;;
        cpu_mhz=800 | cpu_mhz=1000 | cpu_mhz=1200) [ -n "${PND_CPU_FORCE+x}" ] || export PND_CPU_FORCE=$_pnd_v ;;
        audio_ms=[1-9]*) [ -n "${PND_AUDIO_MS+x}" ] || export PND_AUDIO_MS=$_pnd_v ;;
        esac
    done < "$_pnd_cfg"
fi
[ -z "$_pnd_240" ] || [ "$1" = bench ] || [ -n "${PND_240P+x}" ] || export PND_240P=1
[ -n "${PND_MIPMAPS+x}" ] || [ -z "$_pnd_mips" ] || [ "$_pnd_mips" = 0 ] || export PND_MIPMAPS=$_pnd_mips
[ -n "${PND_VSYNC+x}" ] || [ -z "$_pnd_vsync" ] || export PND_VSYNC=$_pnd_vsync
_pnd_area=
if [ -f /media/fat/pinedra/settings/all.cfg ]; then
    while IFS='=' read -r _pnd_k _pnd_v || [ -n "$_pnd_k" ]; do
        _pnd_v=${_pnd_v%"$_pnd_cr"}
        case "$_pnd_k=$_pnd_v" in
        splash=0) [ -n "${PND_SPLASH+x}" ] || export PND_SPLASH=0 ;;
        tv_game=0) [ -n "${PND_TV_GAME+x}" ] || export PND_TV_GAME=0 ;;
        crt_area=[5-9][0-9]) _pnd_area=$_pnd_v ;;
        esac
    done < /media/fat/pinedra/settings/all.cfg
fi
# the player's clock (all.cfg's cpu_mhz=) is the driver's to read; not for a benchmark, which runs at
# the caller's PND_CPU_MHZ or at the clock as it is
[ "$1" != bench ] || [ -n "${PND_CPU_FORCE+x}" ] || export PND_CPU_FORCE=${PND_CPU_MHZ:-0}
if [ -n "$_pnd_area" ] && [ "$1" != bench ] && [ -z "${PND_SAFE+x}" ]; then
    export PND_SAFE=$_pnd_area
    if [ -z "$_pnd_set" ] && [ "${pnd_w:-640}x${pnd_h:-480}" = 640x480 ]; then
        pnd_w=$(( ((640 * _pnd_area + 50) / 100) & ~1 ))
        pnd_h=$(( ((480 * _pnd_area + 50) / 100) & ~1 ))
    fi
fi
# pnd_keep_by CONFIG PATTERN: the same check again, for a run.sh that knows which configuration
# counts only once it knows the data folder (Quake II's demo)
_pnd_caller=$_pnd_set
pnd_keep_by() {
    pnd_keep=
    [ -z "$_pnd_caller" ] && grep -q -- "$2" "${pnd_data:-.}/$1" 2> /dev/null && pnd_keep=1
    return 0
}
# Invert look: 1 inverted (the mark kept, so that 0 undoes it later), 0 undone where Pinedra had inverted
# it, else nothing (pnd_invert_set empty: the game as it is)
pnd_invert_set=
if [ "$1" = bench ]; then
    :
elif [ "$_pnd_inv" = 1 ]; then
    pnd_invert_set=1
    : > "${_pnd_cfg%.cfg}.invert" 2> /dev/null
elif [ -f "${_pnd_cfg%.cfg}.invert" ]; then
    pnd_invert_set=0
    rm -f "${_pnd_cfg%.cfg}.invert"
fi
pnd_keep=
_pnd_conf=$2
case "$_pnd_conf" in '' | /*) ;; *) _pnd_conf=$pnd_data/$_pnd_conf ;; esac
if [ -z "$_pnd_set" ] && [ -n "$2" ] && grep -q -- "$3" "$_pnd_conf" 2> /dev/null; then
    pnd_keep=1
fi
unset _pnd_cfg _pnd_set _pnd_k _pnd_v _pnd_area _pnd_240 _pnd_cr _pnd_dir _pnd_g _pnd_conf _pnd_inv
