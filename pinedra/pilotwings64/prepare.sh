#!/bin/sh
# pinedra_engine.py runs this after installing the cartridge and unpacking the pin.
cd "$(dirname "$0")" || exit 1
[ ! -f /media/fat/pinedra/settings.sh ] || . /media/fat/pinedra/settings.sh "${PND_GAME:-pilotwings64}"
[ "${pnd_data_ok-1}" ] || exit 1
D=${pnd_data:-$PWD/data}
[ -f "$D/pilotwings64.rom" ] || { echo "Put your US Pilotwings 64 dump in pinedra/install and install it"; exit 1; }
echo "expect 2"
exec python3 "$PWD/prepare.py" "$D"
