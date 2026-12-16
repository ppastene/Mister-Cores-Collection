#!/bin/bash
# pinedra_setup.sh - Pinedra Collection's one-time step after update_all (release/README.md, "Installing"),
# from MiSTer's Scripts menu once the update_all run with Pinedra's database
# (downloader_pinedra_gpu.ini on the card) has brought its files. A database only puts files on the
# card; this does what it cannot:
#   - the daemon's line in linux/user-startup.sh (the file made when there is none): the daemon
#     runs from every start and starts a game when the game's core loads; a file it cannot run
#     from is repaired (Windows line endings, the line after an exit: pinedrad.sh --startup)
#   - the daemon started now, or started again when one runs (the newest then runs)
#   - MiSTer's menu folder "Pinedra Collection" made ("Pinedra GPU" before 0.32.0, renamed), with Pinedra Collection's shortcut and one for each game
#     whose files are there (Pinedra Collection's --sync-menu): update_all's files alone put nothing
#     into the menu, so nothing is there that could not start before this has run
# Running it again changes nothing that is in place. The offline package's installer
# (pinedra_install.sh) does the same itself.
#
#     pinedra_setup.sh          the steps above
#     pinedra_setup.sh --off    the daemon's line out of user-startup.sh, the daemon stopped, the
#                               shortcuts and the folder out of the menu (before Pinedra leaves
#                               update_all)
FAT=/media/fat
PND=$FAT/pinedra
# the menu folder: in the folder of MiSTer's menu that Pinedra Collection's Storage page chose
# (settings/paths.cfg, menu=_Computer), at the menu's top without it or where that folder is gone
menu_dir() {
    local p
    p=$(sed -n 's/^menu=//p' "$PND/settings/paths.cfg" 2> /dev/null | tail -n 1)
    case "$p" in '' | */* | .*) p= ;; esac
    if [ -n "$p" ] && [ -d "$FAT/$p" ]; then echo "$FAT/$p/_Pinedra Collection"; else echo "$FAT/_Pinedra Collection"; fi
}
# the menu folder by its name before (_Pinedra GPU until Pinedra Collection 0.32.0): renamed to the new name in
# the same place, or, when that is there already, emptied of Pinedra's shortcuts and taken away
menu_old() {
    local new=$1 old m
    old="${1%/*}/_Pinedra GPU"
    [ -d "$old" ] || return 0
    if [ ! -e "$new" ]; then
        mv "$old" "$new" && return 0
    fi
    for m in "$old"/*.mgl; do
        [ -f "$m" ] && grep -q "pinedra/" "$m" && rm -f "$m"
    done
    rmdir "$old" 2> /dev/null || true
}
MENUDIR=$(menu_dir)
menu_old "$MENUDIR"
STARTUP=$FAT/linux/user-startup.sh

# the startup lines: a comment and the start, found by the daemon's path (as release/install.sh); put
# in and repaired by the daemon's own script (pinedrad.sh --startup), taken out here
startup_has() { grep -q 'pinedra/pinedrad.sh' "$STARTUP" 2> /dev/null; }
startup_remove() {
    startup_has || return 0
    grep -v -e 'pinedra/pinedrad.sh' -e '^# Pinedra GPU: starts' "$STARTUP" > "$STARTUP.pinedra"
    rm -f "$STARTUP" && mv "$STARTUP.pinedra" "$STARTUP"
}

echo "Pinedra Collection setup"
echo
if [ "${1:-}" = --off ]; then
    [ -x "$PND/pinedrad.sh" ] && "$PND/pinedrad.sh" --stop > /dev/null
    startup_remove
    if [ -f "$PND/cores.txt" ]; then
        while IFS='|' read -r n d s; do
            case "$n" in '' | '#'*) continue ;; esac
            rm -f "$MENUDIR/$n.mgl" "$MENUDIR/${n#p_}.mgl"
        done < "$PND/cores.txt"
    fi
    rm -f "$MENUDIR/ Pinedra Collection.mgl" "$MENUDIR/ Pinedra Config.mgl"
    # and any other shortcut to a core of Pinedra's (the games' load the shared core by <setname>)
    for m in "$MENUDIR"/*.mgl; do
        grep -q '<rbf>pinedra/' "$m" 2> /dev/null && rm -f "$m"
    done
    rmdir "$MENUDIR" 2> /dev/null
    echo "Pinedra's daemon is stopped and no longer starts with the MiSTer;"
    echo "Pinedra's shortcuts are out of the menu, the folder \"Pinedra Collection\" too when empty."
    echo "Then /media/fat/Scripts/update.sh --uninstall pinedra_gpu removes"
    echo "Pinedra's files, this script and downloader_pinedra_gpu.ini."
    exit 0
fi

# not the offline installer, which also puts this script into Scripts (a player ran this with the
# offline package beside it, after deleting the pinedra folder: told to run update_all)
if [ ! -f "$PND/pinedrad.sh" ] || [ ! -f "$PND/config/run.sh" ]; then
    echo "Pinedra's files are not on the card yet. Install them in one of two ways:"
    echo
    echo "With update_all: put downloader_pinedra_gpu.ini into the card's top folder"
    echo "(from https://github.com/pinedra-collection/db), run update_all,"
    echo "then this again."
    echo
    echo "Offline: this is not the offline installer. The newest release's"
    echo "pinedra_install.sh and pinedra-gpu-VERSION.tar.gz are at"
    echo "https://github.com/pinedra-collection/collection/releases/latest: copy"
    echo "both into Scripts, then run pinedra_install there."
    exit 1
fi
chmod +x "$PND/pinedrad.sh" "$PND/config/run.sh" "$PND/config/pinedra-config" 2> /dev/null

# the daemon's line (pinedrad.sh --startup, startup_fix): added when missing, and a file it cannot run
# from repaired (one saved with Windows line endings, a line put out with a #, one after an exit or
# after a program that does not return: it goes first). Not "there already" for any line naming the
# daemon, as it once was: Pinedra Collection stayed black after every reboot for a player
s=$("$PND/pinedrad.sh" --startup add) || { echo "ERROR: cannot write the daemon's line into $STARTUP"; exit 1; }
case "$s" in
added*) echo "The daemon now starts with the MiSTer ($STARTUP)." ;;
fixed\ plain) echo "Repaired $STARTUP: it had Windows line endings, which kept the daemon from"
    echo "starting with the MiSTer. It starts with the MiSTer again." ;;
fixed) echo "Repaired the daemon's line in $STARTUP: it now starts with the MiSTer." ;;
*) echo "The daemon starts with the MiSTer already ($STARTUP)." ;;
esac
"$PND/pinedrad.sh" --stop > /dev/null
sleep 1
"$PND/pinedrad.sh"
echo "The daemon runs."

ready=$("$PND/config/run.sh" --sync-menu 2> /dev/null | tail -n 1)
sync
echo
echo "Pinedra Collection $(cat "$PND/VERSION" 2> /dev/null) is set up."
echo "In MiSTer's menu: the folder \"Pinedra Collection\" with Pinedra Collection and the"
echo "games ready to play${ready:+ (${ready%% games*} games)}."
# "N of M games ready to play": the others need their files
nr=${ready%% *} nt=${ready#* of }
if [ -z "$ready" ] || [ "$nr" != "${nt%% *}" ]; then
    echo "For the other games, start \"Pinedra Collection\": it shows each game's"
    echo "files and installs them from your copy of the game (GOG or Steam)."
fi
# installed from the offline package and update_all without Pinedra's database: nothing updates it
# (a player stayed at 20261122 without the ini); the database's section with any address (pinedra.ai, or
# GitHub's since 2026-12-06)
if ! grep -qs '^\[pinedra_gpu\]' "$FAT"/downloader*.ini; then
    echo
    echo "update_all does not update Pinedra yet: downloader_pinedra_gpu.ini is not in"
    echo "the card's top folder. Put it there for the updates"
    echo "(https://github.com/pinedra-collection/db), or install each new release with"
    echo "its offline installer (https://github.com/pinedra-collection/collection/releases)."
fi
