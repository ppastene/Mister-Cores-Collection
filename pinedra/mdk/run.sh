#!/bin/bash
# Keep settings and saves with the player's data, including on USB and CIFS.
cd "$(dirname "$0")" || exit 1
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
. /media/fat/pinedra/settings.sh "${PND_GAME:-mdk}" user/settings.cfg '^exclusive_size=[0-9]*x[0-9]*'
[ "$pnd_data_ok" ] || exit 1
export MDK_DATA_DIR="$pnd_data" MDK_USER_DIR="$pnd_data/user"
mkdir -p "$MDK_USER_DIR" || exit 1
if [ ! -f "$MDK_DATA_DIR/TRAVERSE/TRAVSPRT.BNI" ]; then
    echo "Install the original MDK files in $MDK_DATA_DIR" >&2
    exit 1
fi
export MDK_PROFILE=hdmi
unset MDK_HDMI_MODE
size=${pnd_w:-640}x${pnd_h:-480}
case "$size" in
    640x480|720x540|800x600|960x720|640x360|960x540|1280x720) ;;
    *) size=640x480 ;;
esac
export PND_MODE="$size"
if [ -z "$pnd_keep" ]; then
    export MDK_HDMI_MODE="$size"
fi
if [ "$#" = 0 ]; then set -- --menu; fi
exec ./mdk --original --stereo=off "$@"
