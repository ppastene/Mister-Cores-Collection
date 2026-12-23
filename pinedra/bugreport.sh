#!/bin/bash
# bugreport.sh - One text file with what a bug report needs: the versions (Pinedra's package, the
# loaded core, the driver, MiSTer's main, Linux), the main program that runs and what the ini files
# say about Pinedra's cores, the sound device, Pinedra's cores, the games' settings, MiSTer.ini
# without its comments, the space, the processes and what else used the processor, the logs' last
# lines and the kernel's. Written to
# /media/fat/pinedra/bugreports/; prints the file's path below /media/fat (the card's root).
# Pinedra Collection runs it: its System page, and the error screen after a game stopped.
PND=$(cd "$(dirname "$0")" && pwd)
FAT=$(dirname "$PND")
OUT=$PND/bugreports
mkdir -p "$OUT" || exit 1
f=$OUT/bugreport-$(date +%Y%m%d-%H%M%S).txt

section() { printf '\n== %s\n' "$1"; }
tail_of() { [ -f "$1" ] && { section "$1 (its last $2 lines)"; tail -n "$2" "$1"; }; }

{
    echo "Pinedra Collection bug report, $(date '+%Y-%m-%d %H:%M:%S')"

    section "Versions"
    echo "Pinedra: $(cat "$PND/VERSION" 2> /dev/null || echo 'no VERSION file (not installed from a package)')"
    [ -f "$PND/VERSIONS" ] && sed 's/^/  /' "$PND/VERSIONS"
    core=$(cat /tmp/CORENAME 2> /dev/null)
    echo "Core loaded: $core"
    # the core's identity (its control block), read only on Pinedra's own cores: a read where another
    # core has nothing behind the bridge could stall the bus
    if [ "$core" = Pinedra ] || grep -q "^$core|" "$PND/cores.txt" 2> /dev/null; then
        dm=$(command -v devmem || echo /usr/sbin/devmem)
        # the tag and the level (the core's driver's), and the word a core writes its interface level into
        # (pinedrad.sh, core_interface): upper half, lower half
        echo "Core identity: $("$dm" 0x31000010 32 2> /dev/null), level $("$dm" 0x31000014 32 2> /dev/null), interface word $("$dm" 0x310000C4 32 2> /dev/null) $("$dm" 0x310000C0 32 2> /dev/null)"
    fi
    for x in "$PND/lib/libGL.so.1" "$PND/lib/libSDL2-2.0.so.0" "$PND/config/pinedra-config" "$FAT/MiSTer"; do
        [ -f "$x" ] && echo "$(md5sum < "$x" | cut -c1-32)  $(date -r "$x" '+%Y-%m-%d %H:%M')  ${x#"$FAT"/}"
    done
    echo "Linux: $(uname -a)"
    echo "Linux image: $(cat /MiSTer.version 2> /dev/null || echo '?')"
    # the certificate list curl checks the hosts with (update_all's, else Pinedra's), and each port whose own
    # main program starts it (cores.txt's "main": gibletto's) as its setup left it: Collection takes one as
    # set up with games/DIR/MANIFEST, his main and MiSTer.ini's section, its version games/DIR/VERSION
    if [ -f "$FAT/Scripts/.config/downloader/cacert.pem" ]; then echo "Certificates: update_all's"
    elif [ -f "$PND/cacert.pem" ]; then echo "Certificates: Pinedra's (update_all's not there)"
    else echo "Certificates: none"; fi
    for d in $(grep -v '^#' "$PND/cores.txt" 2> /dev/null | grep -E '\|main(\||$)' | cut -d'|' -f2 | sort -u); do
        g="$FAT/games/$d" up=$(echo "$d" | tr '[:lower:]' '[:upper:]')
        echo "$d: Pinedra names $(head -n 1 "$PND/$d/VERSION" 2> /dev/null || echo '?'), set up $(head -n 1 "$g/VERSION" 2> /dev/null || echo 'none')," \
             "MANIFEST $([ -f "$g/MANIFEST" ] && echo yes || echo no), MiSTer_$up $([ -f "$FAT/MiSTer_$up" ] && echo yes || echo no)"
    done

    # Where the card's updates come from: the ini files of MiSTer's Downloader that name Pinedra's database (the
    # first one in its order is the one it uses, pinedra_engine.py's db_home) with that section's lines, and the
    # package an offline install kept. A game's files come from one of the two (pinedra_engine.py install)
    section "update_all: Pinedra's database, and the offline package"
    n=0
    for i in "$FAT/downloader.ini" "$FAT"/downloader/*.ini "$FAT"/downloader_*.ini; do
        [ -f "$i" ] || continue
        case "${i##*/}" in .*) continue ;; esac
        grep -qi '^[[:space:]]*\[pinedra_gpu\]' "$i" || continue
        n=$((n + 1))
        echo "${i#"$FAT"/}:"
        tr -d '\r' < "$i" | awk 'tolower($0) ~ /^[ \t]*\[pinedra_gpu\]/ { on = 1; next } /^[ \t]*\[/ { on = 0 } on && NF { print "  " $0 }'
    done
    [ "$n" -gt 0 ] || echo "no ini file names Pinedra's database: update_all does not update this card"
    if [ -f "$PND/package.tar.gz" ]; then
        echo "offline package: $(wc -c < "$PND/package.tar.gz") bytes, $(date -r "$PND/package.tar.gz" '+%Y-%m-%d %H:%M')"
    else
        echo "offline package: none"
    fi

    # The main program that runs now, and what could make it another one for a core: a main= line
    # in a section of an ini file that applies to the core (its name, a prefix with *, a + line).
    # Sections named as one of Pinedra's cores come from elsewhere (Pinedra's block is
    # [Pinedra GPU] with + lines): another project's core of the same name, or the player's own.
    section "MiSTer's main program, and the ini files' sections for Pinedra's cores"
    for p in /proc/[0-9]*; do
        exe=$(readlink "$p/exe" 2> /dev/null) || continue
        case "${exe##*/}" in MiSTer*)
            echo "runs: $exe  $(md5sum < "$exe" | cut -c1-32)  $(date -r "$exe" '+%Y-%m-%d %H:%M')  started as: $(tr '\0' ' ' < "$p/cmdline")" ;;
        esac
    done
    names=$( { echo Pinedra; grep -v '^#' "$PND/cores.txt" 2> /dev/null | cut -d'|' -f1; } | tr '\n' '|')
    for i in "$FAT"/MiSTer*.ini; do
        [ -f "$i" ] || continue
        echo "-- ${i##*/} ($(date -r "$i" '+%Y-%m-%d %H:%M'))"
        awk -v names="$names" '
            BEGIN { n = split(tolower(names), nm, "|") }
            { sub(/\r$/, "") }
            /^[ \t]*[;#]/ || /^[ \t]*$/ { next }
            /^[ \t]*\[/ {
                h = $0; sub(/^[ \t]*\[/, "", h); sub(/\].*$/, "", h); sec = h; ours = 0
                l = tolower(h); star = index(l, "*")
                for (k = 1; k <= n; k++) {
                    if (nm[k] == "") continue
                    if (star ? substr(nm[k], 1, star - 1) == substr(l, 1, star - 1) : nm[k] == l) ours = 1
                }
                if (ours) print "  a section for a core of Pinedra'"'"'s name: [" h "]"
                next
            }
            { key = tolower($0); sub(/[ \t=].*$/, "", key) }
            ours { print "    " $0 }
            !ours && key == "main" { print "  in [" sec "]: " $0 }
        ' "$i"
    done

    # The sound: the kernel's device the games write to (SDL's mraudio driver paces its writes by the
    # queue read here: rptr moving and len small while a game plays), ALSA's cards for the others
    section "Sound"
    ls -l /dev/MrAudio 2>&1
    for i in 1 2 3; do
        cat /dev/MrAudio 2>&1
        usleep 200000 2> /dev/null || sleep 0.2
    done
    cat /proc/asound/cards 2> /dev/null
    grep -h "SDL mraudio\|main program" /tmp/pinedra_launch.log 2> /dev/null | tail -n 6

    # the loaded one's checksum (reading all of them takes seconds), the others' size and date
    section "Pinedra's cores (in the menu, and waiting for their game's data)"
    menu=$(sed -n 's/^menu=//p' "$PND/settings/paths.cfg" 2> /dev/null | tail -n 1)
    # (config/cores: the games' core at 125 MHz, Pinedra Collection's GPU clock)
    find "$FAT/_Pinedra Collection" "$FAT/_Pinedra GPU" ${menu:+"$FAT/$menu/_Pinedra Collection" "$FAT/$menu/_Pinedra GPU"} "$PND" -maxdepth 3 -name '*.rbf' 2> /dev/null | sort |
        while IFS= read -r c; do
        n=${c##*/}
        n=${n%.rbf}
        if [ "${n# }" = "$core" ]; then
            sum=$(md5sum < "$c" | cut -c1-32)
        else
            sum="$(stat -c %s "$c") bytes"
        fi
        echo "$sum  $(date -r "$c" '+%Y-%m-%d %H:%M')  ${c#"$FAT"/}"
    done
    echo "GPU clock in games: $(sed -n 's/^gpu_mhz=//p' "$PND/settings/all.cfg" 2> /dev/null | tail -n 1 | grep . || echo "125 (no line)"); 125 MHz kept: $(cat "$PND/settings/gpu125.ok" 2> /dev/null || echo no); trial running: $(cat "$PND/settings/gpu125.trial" 2> /dev/null || echo no); set back: $(cat "$PND/settings/gpu125.froze" 2> /dev/null || echo no)"

    section "The games' settings (Pinedra Collection's)"
    for s in "$PND"/settings/*.cfg; do
        [ -f "$s" ] && { echo "-- ${s##*/}"; cat "$s"; }
    done

    section "MiSTer.ini, without comments and empty lines"
    [ -f "$FAT/MiSTer.ini" ] && grep -v -E '^[[:space:]]*([;#]|$)' "$FAT/MiSTer.ini"

    section "Space and memory"
    df -h "$FAT" | tail -n 1
    free -m

    section "Processes"
    ps -o pid,ppid,args 2> /dev/null || ps

    # what else used the processor: Pinedra Collection's background check (Settings, CPU Activity, Processes) writes
    # its last 30 s every 2 s while it runs, so the file is as recent as Collection's last look
    section "Other programs on the processor (Pinedra Collection's background check)"
    if [ -f /tmp/pinedra_background.txt ]; then
        echo "written $(( $(date +%s) - $(stat -c %Y /tmp/pinedra_background.txt) )) s before this report"
        cat /tmp/pinedra_background.txt
    else
        echo "none (Pinedra Collection has not run since the MiSTer started)"
    fi

    tail_of /tmp/pinedra_launch.log 300
    # the log's end at the last start that failed on a core of its own (the daemon's failed_keep)
    tail_of /tmp/pinedra_failed.log 40
    tail_of /tmp/pinedrad.log 80
    tail_of "$PND/install.log" 60

    section "Kernel messages (the last 60)"
    dmesg 2> /dev/null | tail -n 60
} > "$f" 2>&1
sync
echo "${f#"$FAT"/}"
