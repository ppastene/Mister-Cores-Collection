#!/bin/bash
# run.sh - Super Geometry Dust (Turbochop's port, ports/super-geometry-dust/build.sh): his game as his
# setup installed it, in games/pinedra/super-geometry-dust on the SD card (Pinedra Collection runs his
# setup, which puts it there; Collection offers no Move for it). His own run.sh starts it, with
# Pinedra's settings (it reads settings.sh itself). The daemon starts this for the core
# "p_Super Geometry Dust", Pinedra Collection's launch and his own shortcut under _Other alike, so
# both get Pinedra Collection's Display settings and its Quit line
# The audio queue his release wants larger than SDL's three periods: his setup patches a private
# copy of Pinedra's libSDL2, but only release 20261127's (by its SHA-256), and leaves the standard
# queue (about 32 ms) with any other. PND_AUDIO_MS (runtime 0.5.61, doc/SDL2.md) gives it from here,
# 96 ms as the pull request to his repository did (not taken); his run.sh reads settings.sh, which
# keeps a value set before it (a game's own audio_ms= line is overruled: none of his writes one)
export PND_AUDIO_MS=${PND_AUDIO_MS:-96}
G=/media/fat/games/pinedra/super-geometry-dust
[ -x "$G/run.sh" ] || { echo "run.sh: Super Geometry Dust is not installed ($G/run.sh)"; exit 1; }
exec "$G/run.sh" "$@"
