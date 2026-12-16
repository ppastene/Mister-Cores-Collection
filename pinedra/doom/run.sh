#!/bin/sh
# Doom (PrBoom+) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the engine, e.g.
# -warp 1 3 -skill 3 (episode 1, map 3), -timedemo demo3. The game data lie in the game's data
# folder (settings.sh's pnd_data, /media/fat/games/pinedra/doom unless Pinedra Collection moved it): the
# full game's doom.wad or the shareware's doom1.wad (in shareware/); the engine keeps its
# configuration (home/prboom-plus.cfg) and saved games in home/ there, and its screenshots in the
# folder itself (the current one). The package's prboom-plus.wad stays here, in the engine's own
# folder, the first the engine searches (DOOMWADDIR names it too).
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-doom}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
PKG=$PWD
export DOOMWADDIR="$PKG"
cd "$D" || exit 1
# music: the game's is MIDI, played by the runtime's SDL2_mixer (its Timidity) with the instruments
# settings.sh names (TIMIDITY_CFG: EAWPats once pinedra_engine.py has downloaded them, else the
# package's FreePats, both in /media/fat/pinedra/timidity)
export PND_MODE=1920x1080
export HOME="$D/home"
mkdir -p "$HOME"
# the data: the full game's doom.wad (Pinedra Collection's Install), else the shareware's doom1.wad (its
# Get the demo); PND_IWAD names another: Doom II's and Final Doom's start scripts (doom2.sh,
# plutonia.sh, tnt.sh) and the benchmark (the shareware's, whose demos it plays)
IWAD=$PND_IWAD
for f in doom.wad doom1.wad shareware/doom1.wad; do
    [ -z "$IWAD" ] && [ -f "$f" ] && IWAD=$f
done
# the add-on: Pinedra Collection's Selected Add-on row (settings.sh's pnd_addon; PND_ADDON names one for a
# test), an entry in addons/ here: a WAD with a DeHackEd patch of its name beside it (.deh, .bex),
# a folder whose WADs and patches load in their names' order, or a patch alone. The engine reads a
# patch inside a WAD (DEHACKED) and its UMAPINFO (episodes, names, order) itself. None over the
# shareware episode: a map pack needs the full game's textures and monsters
ADDON=${PND_ADDON-$pnd_addon}
case $ADDON in */*) ADDON= ;; esac
case $IWAD in shareware/* | doom1.wad)
    [ -z "$ADDON" ] || echo "run.sh: the shareware episode takes no add-on ($ADDON not loaded)"
    ADDON= ;;
esac
if [ -n "$ADDON" ] && [ ! -e "addons/$ADDON" ]; then
    echo "run.sh: no add-on $ADDON in $PWD/addons: the game alone"
    ADDON=
fi
W='*.[wW][aA][dD]' P1='*.[dD][eE][hH]' P2='*.[bB][eE][xX]'
A=addons/$ADDON
if [ -z "$ADDON" ]; then
    :
elif [ -d "$A" ]; then
    k=$#
    for f in "$A"/*; do case $f in $W) [ $# -gt $k ] || set -- "$@" -file; set -- "$@" "$f" ;; esac; done
    k=$#
    for f in "$A"/*; do case $f in $P1 | $P2) [ $# -gt $k ] || set -- "$@" -deh; set -- "$@" "$f" ;; esac; done
else
    case $A in
    $W) set -- "$@" -file "$A"
        # its patch: a .deh or .bex of its name in any case (AV.DEH beside av.wad), as Collection's list
        k=$#
        b=$(printf '%s' "${A%.*}" | tr 'A-Z' 'a-z')
        for f in addons/*; do
            case $f in $P1 | $P2) ;; *) continue ;; esac
            [ "$(printf '%s' "${f%.*}" | tr 'A-Z' 'a-z')" = "$b" ] || continue
            [ $# -gt $k ] || set -- "$@" -deh
            set -- "$@" "$f"
        done ;;
    *) set -- "$@" -deh "$A" ;;
    esac
fi
[ -z "$ADDON" ] || echo "run.sh: the add-on $ADDON"
# saved games: each game's own folder (the engine names them by their slot alone), an add-on's in
# one of its own below save-GAME-addons/ (a game saved on an add-on's map loads only with it)
SAVE="$HOME/save-${PND_GAME:-doom}"
case $ADDON in
'') ;;
$W | $P1 | $P2) SAVE="$SAVE-addons/${ADDON%.*}" ;;
*) SAVE="$SAVE-addons/$ADDON" ;;
esac
mkdir -p "$SAVE"
# the gamepad: the engine knows eight buttons and one stick, and nothing of them in its menus, so
# the runtime's SDL presses keys and moves the mouse for it (PND_PAD_KEYS, PND_PAD_MOUSE: the
# runtime's SDL input driver). The keys are the ones the engine's configuration has for
# each function at this start (its defaults when there is none yet), so a key bound anew in the
# engine's menu takes its button along from the next start on:
#   left stick   forward, back (the arrows, which the port's patch has move beside the bound
#                keys, and which move through the menus), strafe (comma, period: the patch's too)
#   d-pad        forward, back, turn; through the menus
#   A  use, in a menu Enter     B, L2  run, B in a menu back     X, Y  previous, next weapon
#   L  use     R, R2  fire      Select  the map                  Start  the menu
#   right stick  turns as the mouse does, PND_DOOM_TURN degrees a second at full tilt (150)
#                whatever the engine's mouse sensitivity is (divided out here); looks up and
#                down when the engine's mouse look is on
CFG="$HOME/prboom-plus.cfg"
cfg() { sed -n "s/^$1  *\([0-9a-fx]*\).*/\1/p" "$CFG" 2> /dev/null | head -1; }
# an engine's key code as the runtime's name for it ($2 when the code is none it knows)
key() {
    case "$1" in
    0x20) echo space ;; 0xd) echo return ;; 0x9) echo tab ;; 0x1b) echo escape ;; 0x7f) echo backspace ;;
    0x9d) echo rctrl ;; 0xb6) echo rshift ;; 0xb8) echo ralt ;; 0x2c) echo comma ;; 0x2e) echo period ;;
    0xac) echo left ;; 0xae) echo right ;; 0xad) echo up ;; 0xaf) echo down ;;
    0xe0) echo mouse1 ;; 0xe1) echo mouse2 ;; 0xe2) echo mouse3 ;; 0xeb) echo wheelup ;; 0xec) echo wheeldown ;;
    0x3[0-9] | 0x6[1-9a-f] | 0x7[0-9a]) printf "\\$(printf %03o $(($1)))\n" ;;
    *) echo "$2" ;;
    esac
}
_use=$(key "$(cfg key_use)" space) _fire=$(key "$(cfg key_fire)" rctrl) _run=$(key "$(cfg key_speed)" rshift)
_map=$(key "$(cfg key_map)" tab) _next=$(key "$(cfg key_nextweapon)" wheelup) _prev=$(key "$(cfg key_prevweapon)" wheeldown)
_enter=$(key "$(cfg key_menu_enter)" return) _back=$(key "$(cfg key_menu_backspace)" backspace)
export PND_PAD_KEYS="${PND_PAD_KEYS-a=$_use+$_enter,b=$_run+$_back,x=$_prev,y=$_next,l=$_use,r=$_fire,r2=$_fire,l2=$_run,select=$_map,start=escape,up=up,down=down,left=left,right=right,lsup=up,lsdown=down,lsleft=comma,lsright=period}"
# mouse counts a second: 16 of the engine's 65,536 a turn each at its sensitivity 10
_sens=$(cfg mouse_sensitivity_horiz); [ "${_sens:-0}" -gt 0 ] 2> /dev/null || _sens=10
_turn=$(( ${PND_DOOM_TURN:-150} * 1138 / 10 / _sens ))
_look=0
if [ "$(cfg movement_mouselook)" = 1 ]; then
    _sens=$(cfg mouse_sensitivity_mlook); [ "${_sens:-0}" -gt 0 ] 2> /dev/null || _sens=10
    _look=$(( ${PND_DOOM_TURN:-150} * 1138 / 10 / _sens ))
fi
# Invert look (Collection 0.35.0): the right stick's look rate negative (the mouse's own stays; with movement_mouselook
# off the stick does not look at all)
[ "$pnd_invert_set" = 1 ] && _look=$((-_look))
export PND_PAD_MOUSE="${PND_PAD_MOUSE-$_turn,$_look}"
# the light mode: fog based, the port's default since 0.2.1 (the picture darkens with the distance,
# as the game's own renderer did; the engine's glboom kept each sector's light at every distance),
# and the video mode OpenGL in the menu (the engine's 8bit showed a renderer the game didn't use:
# -vidmode gl below wins). Once, for a configuration saved before with the old defaults; a mode
# chosen in the engine's menu since then stays
if [ ! -f "$HOME/.pinedra-lightmode" ]; then
    [ ! -f "$CFG" ] || sed -i -e 's/^gl_lightmode\( *\)0$/gl_lightmode\12/' -e 's/^videomode\( *\)"8bit"$/videomode\1"OpenGL"/' "$CFG"
    : > "$HOME/.pinedra-lightmode"
fi
# Pinedra Collection's Show FPS: the frame rate at the top right (the port's patch)
[ "$pnd_fps" != 1 ] || export PND_DOOM_FPS=1
# the size: Pinedra Collection's (640 x 480 without), as a window (on the Pinedra GPU a window is the
# screen), the OpenGL renderer
# the engine's menu as it runs (as in the Hexen port, the same engine's): -vidmode gl and the size
# below count for the first window only, while the menu shows the file's videomode and
# screen_resolution, and a change there makes the window anew at the file's size (640 x 480 by
# default, not Pinedra Collection's). At every start both are set to what runs (a configuration the
# engine has not written yet: its first start, the defaults)
[ ! -f "$CFG" ] || sed -i -e 's/^videomode\( *\)".*"$/videomode\1"OpenGL"/' \
    -e "s/^screen_resolution\\( *\\)\".*\"\$/screen_resolution\\1\"${pnd_w:-640}x${pnd_h:-480}\"/" "$CFG"
exec "$PKG/prboom-plus" -iwad "$IWAD" -config "$CFG" -save "$SAVE" -vidmode gl -width "${pnd_w:-640}" -height "${pnd_h:-480}" -nofullscreen "$@"
