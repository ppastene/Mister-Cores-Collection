#!/bin/bash
cd "$(dirname "$0")" || exit 1
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
. /media/fat/pinedra/settings.sh "${PND_GAME:-darkforces}" user/settings.ini '^hdmiMode=[0-6]'
[ "$pnd_data_ok" ] || exit 1
export TFE_GAME_DATA="$pnd_data" TFE_DATA_HOME="$pnd_data/user"
for file in DARK.GOB SOUNDS.GOB SPRITES.GOB TEXTURES.GOB LFD/AGENTMNU.LFD LFD/MENU.LFD; do
    [ -s "$pnd_data/$file" ] || { echo "Missing $pnd_data/$file" >&2; exit 1; }
done
mkdir -p "$TFE_DATA_HOME" || exit 1
# Initial or forced resolution. After the first save, Config and TFE share hdmiMode.
modes=(640x480 720x540 800x600 960x720 640x360 960x540 1280x720)
mode=0
for i in "${!modes[@]}"; do
    if [ "${pnd_w:-640}x${pnd_h:-480}" = "${modes[i]}" ]; then mode=$i; fi
done
export PND_MODE="${modes[mode]}" TFE_COLLECTION_MODE="$mode"
if [ -n "$pnd_keep" ]; then export TFE_COLLECTION_MODE=saved; fi
export PND_AUDIO_CORE="${PND_AUDIO_CORE:-1}" PND_DRIVER_CORE="${PND_DRIVER_CORE:-0}"
exec ./darkforces-mister "$@"
