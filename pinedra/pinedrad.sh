#!/bin/bash
# pinedrad.sh - Pinedra's daemon: Main loads cores but starts no programs; this starts them. At
# every core load (Main writes /tmp/CORENAME, watched with inotify, no polling) it looks the core's
# name up in cores.txt ("Name|DIR|SCRIPT") and, for a core of Pinedra's, starts DIR/SCRIPT.sh, the
# game (or Pinedra Collection) on its own core. A game quit by the player (status 0) loads the menu,
# as launch.sh does. One whose core went away (another core loaded from the OSD, or this one again:
# the driver leaves with status 75, and leaves a note in the file PND_GONE_NOTE names, a file of
# each start's own, for an engine that ends with a status of its own, such as an _exit(0) on
# SIGTERM) leaves things to that load. One that ends any other way on its own core (a crash, a start
# that failed) gets Pinedra Collection's error screen (config/run.sh --error: how it ended, the
# log's last lines, a bug report), then the menu. A game on a core that is not the shared one gets
# that screen too, on Pinedra Collection's core, which is loaded for it (failed_keep, failed_show).
# Pinedra Collection's Play writes the game to start into /tmp/pinedra_next ("DIR SCRIPT", or "mgl PATH":
# that shortcut as it is, for gibletto's ports, whose own MiSTer main starts them): the daemon
# loads that game's shortcut in the menu folder (menu_dir, "/media/fat/_Pinedra Collection" or inside the
# menu's folder Config's Storage page chose; PND_CORES another, for tests: NAME.mgl, so that main's
# core browser stays in that folder), else a shortcut of its own in /tmp to the shared core under the
# game's core name (every game runs on Pinedra Collection's core, config/Pinedra Collection.rbf, named by the
# shortcut's <setname>, Config 0.13.0), else, from a version before, the game's own core
# (DIR/NAME.rbf), and otherwise starts the game on the core that runs. The core "Pinedra"
# (launch.sh's, the Scripts entries') is not the daemon's.
# Programs of others (the SDK: ports and emulators outside the package): a file in
# pinedra/cores.d/ (any name ending in .txt, update_all databases of other projects can bring one)
# with lines "NAME|PROGRAM" starts PROGRAM (an absolute path, or one below /media/fat) when the
# shared core is loaded under NAME (a shortcut with <setname>NAME</setname>), as a game of
# Pinedra's: the same hello and position, the error screen when it fails, the menu when it ends with
# 0. Pinedra's own table comes first: a name there is Pinedra's. Only on Pinedra's core (/tmp/RBFNAME
# Pinedra Collection or Pinedra): the daemon writes into the core's control block.
# At its start it marks Pinedra's programs executable (files from update_all can come without the bit,
# where the card's file system keeps it), starts the program of the core that is loaded already, and
# then brings the menu's shortcuts up to date (Pinedra Collection's --sync-menu, which makes
# the menu folder too: update_all's files alone put nothing into the menu, and points the games'
# shortcuts at the core for the player's GPU clock), in the background and while no program is on the
# core. update_all replaces this file while it runs: at the next core load with no
# program on the core it starts the new one in its place.
# One program on the core at a time, whoever started it (an earlier daemon, a script by hand):
# a program is a process with Pinedra's libGL mapped. At a core load one that runs still gets 5 s to
# leave (the driver's status 75 once its core went away), then it is stopped, its caretakers first.
# A daemon that starts while a program runs (an update restarted it) starts none.
#
#     pinedrad.sh            starts it detached (one instance; log /tmp/pinedrad.log)
#     pinedrad.sh --stop     ends it (by the PID in its lock file)
#     pinedrad.sh --startup add|repair    the daemon's line in linux/user-startup.sh (startup_fix,
#                            below): pinedra_setup and the installer add it, the daemon repairs it
#
# One instance (a lock), detached from the caller, MiSTer_cmd written with a time limit (Main reads
# it; without Main an open blocks), and nothing killed by a pattern its own command line could
# match.
PND=/media/fat/pinedra
FAT=/media/fat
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
cores_dir() { if [ -n "${PND_CORES:-}" ]; then echo "$PND_CORES"; else menu_dir; fi; }
MENU=/media/fat/menu.rbf
TABLE=$PND/cores.txt
LOCK=/tmp/pinedrad.lock

# The boot starts the daemon from MiSTer's linux/user-startup.sh (PND_STARTUP names another file,
# for the installer's tests). A player's report: Pinedra Collection black after every reboot, fine
# after pinedra_setup, which started the daemon but took any line naming it as "starts with the
# MiSTer already". Windows line endings must not keep it from working, so the file is made plain:
# Windows line endings (CR LF: sh takes the CR as part of a command, and "pinedrad.sh\r" is not
# found; a "#!/bin/sh\r" does not run at all) and a UTF-8 byte order mark taken out, every line's,
# the others' too (theirs fail the same way). The daemon's line goes first, right below the #! line,
# so that nothing before it (an exit, a program that does not return) keeps it from running: the
# daemon detaches at once, so it holds up nothing after it. The line ends in a comment: a CR an
# editor puts there later stays in the comment. The file before the first change is kept once as
# user-startup.sh.before-pinedra; a file already as wanted is not written.
# $1 add: the line put in when it is missing (pinedra_setup, the installer); repair: only when the
# file has an active line of the daemon's (the daemon at every start: pinedra_setup --off, which takes
# the line out, or a line a player put a # before, stays off). Prints what it did: "added", "fixed"
# (with "plain" when it took CRs or a BOM out), or nothing when the file was right.
STARTUP=${PND_STARTUP:-/media/fat/linux/user-startup.sh}
STARTUP_CMT='# Pinedra GPU: starts Pinedra Collection and its games when their core loads (one instance)'
STARTUP_LINE='[ -e /media/fat/pinedra/pinedrad.sh ] && /media/fat/pinedra/pinedrad.sh # Pinedra GPU'
startup_fix() {
    local mode=$1 f=$STARTUP plain= bom
    bom=$(printf '\357\273\277')
    if [ ! -f "$f" ]; then
        [ "$mode" = add ] || return 0
        mkdir -p "${f%/*}" && printf '#!/bin/sh\n%s\n%s\n' "$STARTUP_CMT" "$STARTUP_LINE" > "$f.pinedra" &&
            mv "$f.pinedra" "$f" && echo added
        return
    fi
    [ "$mode" = add ] || grep -q '^[^#]*pinedra/pinedrad\.sh' "$f" || return 0
    grep -q "$(printf '\r')" "$f" && plain=1
    [ "$(head -c 3 "$f")" = "$bom" ] && plain=1
    # ours out wherever they are (the daemon's lines, active or not, and their comments, old and new),
    # then in again below the #! line, or first when there is none
    awk -v cmt="$STARTUP_CMT" -v line="$STARTUP_LINE" -v bom="$bom" '
        { gsub(/\r/, "") }
        NR == 1 && index($0, bom) == 1 { $0 = substr($0, 4) }
        /pinedra\/pinedrad\.sh/ || /^# Pinedra GPU: starts/ { next }
        !done && NR == 1 && /^#!/ { print; print cmt; print line; done = 1; next }
        !done { print cmt; print line; done = 1 }
        { print }
        END { if (!done) { print cmt; print line } }' "$f" > "$f.pinedra" || { rm -f "$f.pinedra"; return 1; }
    if cmp -s "$f" "$f.pinedra"; then
        rm -f "$f.pinedra"
        return 0
    fi
    local had=
    grep -q '^[^#]*pinedra/pinedrad\.sh' "$f" && had=1
    [ -f "$f.before-pinedra" ] || cp "$f" "$f.before-pinedra"
    rm -f "$f" && mv "$f.pinedra" "$f" || return 1
    if [ -n "$had" ]; then echo "fixed${plain:+ plain}"; else echo "added${plain:+ plain}"; fi
}

case "${1:-}" in
--stop)
    p=$(cat "$LOCK" 2>/dev/null)
    [ -n "$p" ] && [ -d "/proc/$p" ] && kill "$p" && echo "stopped $p"
    exit 0
    ;;
--startup)
    startup_fix "${2:-repair}"
    exit $?
    ;;
--detached)
    ;;
*)
    setsid "$0" --detached >> /tmp/pinedrad.log 2>&1 < /dev/null &
    exit 0
    ;;
esac

# the lock is the daemon's alone: what it starts closes descriptor 9 (a game holding it would keep
# a daemon started after this one out, and then no core load would start anything)
exec 9>> "$LOCK"
flock -n 9 || { echo "$(date +%T) another pinedrad runs"; exit 0; }
echo $$ > "$LOCK"
read -r t_start _ < /proc/uptime      # (the watch line says how long the start took)

log() { echo "$(date +%T) $*"; }
# the boot's line as it should be (startup_fix): a file saved on Windows starts the daemon again from
# the next boot on
case "$(startup_fix repair 2>&1)" in
fixed\ plain) log "$STARTUP: Windows line endings taken out, the daemon's line put first" ;;
fixed) log "$STARTUP: the daemon's line put first" ;;
esac
mister_cmd() { timeout 5 sh -c "echo '$1' > /dev/MiSTer_cmd" || log "MiSTer_cmd: no answer"; }
corename() { cat /tmp/CORENAME 2>/dev/null; }

# Other projects' daemons that keep working on a timer while a core not their own runs, and a game on
# the same ARM core loses that time (a stutter every few seconds):
#   - the hybrid ports' launcher (danik_hybrid_ports.sh) starts about ten small programs a second and
#     some fifty every ten seconds
#   - Zaparoo's service polls its readers and moves its own threads onto the first ARM core every
#     second, the core a game runs on
#   - MisterZine's launcher watcher looks at two files every 100 ms
#   - MiSTer Frontier's Master_Daemon.sh starts about six small programs a second (cat, pidof, tr, sed,
#     sleep)
#   - Remote (mrext's remote.sh) at times reads every arcade file on the card, for minutes. The lowest
#     priority does not help there: the reading is the kernel's work
# Each one is held (SIGSTOP) while one of Pinedra's games runs, and goes on (SIGCONT) at the next load
# of Pinedra Collection or of another core, and at this daemon's end. (Zaparoo's cards and
# MisterZine's exit chord do nothing until then, and Remote's page does not answer: the OSD leaves the game. Frontier's cores start as
# before: it is let go at the core's load, before it looks.) Pinedra Collection's
# Settings, CPU Activity, has a switch for each (all.cfg's KEY=0: it keeps running; Zaparoo keeps running
# without a line, so that its cards switch games, pause_zaparoo=1 pauses it). A daemon that
# leads its own process group (setsid) is held together with the programs it is running at that
# moment. Lines "PIDFILE|NAME|KEY": the process the file names, if its command line has NAME in it; PIDFILE
# "-" for a daemon that keeps none: the script NAME that bash or sh runs (script_pid) (Pinedra
# Collection's bgcheck.c names the same five)
HOLD_DAEMONS='/tmp/danik_hybrid_ports.pid|danik_hybrid_ports.sh|hold_hybrid
/tmp/zaparoo/core.pid|zaparoo|pause_zaparoo
/media/fat/misterzine/watch.pid|misterzine|hold_misterzine
-|Master_Daemon.sh|hold_frontier
/tmp/remote.pid|remote.sh|hold_remote'
# the process of bash or sh that runs the script NAME (an argument that is NAME, or ends in /NAME): its
# number. Read with bash alone (comm first, the command line of the shells only): no program started
script_pid() {
    local p c a x
    for p in /proc/[0-9]*; do
        read -r c 2> /dev/null < "$p/comm" || continue
        case $c in bash | sh) ;; *) continue ;; esac
        mapfile -d '' -t a 2> /dev/null < "$p/cmdline" || continue
        for x in "${a[@]:1}"; do
            [[ $x == "$1" || $x == */"$1" ]] && { echo "${p#/proc/}"; return 0; }
        done
    done
    return 1
}
# each such daemon that runs: "TARGET STATE KEY NAME", TARGET its pid or -pid (its process group)
hold_list() {
    local f n k p s
    while IFS='|' read -r f n k; do
        if [ "$f" = - ]; then
            p=$(script_pid "$n") || continue
        else
            # a pid file without a line end (Zaparoo's) is read too: read fails at its end, p holds the number
            { read -r p || [ -n "$p" ]; } 2> /dev/null < "$f" || continue
            [[ $p =~ ^[0-9]+$ ]] && grep -qsF -e "$n" "/proc/$p/cmdline" || continue
        fi
        read -r s 2> /dev/null < "/proc/$p/stat" || continue
        s=${s##*) }
        set -- $s                       # $1 its state (T: stopped), $3 its process group
        if [ "$3" = "$p" ]; then echo "-$p $1 $k $n"; else echo "$p $1 $k $n"; fi
    done <<< "$HOLD_DAEMONS"
}
# all.cfg's KEY: 0 keeps the daemon running during games, anything else holds it. No line: held, but
# Zaparoo (pause_zaparoo) keeps running. Its key before, hold_zaparoo, is not read: written while its pid
# file went unread, so that the switch did nothing (Pinedra Collection drops the line)
hold_wanted() {
    local k v
    while IFS='=' read -r k v; do
        [ "$k" = "$1" ] || continue
        [ "${v%$'\r'}" != 0 ]
        return
    done 2> /dev/null < "$PND/settings/all.cfg"
    [ "$1" != pause_zaparoo ]
}
others_hold() {
    local t s k n
    while read -r t s k n; do
        [ "$s" = T ] && continue
        if ! hold_wanted "$k"; then
            log "$n (pid ${t#-}) keeps running during the game (Pinedra Collection's CPU Activity setting)"
            continue
        fi
        kill -STOP -- "$t" 2> /dev/null && log "$n (pid ${t#-}) held while the game runs"
    done < <(hold_list)
}
others_go() {
    local t s k n
    while read -r t s k n; do
        [ "$s" = T ] || continue
        kill -CONT -- "$t" 2> /dev/null && log "$n (pid ${t#-}) goes on"
    done < <(hold_list)
}
# Every other program at the lowest priority while one of Pinedra's games runs (pinedra_idle.py: Linux's
# SCHED_IDLE, a core only when the game leaves one; not this daemon and what it started, not MiSTer's
# main programs and theirs). "hold" at a game's load, in the background: the game's start does not
# wait for it; once per game (the mark /tmp/pinedra_idle.on, written here before the hold starts: Main
# writes CORENAME twice a load, and a "go" right after must find it). "go" when the mark or the record
# (/tmp/pinedra_idle) is there, at the next load of Pinedra Collection or another core; it waits for a
# hold still running, and removes both; with "wait" (this daemon's end) before this goes on. All.cfg's
# bg_idle=0 (Pinedra Collection's Settings, CPU Activity, Other programs) leaves them as they are
others_idle() {
    [ -f "$PND/pinedra_idle.py" ] && command -v python3 > /dev/null 2>&1 || return 0
    case $1 in
    hold) { [ -f /tmp/pinedra_idle.on ] || ! hold_wanted bg_idle; } && return 0
          : > /tmp/pinedra_idle.on ;;
    go) [ -f /tmp/pinedra_idle.on ] || [ -f /tmp/pinedra_idle ] || return 0 ;;
    esac
    if [ "${2:-}" = wait ]; then
        log "$(python3 "$PND/pinedra_idle.py" "$1" $$ 2>&1 < /dev/null 9>&- 3<&- 4<&-)"
    else
        ( r=$(python3 "$PND/pinedra_idle.py" "$1" $$ 2>&1 < /dev/null) && [ -n "$r" ] && log "$r" ) 9>&- 3<&- 4<&- &
    fi
}
# a game's load: the daemons of HOLD_DAEMONS held, every other program at the lowest priority; any other
# load: both undone (WAIT: this daemon's end, before it goes)
background_hold() { others_hold; others_idle hold; }
background_go() { others_go; others_idle go "${1:-}"; usb_irq_home; }
# The USB controller's interrupt back where the system has it. The kernel allows it on both cores (mask 3)
# and delivers it to the first. The driver (0.5.82 on) moves it to core 1 while a game's own thread fills
# core 0 and writes the mask again when the game ends, but a game that is killed cannot: so at the next
# load of Pinedra Collection or of another core, and at this daemon's end, a mask that is not the
# system's is written again. Nothing is read or written where the kernel has no such interrupt
usb_irq_home() {
    local n f m
    n=$(sed -n 's/^ *\([0-9][0-9]*\):.*dwc2_hsotg.*/\1/p' /proc/interrupts 2> /dev/null | head -n 1)
    f=/proc/irq/$n/smp_affinity
    [ -n "$n" ] && [ -w "$f" ] && read -r m < "$f" || return 0
    m=${m##*,}
    [[ $m =~ ^[0-9a-fA-F]+$ ]] && [ $((16#$m)) != 3 ] || return 0
    echo 3 > "$f" 2> /dev/null && log "the USB interrupt back on both cores (its mask was $m)"
    return 0
}

# the table's line for a core name, or for "DIR SCRIPT" (by=game): "Name|DIR|SCRIPT"; by name also
# the programs of others (cores.d/*.txt): "Name|-|PROGRAM". A table line whose script is not there
# yet gives way to a program of others under the same name (release 20261201: the table names Super
# Geometry Dust, whose author's setup made its own cores.d entry before; Pinedra's start script for
# it comes with its folder, which update_all brings only once Pinedra Collection has put the game
# into the filter: until then his entry starts it, as before, not a black screen). Without such a
# program the table's line, as before
USERS=$PND/cores.d
lookup() {
    local key=$1 by=${2:-name} n d s f held=
    while IFS='|' read -r n d s _; do
        case "$n" in '' | '#'*) continue ;; esac
        if [ "$by" = name ] && [ "$n" = "$key" ]; then
            if [ "$s" = main ] || [ -x "$PND/$d/$s.sh" ]; then echo "$n|$d|$s"; return 0; fi
            held="$n|$d|$s"
            break
        fi
        if [ "$by" = game ] && [ "$d $s" = "$key" ]; then echo "$n|$d|$s"; return 0; fi
    done < "$TABLE"
    [ "$by" = name ] || return 1
    for f in "$USERS"/*.txt; do
        [ -f "$f" ] || continue
        while IFS='|' read -r n d; do
            n=${n%$'\r'} d=${d%$'\r'}
            case "$n" in '' | '#'*) continue ;; esac
            [ "$n" = "$key" ] && [ -n "$d" ] && { echo "$n|-|$d"; return 0; }
        done < "$f"
    done
    [ -n "$held" ] && { echo "$held"; return 0; }
    return 1
}
# a game's own core file (cores.txt's fourth field, below /media/fat without .rbf: a game on Pinedra GPU's core
# with the OpenGL ES 2 profile, pinedra/config/Pinedra ES2), empty for the shared one
own_core() {
    local n d s c
    while IFS='|' read -r n d s c; do
        [ "$n" = "$1" ] && { echo "${c%$'\r'}"; return 0; }
    done < "$TABLE"
}
# a program of others: its path ("/media/fat/..." or below /media/fat)
user_prog() { case "$1" in /*) echo "$1" ;; *) echo "$FAT/$1" ;; esac; }
# the shared core's file, without .rbf, from the card's top (a shortcut's <rbf>): at 100 MHz, Pinedra
# Collection's own (Collection 0.39.1); the games' at 125 MHz where its GPU clock says so (game_shared)
SHARED="pinedra/config/Pinedra Collection"
SHARED125="pinedra/config/cores/Pinedra Collection 125 MHz"
game_shared() {
    local m
    m=$(sed -n 's/^gpu_mhz=\([0-9]*\).*/\1/p' "$PND/settings/all.cfg" 2> /dev/null | tail -n 1)
    if [ "${m:-125}" = 125 ] && [ -f "$FAT/$SHARED125.rbf" ]; then echo "$SHARED125"; else echo "$SHARED"; fi
}

# The GPU at 125 MHz on this MiSTer (Pinedra Collection's GPU clock, 0.39.1): the first game on the 125
# MHz core is a trial. 30 seconds with frames keep it (settings/gpu125.ok holds the core file's size and
# time: a new core file is tried again). Frames that stop for 15 s (45 s before the game's first frame),
# or that had stopped for 5 s when the game's core went away, set 100 MHz for the games (all.cfg's gpu_mhz=100) and leave settings/gpu125.froze,
# which Pinedra Collection explains once; a stop sends the player back to Collection, which runs at 100
# MHz. A MiSTer switched off during a trial: the same at the daemon's next start. The frames: the core's
# count at its control block's 0x08, read once a second
# For a game that its own MiSTer main starts (cores.txt's script "main") the daemon starts no program, so
# run_game's trial never ran for it, and a MiSTer with only such games stayed at 125 MHz untested:
# handle starts the trial for them (gpu_trial_main)
G125="$FAT/$SHARED125.rbf"
GPU_TRIAL=$PND/settings/gpu125.trial GPU_OK=$PND/settings/gpu125.ok GPU_FROZE=$PND/settings/gpu125.froze
gpu_stamp() { stat -c '%s %Y' "$G125" 2> /dev/null; }
gpu_back() {
    local f=$PND/settings/all.cfg
    if grep -q '^gpu_mhz=' "$f" 2> /dev/null; then sed -i 's/^gpu_mhz=.*/gpu_mhz=100/' "$f"
    else echo gpu_mhz=100 >> "$f"; fi
    echo "$1" > "$GPU_FROZE"
    rm -f "$GPU_TRIAL"
    sync
    log "GPU clock: back to 100 MHz for the games ($1)"
}
# a game on the 125 MHz core that this MiSTer has not kept yet: its trial (in the background, while it runs)
gpu_trial_due() {
    local v
    [ -f "$G125" ] || return 1
    v=$(devmem 0x3100005C 32 2> /dev/null) || return 1
    [ $(( v >> 16 )) -eq 125 ] && [ "$(cat "$GPU_OK" 2> /dev/null)" != "$(gpu_stamp)" ]
}
gpu_trial() {
    local core=$1 last f t=0 seen=0 moved=0 still=0
    echo "$core $(date +%s)" > "$GPU_TRIAL"
    sync
    log "GPU clock: $core, the first game on the 125 MHz core here, is its trial"
    last=$(devmem 0x31000008 32 2> /dev/null) || return 0
    while sleep 1; do
        t=$((t + 1))
        if [ "$(corename)" != "$core" ]; then
            # left by the OSD or another core: with its frames stopped (or none in 20 s) a stop, else no verdict
            if { [ $seen = 1 ] && [ $still -ge 5 ]; } || { [ $seen = 0 ] && [ $t -ge 20 ]; }; then
                gpu_back "$core's frames had stopped when its core went away"
            else
                rm -f "$GPU_TRIAL"
                log "GPU clock: $core ended before the trial's end, the next game on 125 MHz tries again"
            fi
            return 0
        fi
        f=$(devmem 0x31000008 32 2> /dev/null) || return 0
        if [ "$f" != "$last" ]; then last=$f seen=1 moved=$((moved + 1)) still=0; else still=$((still + 1)); fi
        if [ $moved -ge 30 ]; then
            gpu_stamp > "$GPU_OK"
            rm -f "$GPU_TRIAL"
            sync
            log "GPU clock: 30 s of frames at 125 MHz, kept on this MiSTer"
            return 0
        fi
        # 15 s without a frame once it drew, 45 s before its first (a long first load)
        if { [ $seen = 1 ] && [ $still -ge 15 ]; } || { [ $seen = 0 ] && [ $t -ge 45 ]; }; then
            gpu_back "$core's frames stopped"
            mister_cmd "load_core $PND/config/Pinedra Collection.rbf"
            return 0
        fi
    done
}

# a game that dies of a fault writes where into the log (segv_report.so)
[ -f "$PND/lib/segv_report.so" ] && export LD_PRELOAD="$PND/lib/segv_report.so"

# The trial for a game that its own main starts (handle). Main writes CORENAME more than once a load, so
# one trial at a time; and the core's clock is read two seconds after the load, when the core has
# written it for certain (right at the load the word can still be the core's before)
gpu_trial_pid=
gpu_trial_main() {
    [ -n "$gpu_trial_pid" ] && [ -d "/proc/$gpu_trial_pid" ] && return 0
    [ -z "$(own_core "$1")" ] || return 0
    ( sleep 2; [ "$(corename)" = "$1" ] && gpu_trial_due && gpu_trial "$1" ) &
    gpu_trial_pid=$!
    disown "$gpu_trial_pid"
}

# the programs on the core: processes with Pinedra's libGL mapped
programs() {
    local m
    for m in $(grep -l "$PND/lib/libGL.so" /proc/[0-9]*/maps 2> /dev/null); do
        m=${m#/proc/}
        echo "${m%/maps}"
    done
}
ppid_of() { local s; s=$(cat "/proc/$1/stat" 2> /dev/null) && s=${s##*) } && set -- $s && echo "$2"; }

# ends the caretakers of programs whose core was loaded again: the parents up the chain that run
# Pinedra's scripts (a daemon's subshell, a script's), never this daemon. At the program's end
# they would show the error screen or load the menu, which is for the core that went away
drop_caretakers() {
    local p q
    for p in "$@"; do
        q=$(ppid_of "$p")
        while [ -n "$q" ] && [ "$q" -gt 1 ] && [ "$q" != $$ ] &&
              tr '\0' ' ' < "/proc/$q/cmdline" 2> /dev/null | grep -q "$PND/"; do
            kill -9 "$q" 2> /dev/null
            q=$(ppid_of "$q")
        done
    done
}

# stops programs that did not leave, SIGKILL after 1 s
stop_programs() {
    local i
    kill "$@" 2> /dev/null
    for i in $(seq 10); do
        set -- $(for p in "$@"; do [ -d "/proc/$p" ] && echo "$p"; done)
        [ $# -eq 0 ] && return 0
        sleep 0.1
    done
    kill -9 "$@" 2> /dev/null
}

# Until its program's first frame a core just loaded shows framebuffer 0 as 640 x 480, on HDMI and
# the analog port, and framebuffer 0 holds what the program before left there: a frame of another
# size, seen as stripes, for seconds or for good when no frame comes. Pinedra's logo instead
# (loading.bgra.gz: 640 x 480, 0xAARRGGBB words; black without it) while the program starts. Write()
# on /dev/mem ends at Linux's memory, so a mapping (python3: 0.2 s)
blank_screen() {
    python3 -c 'import mmap, os, sys, gzip
n = 640 * 480 * 4
m = mmap.mmap(os.open("/dev/mem", os.O_RDWR | os.O_SYNC), n, offset=0x30000000)
try:
    p = gzip.decompress(open(sys.argv[1], "rb").read())
except Exception:
    p = b""
m.write(p if len(p) == n else bytes(n))' "$PND/loading.bgra.gz" 2> /dev/null || log "the screen could not be cleared"
}

game_pid=
game_t=0
game_core=                      # the core name it was started for
# runs DIR/SCRIPT.sh, then what its end asks for; in the background, the watch goes on
# the game that runs, for Pinedra Collection, which starts with the last one selected (settings/last,
# "DIR SCRIPT"; written only when it changes)
last_game() {
    [ "$1" = config ] && return 0
    [ "$2" = adjust ] && return 0       # a core's adjust program (pinedra/vr2core/adjust.sh): no game to come back to
    [ "$(cat "$PND/settings/last" 2> /dev/null)" = "$1 $2" ] && return 0
    mkdir -p "$PND/settings" && echo "$1 $2" > "$PND/settings/last"
}

# MiSTer's main program as it runs now. A section of MiSTer.ini that applies to a core can name
# another one for it (main=FILE: Main restarts with that file); a player's card had such a section
# for a core named as one of ours, and an older main program ran Quake alone (a report of "INI
# error: spd_quirk: unknown option" in Quake and in no other game).
# Each process's name by bash's own read, readlink only for the one found: a readlink for every process
# (some 90 on a MiSTer, Main's the newest at a core load and so near the end) took 1.7 s of every start.
main_program() {
    local p c
    for p in /proc/[0-9]*; do
        read -r c 2> /dev/null < "$p/comm" || continue    # stderr first: a process gone meanwhile says nothing
        case "$c" in MiSTer*) readlink "$p/exe" 2> /dev/null && return 0 ;; esac
    done
    return 1
}

# A game on a core of its own that ended with a status other than 0 (a start that failed, a crash). Pinedra
# Collection's error screen draws through the GL driver, which such a core does not serve, so until now the game
# went back to where it came from without a word: players of Crazy Taxi whose files could not be made saw it
# "fall back to Pinedra Collection" and nothing else. Now what failed and the log's end are kept (failed_keep) and
# Pinedra Collection's core is loaded. At that load the screen comes first (failed_show): which game, how it
# ended, the log's last lines, Save a bug report. After it Pinedra Collection starts, or MiSTer's menu is loaded
# for a game that was started from there.
FAILED=/tmp/pinedra_failed FAILED_FROM=/tmp/pinedra_launch.log
failed_keep() {                 # failed_keep CORE STATUS menu|collection [the log's size at the game's start]
    local at=${4:-0}
    # (the log is every program's: the lines of this start alone, so that the reason is not below others' lines)
    [[ $at =~ ^[0-9]+$ ]] && [ "$at" -le "$(stat -c %s "$FAILED_FROM" 2> /dev/null || echo 0)" ] || at=0
    tail -c +$(( at + 1 )) "$FAILED_FROM" 2> /dev/null | tail -n 40 > "$FAILED.log"
    printf '%s|%s|%s|%s\n' "$(date +%s)" "$3" "$2" "$1" > "$FAILED"
}
failed_show() {                 # failed_show CORE: 0 Pinedra Collection starts now, 1 nothing does (another core)
    local t to status name
    [ -f "$FAILED" ] || return 0
    IFS='|' read -r t to status name < "$FAILED"
    rm -f "$FAILED"
    # (a note that was never shown, a core that did not load, is not for a later start of Pinedra Collection)
    [[ $t =~ ^[0-9]+$ ]] && [[ $status =~ ^[0-9]+$ ]] && [ -n "$name" ] && [ $(( $(date +%s) - t )) -lt 30 ] || return 0
    log "$name: the error screen (it ended with $status on its own core)"
    "$PND/config/run.sh" --error "$name" "$status" "$FAILED.log" >> "$FAILED_FROM" 2>&1 < /dev/null
    [ $? -eq 75 ] && return 1
    [ "$(corename)" = "$1" ] || return 1
    [ "$to" = menu ] || return 0
    log "back to the menu"
    mister_cmd "load_core $MENU"
    return 1
}

run_game() {
    local core=$1 dir=$2 script=$3 prog p back=$MENU where="the menu"
    if [ "$dir" = - ]; then prog=$(user_prog "$script"); else prog=$PND/$dir/$script.sh; fi
    game_t=$(date +%s)
    game_core=$core
    # where a game that ends by itself goes (Super Geometry Dust's own Quit, say): back to Pinedra
    # Collection when its Launch loaded this core (its note, below, in the last 20 s), else MiSTer's
    # menu as before (a shortcut in MiSTer's menu, a core loaded otherwise)
    p=$(cat /tmp/pinedra_from_collection 2> /dev/null)
    if [ "$dir" != config ] && [[ $p =~ ^[0-9]+$ ]] && [ $(( game_t - p )) -lt 20 ] &&
        [ -f "$PND/config/Pinedra Collection.rbf" ]; then
        back="$PND/config/Pinedra Collection.rbf" where="Pinedra Collection"
        rm -f /tmp/pinedra_from_collection
    fi
    (
        exec 9>&-
        # (before Pinedra Collection: the screen for a game that failed on a core of its own, failed_show)
        if [ "$dir" = config ] && [ "$script" = run ]; then failed_show "$core" || exit 0; fi
        log "starting ${prog#$PND/} on $core"
        m=$(main_program)
        case "$m" in
        /media/fat/MiSTer | '') ;;
        *) log "$core runs under the main program $m, not /media/fat/MiSTer: a main= line in MiSTer.ini for this core's name"
           echo "pinedra: $core runs under the main program $m, not /media/fat/MiSTer (main= in MiSTer.ini)" >> /tmp/pinedra_launch.log ;;
        esac
        rm -f /tmp/pinedra_next
        [ "$dir" = - ] || last_game "$dir" "$script"
        note=/tmp/pinedra_gone.$BASHPID                 # the driver's note that the core went away
        rm -f "$note"
        # (not for a game on a core of its own: the shared core's clock, and its frame count, are not that core's)
        [ "$dir" != config ] && [ -z "$(own_core "$core")" ] && gpu_trial_due && gpu_trial "$core" &
        pins_wait "$dir"
        log_at=$(stat -c %s /tmp/pinedra_launch.log 2> /dev/null || echo 0)      # (failed_keep: this start's lines)
        PND_GONE_NOTE=$note "$prog" >> /tmp/pinedra_launch.log 2>&1 < /dev/null
        status=$?
        gone=; [ -f "$note" ] && gone=1; rm -f "$note"
        log "${prog#$PND/} ended with $status${gone:+ (its core went away, as the driver notes)}"
        [ $status -eq 75 ] && exit 0                    # its core went away: the driver's status
        [ -n "$gone" ] && exit 0                        # or its note (an engine that ends with its own)
        [ "$(corename)" = "$core" ] || exit 0           # another core was loaded meanwhile
        if [ $status -ne 0 ]; then
            # (Collection's error screen on the shared core's driver: not on a game's core of its own)
            if [ "$dir" != config ] && [ -x "$PND/config/run.sh" ] && [ -z "$(own_core "$core")" ]; then
                log "$core: the error screen"
                "$PND/config/run.sh" --error "$core" "$status" /tmp/pinedra_launch.log \
                    >> /tmp/pinedra_launch.log 2>&1 < /dev/null
                [ $? -eq 75 ] && exit 0
                [ "$(corename)" = "$core" ] || exit 0
            elif [ "$dir" != config ] && [ -x "$PND/config/run.sh" ] && [ -f "$PND/config/Pinedra Collection.rbf" ]; then
                # a game on a core of its own: the screen on Pinedra Collection's core (failed_show, at its load)
                if [ "$back" = "$MENU" ]; then p=menu; else p=collection; fi
                failed_keep "$core" "$status" "$p" "$log_at"
                back="$PND/config/Pinedra Collection.rbf" where="Pinedra Collection, for the error screen"
            fi
            log "back to $where"
            mister_cmd "load_core $back"
            exit 0
        fi
        if [ -f /tmp/pinedra_next ]; then
            read -r d s < /tmp/pinedra_next
            # a shortcut to load as it is (gibletto's ports: "mgl PATH", the version Collection's row chose)
            if [ "$d" = mgl ] && [ -f "$s" ]; then
                rm -f /tmp/pinedra_next
                date +%s > /tmp/pinedra_from_collection     # handle(), run_game(): this load is Collection's Launch
                log "loading ${s##*/}"
                mister_cmd "load_core $s"
                exit 0
            fi
            line=$(lookup "$d $s" game)
            name=${line%%|*}
            CORES=$(cores_dir)
            rbf=$CORES/${name#p_}.mgl           # (a game's core p_NAME, its shortcut NAME.mgl)
            own=$(own_core "$name")
            if [ ! -f "$rbf" ] && [ -n "$line" ] && [ -f "$FAT/${own:-$SHARED}.rbf" ]; then
                rbf=/tmp/pinedra_load.mgl       # no shortcut (its data on a drive not mounted yet)
                printf '<mistergamedescription>\n  <rbf>%s</rbf>\n  <setname>%s</setname>\n</mistergamedescription>\n' \
                    "${own:-$(game_shared)}" "$name" > "$rbf"
            fi
            [ -f "$rbf" ] || rbf=$PND/$d/$name.rbf
            [ -f "$rbf" ] || rbf=$CORES/$name.rbf
            if [ -n "$line" ] && [ -f "$rbf" ]; then
                rm -f /tmp/pinedra_next
                date +%s > /tmp/pinedra_from_collection     # run_game(): this load is Collection's Launch
                log "loading $name"
                mister_cmd "load_core $rbf"
                exit 0
            fi
            rm -f /tmp/pinedra_next
            if [ -x "$PND/$d/$s.sh" ]; then
                log "no core for $d $s: on $core"
                last_game "$d" "$s"
                rm -f "$note"
                PND_GONE_NOTE=$note "$PND/$d/$s.sh" >> /tmp/pinedra_launch.log 2>&1 < /dev/null
                status=$?
                gone=; [ -f "$note" ] && gone=1; rm -f "$note"
                log "$d/$s.sh ended with $status${gone:+ (its core went away, as the driver notes)}"
                [ $status -eq 75 ] && exit 0
                [ -n "$gone" ] && exit 0
                [ "$(corename)" = "$core" ] || exit 0
                # a start that failed gets the error screen here too, then the menu (before, it
                # left the screen black: a game without its library)
                if [ $status -ne 0 ] && [ -x "$PND/config/run.sh" ]; then
                    log "$d: the error screen"
                    "$PND/config/run.sh" --error "$d" "$status" /tmp/pinedra_launch.log \
                        >> /tmp/pinedra_launch.log 2>&1 < /dev/null
                    [ $? -eq 75 ] && exit 0
                    [ "$(corename)" = "$core" ] || exit 0
                fi
                # (started from Pinedra Collection on its own core: back to it)
                back="$PND/config/Pinedra Collection.rbf" where="Pinedra Collection"
            fi
        fi
        log "back to $where"
        mister_cmd "load_core $back"
    ) &
    game_pid=$!
    disown "$game_pid"          # stopped at a later load (drop_caretakers): no job notice in the log
}

# The tag of the core before, taken off when MiSTer's menu comes (the control block's 0x10 set to 0). The memory
# keeps what a core wrote: a core that does not come up at its load leaves the tag of the load before to read,
# and a program takes it for the core's answer (a player's SPEC VR2 load that did not start, after one that
# did and a visit to the menu: the game ended with "the core did not take epoch", not with "no core"). The
# menu's core has nothing there, and none of Pinedra's cores runs while it is loaded.
# Only within TAG_FRESH ms of Main's write of the name. Main writes "MENU" before it can take the next load,
# and that load's core has its own tag there a second after the write at the earliest (measured: Main takes
# the next command 0.35 s after the write, a load puts the tag there 0.6 to 0.8 s after its command, 0.07 to
# 0.11 s before Main writes the new name). A daemon that comes to the event later than that, busy with the
# load before, leaves the word alone: a tag left to read is what it was before, a tag taken off a core that
# has just come is a start that fails.
TAG_FRESH=300
tag_off() {
    local at now age
    [ "$(corename)" = MENU ] || return 0
    [ $(( $(devmem 0x31000010 32 2> /dev/null || echo 0) )) != 0 ] || return 0
    at=$(stat -c %.3Y /tmp/CORENAME 2> /dev/null) || return 0
    now=$EPOCHREALTIME
    at=${at/[.,]/} now=${now/[.,]/}
    [[ $at =~ ^[0-9]+$ ]] && [[ $now =~ ^[0-9]+$ ]] || return 0
    age=$(( now / 1000 - at ))
    if [ "$age" -lt 0 ] || [ "$age" -ge "$TAG_FRESH" ]; then
        log "the menu: its name was written $age ms ago, the tag of the core before stays"
        return 0
    fi
    devmem 0x31000010 32 0 2> /dev/null && log "the menu: the tag of the core before taken off"
}

# Hello to the core (its control block, 0x30 [63:33]): a new value at every load of one of Pinedra's
# cores, the driver's bit 32 kept. A core that hears none within 5 s of its start asks main for its
# info box, which since core 0.7.2 has no text. Only for Pinedra's cores:
# another core's memory may be there.
hello() {
    local v
    v=$(devmem 0x31000034 32 2> /dev/null) || return 0
    devmem 0x31000034 32 $(( (${EPOCHREALTIME/./} << 1 & 0xFFFFFFFE) | (v & 1) )) 2> /dev/null
}

# The analog picture's position (the core's control block, 0x48): Pinedra Collection's for every game,
# settings/all.cfg crt_hpos (pixels right, even, -32 to 30) and crt_vpos (lines down, -16 to 15),
# none without. At every load of one of Pinedra's cores, the low word first: the core takes it
# with the tag "APOS" in the high word (cores before 0.9.0 do not read it). In the same word, bits
# 17:16: the interlaced modes' lines mixed against their flicker, crt_mix (0 not, 1 lightly, 2 half
# and half; cores from 0.12.0 on, older ones do not read the bits).
# Bits 24:20, for the Pinedra SPEC VR2 core alone (its tag at 0x10, "PVR2"): the analog picture's width, which
# that core narrows by its video clock, 100 percent less the value (0 to 20). settings/all.cfg's vr2_width
# (80 to 100, none: the full width), which the player sets on that core itself (pinedra/vr2core/adjust.sh,
# started from Pinedra Collection's Settings). With the word's tag that core takes its width from the word
# and no longer from its OSD, so without this the picture has the full width whatever is set anywhere.
# Another core is not given the bits: the width is that core's own, and so is what another core may read there.
position() {
    local x=0 y=0 m=0 w=0 k v
    if [ -f "$PND/settings/all.cfg" ]; then
        while IFS='=' read -r k v; do
            case "$k" in
                crt_hpos) [[ $v =~ ^-?[0-9]+$ ]] && x=$v ;;
                crt_vpos) [[ $v =~ ^-?[0-9]+$ ]] && y=$v ;;
                crt_mix) [[ $v =~ ^[012]$ ]] && m=$v ;;
                vr2_width) [[ $v =~ ^(8[0-9]|9[0-9]|100)$ ]] && w=$(( 100 - v )) ;;
            esac
        done < "$PND/settings/all.cfg"
    fi
    x=$(( x < -32 ? -32 : x > 30 ? 30 : x )) y=$(( y < -16 ? -16 : y > 15 ? 15 : y ))
    [ "$w" = 0 ] || [ $(( $(devmem 0x31000010 32 2> /dev/null || echo 0) )) = $(( 0x32525650 )) ] || w=0
    devmem 0x31000048 32 $(( w << 20 | m << 16 | (y & 31) << 8 | (x >> 1 & 31) )) 2> /dev/null || return 0
    devmem 0x3100004C 32 0x534F5041 2> /dev/null
}

# The analog video settings (Pinedra Collection 0.14.0, core 1.2.0, the control block's 0x60 and
# 0x68): for Pinedra Collection and its games the core's OSD lines for them are hidden (mask bit 0,
# "HIDE") and their values held as Pinedra Collection keeps them, settings/all.cfg analog,
# crt_lines, crt_50hz, vsync_analog (the option word's bits 2:1, 4:3, 5, 6; "HOLD", bits 6:1 held).
# Not for programs of others (cores.d): their lines stay and their saved values are their own
# (another's ports keep their settings apart from Pinedra Collection's); the core clears both words
# at its reset, so nothing of a game's is left for them. Cores before 1.2.0 do not read the words.
# Mask bit 1 (core 1.3.0's string): Pinedra Collection itself, whose OSD does not offer "Quit to
# Pinedra Collection" (quit_arm). $1: the core's name
#
# Core 1.5.0 (the OSD's Video page): the page's lines are hidden for Pinedra Collection and its
# games as the analog lines were (Collection's titles have these settings in Collection's settings
# only): held here as well is bit 7 (all.cfg's hdmi_fill, Full screen); position and flicker filter
# stay the position word's (position, below), which the core takes over the page's bits
osd() {
    local an=0 ln=0 hz=0 va=0 fl=0 k v hide=1
    [ "$1" = "Pinedra Collection" ] && hide=3
    if [ -f "$PND/settings/all.cfg" ]; then
        while IFS='=' read -r k v; do
            v=${v%$'\r'}
            case "$k" in
                analog) [[ $v =~ ^[012]$ ]] && an=$v ;;
                crt_lines) [[ $v =~ ^[012]$ ]] && ln=$v ;;
                crt_50hz) [[ $v =~ ^[01]$ ]] && hz=$v ;;
                vsync_analog) [[ $v =~ ^[01]$ ]] && va=$v ;;
                hdmi_fill) [[ $v =~ ^[01]$ ]] && fl=$v ;;
            esac
        done < "$PND/settings/all.cfg"
    fi
    [ "$1" = "Pinedra Collection" ] || game_scan "$1"
    devmem 0x31000068 32 $(( 0xFE << 16 | fl << 7 | va << 6 | hz << 5 | ln << 3 | an << 1 )) 2> /dev/null || return 0
    devmem 0x3100006C 32 0x444C4F48 2> /dev/null
    devmem 0x31000060 32 $hide 2> /dev/null
    devmem 0x31000064 32 0x45444948 2> /dev/null
}

# A game's own analog signal (Pinedra Collection 0.28.0, for a player behind a scaler who switched
# Settings, Display before each game, some in 240p and others in 480p): its Analog video row,
# analog_scan=15 or 31 in its settings file, over all.cfg's analog in osd()'s an (the option word's
# bits 2:1, 1 31 kHz, 2 15 kHz); all.cfg's 15 kHz lines stay. A game at 640 x 240 (crt_240p=1, or
# gibletto's PND_240P=1 in his games/DIR/env.txt, which his main reads) is made progressive at
# 15 kHz (ln 2) over an Interlaced there; its 15 or 31 kHz stay as set, since a VGA monitor shows 240p
# at 31 kHz with every line twice (forcing 15 kHz would blank it). The settings file is
# settings/ID.cfg, ID cores.txt's script, or its folder for "run" and "main" (as Pinedra Collection
# names them). $1: the core's name
game_scan() {
    local line d s id k v sc= p240=
    line=$(lookup "$1") || return 0
    [[ $line == *"|-|"* ]] && return 0
    IFS='|' read -r _ d s <<< "$line"
    case "$s" in run | main) id=$d ;; *) id=$s ;; esac
    if [ -f "$PND/settings/$id.cfg" ]; then
        while IFS='=' read -r k v; do
            case "$k=${v%$'\r'}" in
                crt_240p=1) p240=1 ;;
                analog_scan=15 | analog_scan=31) sc=${v%$'\r'} ;;
            esac
        done < "$PND/settings/$id.cfg"
    fi
    if [ "$s" = main ] && [ -f "/media/fat/games/$d/env.txt" ]; then
        while IFS='=' read -r k v; do
            [ "$k=${v%$'\r'}" = PND_240P=1 ] && p240=1
        done < "/media/fat/games/$d/env.txt"
    fi
    [ -n "$p240" ] && ln=2
    case "$sc" in
        15) an=2 ;;
        31) an=1 ;;
    esac
    [ -z "$sc$p240" ] || log "$1: its own analog video from Pinedra Collection:${sc:+ $sc kHz}${p240:+ 240p progressive}"
}

# A core's interface level (Pinedra GPU's doc/CORE.md, section 6, "Levels"). A core of Pinedra's says two
# things about itself at 0x10: its tag (the variant: "PNDR" the GL core, "PES2" the OpenGL ES 2
# profile's, pinedra/config/Pinedra ES2) and its level, which each variant counts from 1 and which is its
# driver's alone. What the daemon uses is shared by every variant: the control block's words, the OSD's
# lines, the framework. How far those go is the interface level, counted as the GL core counts its
# levels, and it is the only number the daemon asks a core for: never the word at 0x14 by itself.
# In this order: the core's own word at 0xC0 (bits 15:0, beside a copy of the core's level and tag
# that must be those at 0x10: an older core does not write the word, and the memory keeps what another
# core left there; no core writes it yet), else by the tag (the GL core: its level; the ES2 profile's
# core: 21, the GL core's level of the parts it shares), else 0, a core that is asked for nothing that
# came with a level. A new variant writes the word, so this table gets no new rows. Prints the level
core_interface() {
    local t l i h
    t=$(devmem 0x31000010 32 2> /dev/null) && l=$(devmem 0x31000014 32 2> /dev/null) || { echo 0; return 0; }
    if i=$(devmem 0x310000C0 32 2> /dev/null) && h=$(devmem 0x310000C4 32 2> /dev/null) &&
        [ $(( h )) = $(( t )) ] && [ $(( i >> 16 )) = $(( l )) ]; then
        echo $(( i & 0xFFFF ))
    elif [ $(( t )) = $(( 0x52444E50 )) ]; then
        echo $(( l ))
    elif [ $(( t )) = $(( 0x32534550 )) ]; then
        echo 21
    else
        echo 0
    fi
}

# Quit to Pinedra Collection (a player's idea): the line in the OSD of Pinedra's games (core 1.3.0)
# pulses status bit 63 for microseconds, which the core keeps as a flip of bit 63 of its trigger
# word (the control block's 0x2018: bit 31 of the word at 0x201C).
# While a game of Pinedra's is loaded the daemon reads it once a second (quit_check, from the main
# loop); a flip loads Pinedra Collection's core, and the game ends as its core goes away (a game
# that hangs is stopped by handle after 5 s). quit_bit: the bit at the game's load; empty when no
# game of Pinedra's is loaded, for Pinedra Collection itself and for a core whose interface level
# (core_interface) is below 17. So the games of the OpenGL ES 2 profile's core, which counts its own
# levels from 1 and has the GL core's shared parts of level 21, have Quit to Pinedra Collection too
quit_bit=
quit_arm() {
    local w
    quit_bit=
    [ "$1" = "Pinedra Collection" ] && return 0
    [ "$(core_interface)" -ge 17 ] || return 0
    w=$(devmem 0x3100201C 32 2> /dev/null) || return 0
    quit_bit=$(( w >> 31 & 1 ))
}
quit_check() {
    local w
    [ -n "$quit_bit" ] || return 0
    w=$(devmem 0x3100201C 32 2> /dev/null) || return 0
    [ $(( w >> 31 & 1 )) = "$quit_bit" ] && return 0
    quit_bit=
    log "$(corename): Quit to Pinedra Collection, from the OSD"
    mister_cmd "load_core $PND/config/Pinedra Collection.rbf"
}

# a core load (or, with "start", the core loaded when the daemon starts)
handle() {
    local name line p i
    quit_bit=
    name=$(corename)
    line=$(lookup "$name") || { background_go; return 0; }
    if [[ $line == *"|-|"* ]]; then
        # a program of others: on Pinedra's core only, which this daemon writes to
        case "$(cat /tmp/RBFNAME 2> /dev/null)" in
        "Pinedra Collection" | "Pinedra Config" | Pinedra) ;;
        *) log "$name: in cores.d, but the core loaded is $(cat /tmp/RBFNAME 2> /dev/null), not Pinedra's"; background_go; return 0 ;;
        esac
    fi
    # a game (Pinedra's, gibletto's, the SDK's): the daemons of HOLD_DAEMONS held and the other programs at
    # the lowest priority while it runs; Pinedra Collection: both undone (also at this daemon's start: a
    # game that runs already gets them again)
    if [[ $line == *"|config|"* ]]; then background_go; else background_hold; fi
    # a game whose program its own MiSTer main starts (gibletto's ports, Pinedra Collection 0.21.0: his
    # setup's MiSTer.ini section, [MVC2 Pinedra] main=MiSTer_MVC2; cores.txt's script "main"): no
    # program from here (and the game played last, which Pinedra Collection opens with: settings/last).
    # Started by Pinedra Collection's Launch (the hand-off above, in the last 20 s: Main writes CORENAME
    # twice a load), the OSD's lines as for Pinedra's games and its Quit to Pinedra Collection; started
    # otherwise (his own menu entries under _Other, as his players did before release 20261128, or a
    # shortcut), the core's OSD lines as they were, with the values MiSTer keeps for the core's name
    # (players who installed it from gibletto's GitHub before and start it with his start script use
    # it as before, its analog video set in the OSD)
    if [[ $line == *"|main" ]]; then
        IFS='|' read -r _ d s <<< "$line"
        last_game "$d" "$s"
        gpu_trial_main "$name"
        p=$(cat /tmp/pinedra_from_collection 2> /dev/null)
        if [[ $p =~ ^[0-9]+$ ]] && [ $(( $(date +%s) - p )) -lt 20 ]; then
            # Pinedra Collection's position and flicker filter too (Collection 0.27.1 no longer writes his
            # settings files, which his own entries' OSD keeps)
            position
            osd "$name"
            quit_arm "$name"
            log "$name: its own main program starts it (from Pinedra Collection: its analog video settings)"
        else
            log "$name: its own main program starts it (not from Pinedra Collection: the OSD's own settings)"
        fi
        return 0
    fi
    hello
    position
    [[ $line == *"|-|"* ]] || { osd "$name"; quit_arm "$name"; }
    # Main writes CORENAME more than once a load (about 4 s apart): the game this daemon started
    # for it in the last 8 s is that load's. Only for the same name: another core within the 8 s
    # (the OSD's Quit to Pinedra Collection 5 s after a game's start) is a load of its
    # own, whose program starts once the game before it has left (below), not a black screen
    if [ -n "$game_pid" ] && [ -d "/proc/$game_pid" ] && [ $(($(date +%s) - game_t)) -lt 8 ] &&
        [ "$game_core" = "$name" ]; then
        log "$name: a game runs already"
        return 0
    fi
    # one program at a time. At the daemon's start one that runs is the loaded core's (an update
    # restarted the daemon): it stays, nothing starts. At a load the one before may be just ending
    # (Config's Play loads the next core as its last step; a game whose core went away leaves
    # within 4 s): up to 5 s for it, then it is stopped
    set -- $(programs)
    if [ $# -gt 0 ] && [ "$mode" = start ]; then
        log "$name: a program runs already ($*)"
        return 0
    fi
    blank_screen
    local was=$*
    drop_caretakers "$@"
    for i in $(seq 50); do
        set -- $(for p in "$@"; do [ -d "/proc/$p" ] && echo "$p"; done)
        [ $# -eq 0 ] && break
        sleep 0.1
    done
    if [ $# -gt 0 ]; then
        log "$name: stopping $* (its core was loaded again)"
        stop_programs "$@"
    elif [ -n "$was" ]; then
        log "$name: $was left (its core went away)"
    fi
    IFS='|' read -r _ d s <<< "$line"
    if [ "$d" = - ]; then
        [ -x "$(user_prog "$s")" ] || { log "$name: no program $(user_prog "$s") (cores.d), or not executable"; return 0; }
    else
        [ -x "$PND/$d/$s.sh" ] || { log "$name: no $d/$s.sh"; return 0; }
    fi
    run_game "$name" "$d" "$s"
}

# the version that runs: a newer one (update_all) takes over at a core load (newer())
self_stamp() { stat -c '%Y %s' "$PND/pinedrad.sh" 2> /dev/null; }
started_as=$(self_stamp)
newer() { [ -n "$started_as" ] && [ "$(self_stamp)" != "$started_as" ] && [ -z "$(programs)" ]; }

# executable: the scripts and the engines (the install's GAMES, release/install.sh); a development
# setup's own engines in overlay/executables beside, names separated by blanks or lines. Only where
# the card's file system keeps the bit: on exFAT and FAT (their numbers in stat's %t) the mount gives
# it to every file, and the walk through the folder found nothing there at every start
up() { local u; read -r u _ < /proc/uptime; echo "$u"; }
since() { awk -v a="$1" -v b="$(up)" 'BEGIN { printf "%.1f", b - a }'; }
keeps_bit() { case "$(stat -f -c %t "$PND" 2> /dev/null)" in 2011bab0 | 4d44) return 1 ;; esac; return 0; }
if keeps_bit; then
    _pnd_x="quakespasm quake2 ioquake3 OpenLara eduke32 prboom-plus pinedra-config innoextract lha 7zr cdrip mdk darkforces-mister pilotwings64 crzytaxi crazytaxi-dc gw2 zg2 chaosfield-vr2 chaosfield-naomi-vr2 chaosfield-test-vr2"
    [ -f "$PND/overlay/executables" ] && _pnd_x="$_pnd_x $(cat "$PND/overlay/executables")"
    _pnd_f=
    for _pnd_n in $_pnd_x; do _pnd_f="$_pnd_f -o -name $_pnd_n"; done
    find "$PND" -maxdepth 4 -type f \( -name '*.sh' $_pnd_f \) ! -perm -u+x -exec chmod +x {} + 2> /dev/null
    unset _pnd_x _pnd_f _pnd_n
fi
# a trial of the GPU at 125 MHz that never ended: the MiSTer was switched off during it (a freeze, most
# likely), before Collection's --sync-menu writes the games' shortcuts by the clock
if [ -f "$GPU_TRIAL" ] && [ -z "$(programs)" ]; then
    gpu_back "the MiSTer was switched off during $(cut -d ' ' -f 1 "$GPU_TRIAL" 2> /dev/null)'s trial"
fi
# the menu's shortcuts by the games' data (a database update brings a game, a demo, along). Not before
# the watch, as it was: on a MiSTer just switched on the walk above and this took 15 s together, and
# a core loaded meanwhile (Pinedra Collection chosen as soon as the menu was there) showed black that long.
# The loaded core's program starts first (handle, below). The shortcuts follow in the background while
# no program is on the core: at once, or at the first core load that leaves the core without one
# (Pinedra Collection brings them up to date itself at its start). A core load waits for them to end
# A game whose program is its own repository's release (its folder's source.txt, a line a package: "URL SHA256
# SIZE unpack"): pinedra_engine.py downloads and unpacks the packages into the game's folder, at the install and,
# for a new pin that an update of Pinedra's brought, while Pinedra Collection runs (in the background).
# The engine holds /tmp/pinedra_pinned.DIR.lock while it does. A start of that folder's game waits for it: a
# player who loads the game's core while the engine is still at work would start it on programs half unpacked
# (the engine goes on when Pinedra Collection's core is taken away). Up to 180 s, then it starts with what is there.
pins_wait() {                   # pins_wait DIR, before DIR's game starts
    local l=/tmp/pinedra_pinned.$1.lock
    [ -e "$l" ] && command -v flock > /dev/null 2>&1 || return 0
    flock -n "$l" true 2> /dev/null && return 0
    log "$1: its programs are being unpacked, the start waits"
    flock -w 180 "$l" true 2> /dev/null || log "$1: still being unpacked after 180 s, started with what is there"
}

menu_sync() {
    local t
    t=$(up)
    menu_old "$(menu_dir)"
    [ -x "$PND/config/run.sh" ] && "$PND/config/run.sh" --sync-menu 2>&1 < /dev/null 9>&- | sed "s/^/$(date +%T) /"
    log "the menu's shortcuts brought up to date in $(since "$t") s"
}
sync_due=1
sync_pid=
sync_go() {
    [ -n "$sync_due" ] || return 0
    [ -n "$game_pid" ] && [ -d "/proc/$game_pid" ] && return 0
    [ -z "$(programs)" ] || return 0
    sync_due=
    ( menu_sync ) 9>&- 3<&- 4<&- &
    sync_pid=$!
}
sync_wait() {
    [ -n "$sync_pid" ] || return 0
    if [ -d "/proc/$sync_pid" ]; then
        log "a core was loaded: waiting for the menu's shortcuts"
        wait "$sync_pid" 2> /dev/null
    fi
    sync_pid=
}

# MiSTer's screenshots (Win + Print Screen, or "screenshot" to /dev/MiSTer_cmd). Main takes the
# picture out of the buffer MiSTer's own scaler keeps in memory; Pinedra's framework keeps none, and
# what main saves under a Pinedra core's name is whatever an earlier core left there. So a
# screenshot that appears in the folder of the core that is loaded, when that core is one of
# Pinedra's, is replaced by the core's own picture (pinedra_shot.py: taken the moment the
# file appears, put in its place once main has written it). Main's shortcut and folder stay as
# they are; no core changes. Without python3 or the script nothing is watched.
SHOTS=/media/fat/screenshots
ours() { [ "$1" = Pinedra ] || [ "$1" = "Pinedra Collection" ] || [ "$1" = "Pinedra Config" ] || lookup "$1" > /dev/null; }
# Main saves into the folder of the core file it loaded (/tmp/RBFNAME), not of the name a shortcut
# gives it: since the games share Pinedra Collection's core (each shortcut naming it p_Quake,
# p_Doom II, ...), every game's screenshot went to "Pinedra Collection", where the folder test
# missed it and main's noise stayed. Both folders count; a game's picture then
# goes to a folder of the game's name ("Doom II", "Quake II"), as before the games shared a core.
shot_one() {
    local f=$1 name dir game
    case "$f" in *.png) ;; *) return 0 ;; esac
    name=$(corename)
    dir=$(basename "$(dirname "$f")")
    { [ "$dir" = "$name" ] || [ "$dir" = "$(cat /tmp/RBFNAME 2> /dev/null)" ]; } && ours "$name" || return 0
    python3 "$PND/pinedra_shot.py" "$f" < /dev/null 9>&- 3<&- 4<&-
    case $? in
    0)  game=${name#p_}
        if [ "$dir" != "$game" ] && mkdir -p "$SHOTS/$game" && mv "$f" "$SHOTS/$game/"; then
            log "screenshot ${f##*/}: the core's picture, in $game"
        else
            log "screenshot ${f##*/}: the core's picture"
        fi ;;
    3) ;;                               # announced twice (a new folder and its file): the other run has it
    *) log "screenshot ${f##*/}: main's stays (no picture of the core's to take)" ;;
    esac
}
shot_pid=
if command -v python3 > /dev/null 2>&1 && [ -f "$PND/pinedra_shot.py" ]; then
    mkdir -p "$SHOTS"
    exec 4< <(exec inotifywait -m -r -q -e create --format '%e|%w%f' "$SHOTS" 2> /dev/null 9>&-)
    shot_pid=$!
    # a folder made for a core's first screenshot is watched a moment after its first file is in
    # it: what a new folder holds is taken with it
    ( while IFS='|' read -r ev f <&4; do
          case "$ev" in
          *ISDIR*) sleep 0.3; for g in "$f"/*.png; do [ -f "$g" ] && shot_one "$g" & done ;;
          *) shot_one "$f" & ;;
          esac
      done ) 9>&- &
fi

log "pinedrad $$ watching /tmp/CORENAME (cores in $PND/DIR, shortcuts in $(cores_dir))${shot_pid:+ and $SHOTS}, $(up) s after the boot, $(since "$t_start") s after its own start"
# the core loaded when the daemon starts (Main started it with Pinedra Collection, say)
mode=start
tag_off
handle
mode=load
# the events through a descriptor of this shell (not a pipeline's subshell: game_pid stays the
# daemon's); inotifywait ends with the daemon (--stop), not at its next event
exec 3< <(exec inotifywait -m -q -e close_write -e moved_to --format '%f' /tmp 2> /dev/null 9>&-)
watch_pid=$!
trap 'background_go wait; kill $watch_pid $shot_pid 2> /dev/null; exit 0' TERM INT
sync_go
# a second without an event: the OSD's Quit to Pinedra Collection looked at (quit_check); the end of
# inotifywait's output ends the loop, as before
while :; do
    read -r -t 1 f <&3
    r=$?
    if [ $r -gt 128 ]; then
        quit_check
        continue
    fi
    [ $r -eq 0 ] || break
    [ "$f" = CORENAME ] || continue
    tag_off                     # (before the wait for the shortcuts: it counts the milliseconds since the write)
    sync_wait
    if newer; then
        log "pinedrad.sh was updated: the new one takes over"
        kill $watch_pid $shot_pid 2> /dev/null
        exec "$PND/pinedrad.sh" --detached
    fi
    handle
    sync_go
done
# (the daemons held for a game go on, the other programs back to their priority: nothing here would
# do it later)
background_go wait
