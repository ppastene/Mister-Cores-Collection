#!/bin/sh
cd "$(dirname "$0")" || exit 1
PKG=$PWD
export LD_LIBRARY_PATH=/media/fat/pinedra/lib
[ ! -f /media/fat/pinedra/settings.sh ] || . /media/fat/pinedra/settings.sh "${PND_GAME:-pilotwings64}"
[ "${pnd_data_ok-1}" ] || exit 1
D=${pnd_data:-$PWD/data}
[ -x "$PKG/pilotwings64" ] || { echo "Install Pilotwings 64 in Pinedra Collection first"; exit 1; }
# Recover a manual copy or an interrupted install.
if ! echo "eecbf9c00aba23d68eedb4a788eb588a18b8b16d9e8f8e684f64d29b302745b5  $D/pilotwings64.dat" |
     sha256sum -c - >/dev/null 2>&1; then
    sh "$PKG/prepare.sh" || exit 1
fi
cd "$D" || exit 1
. "$PKG/display.sh" || exit 1
pw64_settings /media/fat/pinedra/settings/pilotwings64.cfg
pw64_hdmi
exec "$PKG/pilotwings64" pilotwings64.dat play
