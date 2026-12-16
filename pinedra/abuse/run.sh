#!/bin/sh
# Keep the engine separate from the installed game and user profile.
cd "$(dirname "$0")" || exit 1
PKG=$PWD
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ ! -f /media/fat/pinedra/settings.sh ] || . /media/fat/pinedra/settings.sh "${PND_GAME:-abuse}"
[ "${pnd_data_ok-1}" ] || exit 1
D=${pnd_data:-$PKG}
DATA=$D
# A manual installation can also put the game under data/.
[ -f "$DATA/abuse.lsp" ] || DATA=$D/data
[ -f "$DATA/abuse.lsp" ] || { echo "Abuse needs its game files. Use Get the game in Pinedra Collection." >&2; exit 1; }
export ABUSE_PATH="$DATA/" ABUSE_SAVE_PATH="$D/saves/" ABUSE_EFFECTS_FILE="$D/effects.txt"
export HOME="$ABUSE_SAVE_PATH"
mkdir -p "$HOME" || exit 1
[ -e "$HOME/settings.toml" ] || cp "$PKG/settings.default.toml" "$HOME/settings.toml" || exit 1
[ -e "$ABUSE_EFFECTS_FILE" ] || cp "$PKG/effects.default.txt" "$ABUSE_EFFECTS_FILE" || exit 1
if grep -q '^recorder=on' "$ABUSE_EFFECTS_FILE"; then export ABUSE_PERF=1; fi

# The engine handles both sticks and the safe area. Leave the driver's 240p choice intact.
unset PND_PAD_KEYS PND_PAD_MOUSE
export PND_MODE=640x480 PND_MSAA=0 PND_STICK_DPAD=0
export ABUSE_VIDEO_WIDTH=640 ABUSE_VIDEO_HEIGHT=480
export ABUSE_CRT_AREA=${PND_SAFE:-94}
export PND_SAFE=100
cd "$DATA" || exit 1
# Keep MIDI available immediately. The child stops when the engine exits.
unset ABUSE_CACHE_PID
if [ "${ABUSE_MUSIC_CACHE:-1}" = 1 ] && [ -x "$PKG/abuse-cache" ]; then
    nice -n 15 "$PKG/abuse-cache" --parent "$$" >> "$D/music-cache.log" 2>&1 &
    export ABUSE_CACHE_PID=$!
fi
exec stdbuf -oL -eL "$PKG/abuse-full" -nonet -size 384 240 -antialias "$@"
