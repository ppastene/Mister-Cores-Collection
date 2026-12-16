#!/bin/sh
# Hexen (dsda-doom 0.25.6) on the Pinedra GPU (the Pinedra core loaded). Arguments go to the
# engine, e.g. -warp 2 -skill 3, -timedemo demo1. The game data lie in the game's data folder
# (settings.sh's pnd_data, /media/fat/games/pinedra/hexen unless Pinedra Collection moved it): the full
# game's hexen.wad (version 1.1; the engine does not take the four-level demo's); the engine keeps
# its configuration (home/dsda-doom.cfg) and saved games in home/ there, its screenshots in the
# folder itself (the current one). heretic.sh and deathkings.sh are this script with their data.
# The package's dsda-doom.wad stays here, in the engine's own folder (DOOMWADDIR names it too).
cd "$(dirname "$0")"
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ -f /media/fat/pinedra/settings.sh ] && . /media/fat/pinedra/settings.sh "${PND_GAME:-hexen}"
D=${pnd_data:-$PWD}
[ "${pnd_data_ok-1}" ] || exit 1
PKG=$PWD
export DOOMWADDIR="$PKG"
cd "$D" || exit 1
export PND_MODE=1920x1080
export HOME="$D/home"
mkdir -p "$HOME"
# the data: PND_IWAD names another game's, PND_IWADS a list of them to take the first found of
# (heretic.sh: the full game's, the shareware's), PND_PWAD a file to load over it (deathkings.sh:
# the expansion's hexdd.wad; below, with the add-on)
IWAD=$PND_IWAD
for f in $PND_IWADS; do
    [ -z "$IWAD" ] && [ -f "$f" ] && IWAD=$f
done
IWAD=${IWAD:-${PND_IWADS%% *}}
IWAD=${IWAD:-hexen.wad}
[ -f "$IWAD" ] || { echo "run.sh: no $IWAD in $PWD (the game's data: Pinedra Collection's Install)"; exit 1; }
# the files over the game's: PND_PWAD's (Deathkings'), then the add-on: Pinedra Collection's Selected Add-on
# row (settings.sh's pnd_addon; PND_ADDON names one for a test), an entry in addons/ here: a WAD
# with a DeHackEd patch of its name beside it (.deh, .bex), a folder whose WADs and patches load in
# their names' order, or a patch alone; as the Doom port's run.sh. None over Heretic's shareware
# episode: a map pack needs the full game's textures and monsters
k=$#
[ -z "$PND_PWAD" ] || set -- "$@" -file "$PND_PWAD"
ADDON=${PND_ADDON-$pnd_addon}
case $ADDON in */*) ADDON= ;; esac
case $IWAD in *shareware/*)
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
    for f in "$A"/*; do case $f in $W) [ $# -gt $k ] || set -- "$@" -file; set -- "$@" "$f" ;; esac; done
    k=$#
    for f in "$A"/*; do case $f in $P1 | $P2) [ $# -gt $k ] || set -- "$@" -deh; set -- "$@" "$f" ;; esac; done
else
    case $A in
    $W) [ $# -gt $k ] || set -- "$@" -file
        set -- "$@" "$A"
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
SAVE="$HOME/save-${PND_GAME:-hexen}"
case $ADDON in
'') ;;
$W | $P1 | $P2) SAVE="$SAVE-addons/${ADDON%.*}" ;;
*) SAVE="$SAVE-addons/$ADDON" ;;
esac
mkdir -p "$SAVE"
CFG="$HOME/dsda-doom.cfg"
# The engine's configuration at the very first start: what differs from its own defaults. The
# engine writes the whole file when it ends and keeps these lines as they are then.
#   - the next and the previous weapon on ] and [ (the engine has no key for them, only a
#     gamepad's buttons, and the gamepad's buttons come as keys here: below)
#   - the OPL2 synthesizer's gain at 200 (four times the engine's 50). The music is the engine's
#     own synthesizer (build.sh), and at the engine's gain it lies about 20 dB under the effects:
#     measured on the device with both volumes at the engine's 8 of 15, the first map's song alone
#     at an average level of about 280 of 32,768 and the first demo's effects alone at about
#     2,900; by ear, the music very low. At 200 the song is about 8 dB under the effects, and
#     with the music volume at 15 its peaks are where the effects' are, without clipping. The
#     music volume itself stays at the engine's 8 (the first version of this script wrote the
#     Doom port's 2 here, which is for the runtime's instruments).
#   - the brightness at level 2 of the engine's 0 to 4 (usegamma, F11 steps through them): at 0 the
#     three games' dark maps are hard to see. Without a gamma ramp in the video output the engine
#     brightens its light table instead (its OpenGL light mode falls back to that without shaders).
if [ ! -f "$CFG" ]; then
    printf '%s\n' 'input_nextweapon 93 -1 -1 | 93 -1 -1 | 93 -1 -1' 'input_prevweapon 91 -1 -1 | 91 -1 -1 | 91 -1 -1' \
        'mus_opl_gain 200' 'usegamma 2' > "$CFG"
fi
cfg() { sed -n "s/^$1  *\([0-9]*\).*/\1/p" "$CFG" 2> /dev/null | head -1; }
# A configuration from before level 2 was the default: its 0 (the engine's default then) becomes 2,
# once (home/.usegamma2 marks it): a level picked with F11 afterwards stays, 0 too.
if [ ! -f "$HOME/.usegamma2" ]; then
    if [ "$(cfg usegamma)" = 0 ]; then
        sed 's/^\(usegamma  *\)0$/\12/' "$CFG" > "$CFG.gamma" && mv "$CFG.gamma" "$CFG"
    fi
    : > "$HOME/.usegamma2"
fi
# The gamepad: the runtime's SDL presses keys and moves the mouse for it (PND_PAD_KEYS,
# PND_PAD_MOUSE), the keys the engine has by default and the two above. A key bound anew in the
# engine's menu does not take its button along (the Doom port's script reads the bindings; this
# engine's file keeps them in another form, not read here yet). The left stick is the engine's own
# (since 0.4.0; as keys, it moved and strafed all or nothing): the engine reads the MiSTer gamepad
# as SDL's game controller (use_game_controller 1, for this start: -assign, below) for the left
# stick alone, its speed with the stick's tilt up to the player's class's own (the engine's
# movement limits are the class's); the right stick's sensitivity 0 there, as the mouse turns
# for it here, and no button of the pad bound in the engine (its file's input_ lines carry each
# binding's pad button third: set to -1 at every start), as the buttons come as keys.
# PND_HEXEN_STICK=keys: the left stick as keys again (up, down, A, D, all or nothing), the engine's pad off.
#   left stick   forward, back, strafe, with its tilt (keys: up, down, A, D)
#   d-pad        forward, back, turn; through the menus (the arrows alone: below)
#   A  use, in a menu Enter         B  jump (Hexen), in a menu back
#   X, Y  the inventory left and right (the mouse wheel's steps)     L  use the artifact
#   R, R2  fire                     L2  next weapon     left stick pressed  previous weapon
#   right stick pressed  fly up     Select  the map     Start  the menu
#   right stick  turns as the mouse does, PND_DOOM_TURN degrees a second at full tilt (240,
#                higher than the Doom port's 150)
#                whatever the engine's mouse sensitivity is (divided out here); looks up and
#                down when the engine's free look is on
# the engine's settings for this start (-assign, one list: the engine takes one -assign)
_assign=
_keys=a=space+return,b=ralt+backspace,x=wheeldown,y=wheelup,l=rshift,r=rctrl,r2=rctrl,l2=rightbracket,l3=leftbracket,r3=period,select=tab,start=escape,up=up,down=down,left=left,right=right
if [ "$PND_HEXEN_STICK" = keys ]; then
    _keys=$_keys,lsup=up,lsdown=down,lsleft=a,lsright=d
else
    # the full stick: the Fighter's run (60 forward, 59 to the side), linear from the dead zone (the
    # engine's 20 percent) to the stick's end; the other classes' run sooner, and walking at half
    _assign="use_game_controller=1 left_analog_sensitivity_x=60 left_analog_sensitivity_y=60"
    _assign="$_assign right_analog_sensitivity_x=0 right_analog_sensitivity_y=0"
    # the engine's own pad buttons for a file that has no line for them yet: its built-in bindings
    # (m_misc.c, 22 inputs with a pad button) stay on until the engine saves its file, which a game
    # ended by a core change (as the daemon ends it) never does, and then Start opened its menu and
    # the key Escape shut it at once. Each written as the engine's keys and mouse buttons with no
    # pad button
    while read -r k a b; do
        grep -q "^$k " "$CFG" 2> /dev/null || echo "$k $a $b -1 | $a $b -1 | $a $b -1" >> "$CFG"
    done << 'PAD'
input_strafe 0 1
input_autorun 186 -1
input_reverse 47 -1
input_use 32 -1
input_flyup 46 -1
input_flydown 44 -1
input_fire 157 0
input_map 9 -1
input_menu_down 175 -1
input_menu_up 173 -1
input_menu_left 172 -1
input_menu_right 174 -1
input_menu_backspace 127 -1
input_menu_enter 13 -1
input_menu_escape 27 -1
input_menu_clear 200 -1
input_use_artifact 182 -1
input_invleft 236 -1
input_invright 235 -1
input_jump 184 -1
PAD
    if [ -f "$CFG" ]; then
        sed '/^input_/s/\(-\{0,1\}[0-9][0-9]* -\{0,1\}[0-9][0-9]*\) -\{0,1\}[0-9][0-9]*/\1 -1/g' "$CFG" > "$CFG.pad" &&
            if cmp -s "$CFG" "$CFG.pad"; then rm -f "$CFG.pad"; else mv "$CFG.pad" "$CFG"; fi
    fi
fi
# The d-pad presses the arrows alone. Up to 0.4.0 it pressed the arrow and the engine's letter for
# the move (W S E Q), and in a menu the letter took the cursor to the item it starts: down went to
# Save Game, right to Quit Game, left in Options to End Game (a player's report: "weird controller
# issues when pressing down in the menus in Heretic"). The engine's own keys for the moves are
# letters alone, so the arrows are added to forward, back and the turns in its file at every
# start, its other keys kept: name, the engine's key and mouse button, the arrow
_arrows='input_forward 119 2 173
input_backward 115 -1 175
input_turnleft 101 -1 172
input_turnright 113 -1 174'
printf '%s\n' "$_arrows" | while read -r k a m r; do
    grep -q "^$k " "$CFG" 2> /dev/null || echo "$k $a,$r $m -1 | $a,$r $m -1 | $a,$r $m -1" >> "$CFG"
done
awk -v list="$(printf '%s\n' "$_arrows" | awk '{ printf "%s=%s;", $1, $4 }')" '
BEGIN { n = split(list, L, ";"); for (i = 1; i <= n; i++) if (split(L[i], f, "=") == 2) arrow[f[1]] = f[2] }
($1 in arrow) {
    k = arrow[$1]; rest = $0; sub(/^[^ ]+ +/, "", rest)
    np = split(rest, p, "|"); out = $1
    for (i = 1; i <= np; i++) {
        # no name right before a parenthesis: the busybox awk of the MiSTer reads that as a call
        sep = " "
        if (i > 1) sep = " | "
        if (split(p[i], f, " ") < 3) { out = out sep p[i]; continue }
        keys = f[1]
        if (keys == "0") keys = k
        else if (index("," keys ",", "," k ",") == 0) keys = keys "," k
        out = out sep keys " " f[2] " " f[3]
    }
    print out; next
}
{ print }' "$CFG" > "$CFG.arrows" &&
    if cmp -s "$CFG" "$CFG.arrows"; then rm -f "$CFG.arrows"; else mv "$CFG.arrows" "$CFG"; fi
export PND_PAD_KEYS="${PND_PAD_KEYS-$_keys}"
# mouse counts a second: 16 of the engine's 65,536 a turn each at its sensitivity 10
_sens=$(cfg mouse_sensitivity_horiz); [ "${_sens:-0}" -gt 0 ] 2> /dev/null || _sens=10
_turn=$(( ${PND_DOOM_TURN:-240} * 1138 / 10 / _sens ))
_look=0
if [ "$(cfg allow_freelook)" = 1 ]; then
    _sens=$(cfg mouse_sensitivity_mlook); [ "${_sens:-0}" -gt 0 ] 2> /dev/null || _sens=10
    _look=$(( ${PND_DOOM_TURN:-240} * 1138 / 10 / _sens ))
fi
# Invert look (Collection 0.35.0): the right stick's look rate negative (the mouse's own stays; with allow_freelook
# off the stick does not look at all)
[ "$pnd_invert_set" = 1 ] && _look=$((-_look))
export PND_PAD_MOUSE="${PND_PAD_MOUSE-$_turn,$_look}"
# the size: Pinedra Collection's (640 x 480 without), as a window (on the Pinedra GPU a window is the
# screen), the OpenGL renderer
# Pinedra Collection's Show FPS: the engine's own counter, set for this start over what its file keeps
# (none for the benchmarks, which leave it as it is)
case "$pnd_fps" in 0 | 1) _assign="$_assign dsda_show_fps=$pnd_fps" ;; esac
# the engine's menu as it runs (its Video mode said "Software" while OpenGL ran): -vidmode gl and
# the size below count for the first window only, while the menu shows the file's videomode (the
# engine's default "Software") and a change there makes the window anew at the file's
# screen_resolution (its default 640 x 480, not Pinedra Collection's size). For this start both are
# set to what runs, so the menu shows OpenGL and a change keeps the size
_assign="$_assign videomode=OpenGL screen_resolution=${pnd_w:-640}x${pnd_h:-480}"
[ -z "$_assign" ] || set -- -assign $_assign "$@"
exec "$PKG/dsda-doom" -iwad "$IWAD" -config "$CFG" -save "$SAVE" -vidmode gl \
    -width "${pnd_w:-640}" -height "${pnd_h:-480}" -window "$@"
