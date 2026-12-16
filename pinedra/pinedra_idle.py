#!/usr/bin/env python3
"""pinedra_idle.py - Every other program at the lowest priority while one of Pinedra's games runs, and
back afterwards (ports/launcher/pinedrad.sh starts it).

    pinedra_idle.py hold DAEMON_PID     every other program's threads into SCHED_IDLE
    pinedra_idle.py go                  those back to the class they had

A thread in Linux's SCHED_IDLE class gets a processor core only when no other thread wants it, and
does not take one from a running game. A daemon that wakes up on a timer keeps working, but only in
the time the game leaves. Measured with a shell daemon that took 15 to 19 % of a core, in a game
that kept both cores busy: 138 frames over 33 ms in 30 seconds with the daemon as it was, 3 with it
in SCHED_IDLE, 8 with it stopped.

Left as they are: the daemon and everything it started (the game, Pinedra Collection), MiSTer's main
program and everything it started (found by the command pipe it reads, or as a MiSTer* program at the
card's top: the main programs of ports that bring their own, and their games), init, the kernel's threads,
programs whose main thread is in a real-time class, the server of a FUSE file system (a game's files on an
NTFS drive are read through it), and the system programs of KEEP_NAMES (controllers plugged in or
connecting, the network).

Thread by thread: a program's threads need not share a class. Zaparoo's service has had an idle main
thread and a dozen busy workers in SCHED_OTHER, which a look at the main thread alone left as they were,
and a program may keep one thread real-time. hold puts each thread in SCHED_OTHER or SCHED_BATCH into
SCHED_IDLE and leaves every other one as it is (one already idle, a real-time one).

hold writes what it changed into /tmp/pinedra_idle: a first line "since TICKS" (when the first hold
ran, in clock ticks after the boot), then a line "t PID START TID TSTART CLASS" for each thread it put
into SCHED_IDLE (START and TSTART the process's and the thread's own start in ticks, which tell a number
used again apart). A second hold for the same game adds what started since. go puts every thread the file
lists back into its class while it is still idle (one something else moved since is left as it is). Into
SCHED_OTHER: a thread in SCHED_IDLE that started after the first hold in a program whose threads hold
changed, and the idle threads of every program in SCHED_IDLE that started after the first hold (each
inherited the class from a thread put there). Then go removes the file (and the daemon's mark, /tmp/pinedra_idle.on). A file of
the form before, a line "PID START CLASS" a program, is read as well: those programs' threads back to
their class. Both hold one lock (/tmp/pinedra_idle.lock): a go waits for a hold that has not finished.
Prints one line for the daemon's log.
"""
import fcntl
import os
import sys

STATE = "/tmp/pinedra_idle"
MARK = "/tmp/pinedra_idle.on"           # the daemon's, before it starts a hold: go removes it
LOCK = "/tmp/pinedra_idle.lock"
PF_KTHREAD = 0x00200000
# system programs that keep their pace though they take little: a controller plugged in or connecting over
# Bluetooth (udev, bluetoothd), the network a game plays online over (Wi-Fi's keys, the address's lease)
KEEP_NAMES = {"udevd", "systemd-udevd", "bluetoothd", "wpa_supplicant", "dhcpcd"}
SCHED_OTHER, SCHED_BATCH, SCHED_IDLE = 0, 3, 5


def procs():
    """{pid: (name, parent, flags, start, class)} of every process, from /proc/PID/stat."""
    out = {}
    for d in os.listdir("/proc"):
        if not d.isdigit():
            continue
        try:
            with open("/proc/%s/stat" % d, "rb") as f:
                s = f.read().decode("latin-1")
        except OSError:
            continue
        a, b = s.find("("), s.rfind(")")
        if a < 0 or b < a:
            continue
        f = s[b + 2:].split()           # f[k - 3] is field k: the parent 4, the flags 9, the start 22, the class 41
        try:
            out[int(d)] = (s[a + 1:b], int(f[1]), int(f[6]), int(f[19]), int(f[38]))
        except (IndexError, ValueError):
            continue
    return out


def opened(pid):
    """What the process holds open: "cmd" MiSTer's command pipe (a main program reads it), "fuse" a FUSE file
    system's device (its server)."""
    out = set()
    try:
        fds = os.listdir("/proc/%d/fd" % pid)
    except OSError:
        return out
    for fd in fds:
        try:
            t = os.readlink("/proc/%d/fd/%s" % (pid, fd))
        except OSError:
            continue
        if t == "/dev/MiSTer_cmd":
            out.add("cmd")
        elif t == "/dev/fuse":
            out.add("fuse")
    return out


def main_program(pid, holds):
    """MiSTer's main program, or one in its place: it reads the command pipe, or it is a MiSTer* program at the
    card's top (/media/fat/MiSTer, the main programs ports bring along: MiSTer_MVC2). Not by name alone: a
    daemon's script may be called MiSTer_SAM_MCP."""
    if "cmd" in holds:
        return True
    try:
        exe = os.readlink("/proc/%d/exe" % pid)
    except OSError:
        return False
    return os.path.dirname(exe) == "/media/fat" and os.path.basename(exe).startswith("MiSTer")


def spared(ps, daemon, fds):
    """The processes left as they are: init, the system programs of KEEP_NAMES, FUSE servers, and the daemon and
    the main programs with everything they started."""
    roots = {daemon} | {p for p in ps if main_program(p, fds.get(p, ()))}
    keep = {1} | {p for p, v in ps.items() if v[0] in KEEP_NAMES} | {p for p in ps if "fuse" in fds.get(p, ())}
    for p in ps:
        q = p
        for _ in range(64):
            if q in roots:
                keep.add(p)
                break
            if q not in ps or q <= 1:
                break
            q = ps[q][1]
    return keep


def set_class(pid, cls):
    """Every thread of the process into the class; how many."""
    try:
        tids = os.listdir("/proc/%d/task" % pid)
    except OSError:
        return 0
    n = 0
    for t in tids:
        try:
            os.sched_setscheduler(int(t), cls, os.sched_param(0))
            n += 1
        except OSError:
            pass
    return n


def threads_of(pid):
    """{tid: (start, class)} of the process's threads, from /proc/PID/task/TID/stat (fields as procs')."""
    out = {}
    try:
        tids = os.listdir("/proc/%d/task" % pid)
    except OSError:
        return out
    for t in tids:
        try:
            with open("/proc/%d/task/%s/stat" % (pid, t), "rb") as f:
                s = f.read().decode("latin-1")
            w = s[s.rfind(")") + 2:].split()
            out[int(t)] = (int(w[19]), int(w[38]))
        except (OSError, IndexError, ValueError):
            continue
    return out


def set_thread(tid, cls):
    try:
        os.sched_setscheduler(tid, cls, os.sched_param(0))
        return True
    except OSError:
        return False


def read_state():
    """since; {(pid, start, tid, tstart): class} the threads put into SCHED_IDLE; {pid: (start, class)} the
    programs of a file of the form before"""
    since, thr, rec = None, {}, {}
    try:
        with open(STATE) as f:
            for line in f:
                w = line.split()
                if len(w) == 2 and w[0] == "since":
                    since = int(w[1])
                elif len(w) == 6 and w[0] == "t":
                    thr[tuple(int(x) for x in w[1:5])] = int(w[5])
                elif len(w) == 3:
                    rec[int(w[0])] = (int(w[1]), int(w[2]))
    except (OSError, ValueError):
        pass
    return since, thr, rec


def write_state(since, thr, rec):
    with open(STATE + ".new", "w") as f:
        f.write("since %d\n" % since)
        for key, cls in sorted(thr.items()):
            f.write("t %d %d %d %d %d\n" % (key + (cls,)))
        for p, (start, cls) in sorted(rec.items()):
            f.write("%d %d %d\n" % (p, start, cls))
    os.rename(STATE + ".new", STATE)


def hold(daemon):
    ps = procs()
    keep = spared(ps, daemon, {p: opened(p) for p in ps})
    since, thr, rec = read_state()
    if since is None:
        with open("/proc/uptime") as f:
            since = int(float(f.read().split()[0]) * os.sysconf("SC_CLK_TCK")) - 1
    threads = 0
    for p, (name, parent, flags, start, cls) in ps.items():
        if p in keep or flags & PF_KTHREAD or cls not in (SCHED_OTHER, SCHED_BATCH, SCHED_IDLE):
            continue
        for t, (tstart, tcls) in threads_of(p).items():
            if tcls in (SCHED_OTHER, SCHED_BATCH) and set_thread(t, SCHED_IDLE):
                thr.setdefault((p, start, t, tstart), tcls)
                threads += 1
    write_state(since, thr, rec)
    return "%d other programs at the lowest priority while the game runs (pinedra_idle.py, %d threads now)" % (
        len({k[0] for k in thr} | set(rec)), threads)


def go():
    since, thr, rec = read_state()
    for f in (STATE, MARK):
        try:
            os.remove(f)
        except OSError:
            pass
    if since is None and not thr and not rec:
        return ""
    ps = procs()
    back = set()
    # the programs whose threads hold changed, those still running (the same start: not a number used again)
    changed = {p: start for p, start, t, tstart in thr if p in ps and ps[p][3] == start}
    for p, start in changed.items():
        for t, (tstart, tcls) in threads_of(p).items():
            if tcls != SCHED_IDLE:
                continue
            cls = thr.get((p, start, t, tstart))
            if cls is None:
                if since is None or tstart < since:
                    continue            # idle before the game: its own
                cls = SCHED_OTHER       # started during the game by a thread put into SCHED_IDLE
            if set_thread(t, cls):
                back.add(p)
    for p, (start, cls) in rec.items():
        v = ps.get(p)
        if v and v[3] == start and set_class(p, cls):
            back.add(p)
    # a program started during the game by one put into SCHED_IDLE: its idle threads into SCHED_OTHER (a
    # real-time one stays)
    for p, (name, parent, flags, start, cls) in ps.items():
        if (p not in changed and p not in rec and cls == SCHED_IDLE and since is not None and start >= since
                and not flags & PF_KTHREAD):
            for t, (tstart, tcls) in threads_of(p).items():
                if tcls == SCHED_IDLE and set_thread(t, SCHED_OTHER):
                    back.add(p)
    return "%d other programs back to their priority (pinedra_idle.py)" % len(back)


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "hold" and sys.argv[2].isdigit():
        what = lambda: hold(int(sys.argv[2]))
    elif len(sys.argv) in (2, 3) and sys.argv[1] == "go":      # (the daemon passes its number to both)
        what = go
    else:
        sys.stderr.write(__doc__)
        return 2
    with open(LOCK, "w") as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        line = what()
    if line:
        print(line)
    return 0


if __name__ == "__main__":
    sys.exit(main())
