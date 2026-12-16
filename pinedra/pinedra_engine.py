#!/usr/bin/env python3
"""pinedra_engine.py - A game's engine installed when its game is (Pinedra Collection): no engine by
default, only once the game's demo data is installed or downloaded, or its full data is installed.

    pinedra_engine.py install DIR    the game folder DIR's files (its engine, libraries, scripts,
                                     cores) into /media/fat/pinedra/DIR, and those of the folders
                                     it shares (pinedra/SHARED: the MIDI instruments): from the package an offline
                                     install kept (pinedra/package.tar.gz) when it is the release
                                     installed or no drop-in is there, else from update_all's
                                     database (the drop-in's db_url), each file checked (the
                                     manifest's SHA-256, the database's MD5 and size) and put in
                                     place, a file the player keeps (overwrite false, KEEP) left
    pinedra_engine.py instruments    the MIDI instruments (EAWPats, below) when a game with MIDI music
                                     is installed (the package's pinedra/timidity is there) and they
                                     are not: Pinedra Collection runs it, in sight, the first time a
                                     game with MIDI music is played or a MIDI tune in its Music Player
    pinedra_engine.py filter DIR ... update_all's filter for Pinedra's database in its drop-in
                                     (downloader_pinedra_gpu.ini): "pinedra" (every file that is no
                                     game's: the release's database tags them so) and the game folders named,
                                     so that update_all keeps those games' files and no other's

Progress on stdout, one line each: "files DONE TOTAL BYTES_DONE BYTES_TOTAL"; the end: "ok", or
"error MESSAGE" and exit status 1. PND_FAT names another top folder (tests), PND_DB_URL another
database.
"""
import fcntl
import hashlib
import io
import json
import os
import shutil
import ssl
import sys
import tarfile
import urllib.request
import zipfile

FAT = os.environ.get("PND_FAT", "/media/fat")
PND = os.path.join(FAT, "pinedra")
DROPIN = os.path.join(FAT, "downloader_pinedra_gpu.ini")
# the certificate list: update_all's (its downloader keeps it current), else the one Pinedra ships
# (pinedra/cacert.pem: the MiSTer's Linux has none of its own, so a card where update_all never ran
# could not check any host)
CACERT = os.path.join(FAT, "Scripts/.config/downloader/cacert.pem")
if not os.path.exists(CACERT):
    CACERT = os.path.join(PND, "cacert.pem")
SECTION = "pinedra_gpu"

# The MIDI instruments: EAWPats 12, Eric A. Welsh's patch set for the Gravis UltraSound and
# Timidity, the standard after the sets were compared side by side, fetched when a MIDI game is
# played for the first time or a MIDI tune in the music player. All 128 General MIDI instruments and
# the drum kits, where the package's FreePats has 72: Duke Nukem 3D's "Stalker" played without its
# pad, synth strings, synth brass and sawtooth lead (a player's report). Not in the package: its
# author asks for credit and that it is never sold, but part of it comes from Gravis's own patches,
# so each MiSTer downloads it from Gentoo's mirrors, as Gentoo's and Slackware's own packages do,
# checked by its SHA-256 (the MD5 SlackBuilds names, 8ebcf058..., matches it too). FreePats stays
# the fallback: settings.sh and Pinedra Collection take EAWPats when pinedra/timidity/eawpats.cfg is
# there, which is written last. PND_EAW_URL names another address (tests).
EAW_FILE = "eawpats12_full.tar.gz"
EAW_SIZE = 32047230
EAW_SHA256 = "0a1b7368e6e525d62900b34bd061ccc830e6fe1747601ede703e3eb0d1d968b6"
EAW_URLS = ["https://distfiles.gentoo.org/distfiles/85/" + EAW_FILE,
            "https://gentoo.osuosl.org/distfiles/85/" + EAW_FILE,
            "https://ftp.fau.de/gentoo/distfiles/85/" + EAW_FILE,
            "https://mirrors.mit.edu/gentoo-distfiles/distfiles/85/" + EAW_FILE]
TIMIDITY = os.path.join(PND, "timidity")


def say(*a):
    print(*a, flush=True)


def fail(msg):
    say("error", msg)
    sys.exit(1)


def tag(s):
    """a tag as Downloader compares it: small letters, without - and _"""
    return s.lower().replace("-", "").replace("_", "")


def context():
    if os.path.exists(CACERT):
        return ssl.create_default_context(cafile=CACERT)
    return ssl.create_default_context()


def fetch(url, timeout=60):
    if url.startswith("file://"):
        with open(url[7:], "rb") as f:
            return f.read()
    with urllib.request.urlopen(url, timeout=timeout, context=context()) as r:
        return r.read()


def db_url():
    u = os.environ.get("PND_DB_URL")
    if u:
        return u
    try:
        sect = None
        for line in open(DROPIN, encoding="utf-8", errors="replace"):
            s = line.strip()
            if s.startswith("[") and s.endswith("]"):
                sect = s[1:-1].strip().lower()
            elif sect == SECTION and "=" in s:
                k, v = s.split("=", 1)
                if k.strip().lower() == "db_url":
                    return v.strip()
    except OSError:
        pass
    return None


def place(rel, data, keep):
    """data into FAT/rel: a new file beside the old one, the old one removed, renamed into place (a
    rename over a file leaks space on exFAT); a file the player keeps is left where it is there"""
    dst = os.path.join(FAT, rel)
    if keep and os.path.exists(dst):
        return
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    tmp = dst + ".new"
    with open(tmp, "wb") as f:
        f.write(data)
    os.chmod(tmp, 0o755)
    if os.path.exists(dst):
        os.remove(dst)
    os.rename(tmp, dst)


def release_of(text):
    """the release a VERSIONS file names (its line "release 20261207d"), else None"""
    for line in text.splitlines():
        w = line.split()
        if len(w) == 2 and w[0] == "release":
            return w[1]
    return None


def installed_release():
    try:
        with open(os.path.join(PND, "VERSIONS"), encoding="utf-8", errors="replace") as f:
            return release_of(f.read())
    except OSError:
        return None


def from_package(d, pkg):
    """the game's files from the kept package; False, with nothing placed, when the package is of another
    release than the one installed and update_all's drop-in is there: an offline install that update_all
    has updated since keeps its first package, whose files are that release's and which lacks the games
    added after it, so update_all's database gives them"""
    with tarfile.open(pkg, "r:gz") as t:
        members = {m.name.lstrip("./"): m for m in t.getmembers() if m.isfile()}
        ver = members.get("pinedra/VERSIONS")
        rel = release_of(t.extractfile(ver).read().decode("utf-8", "replace")) if ver else None
        if rel != installed_release() and db_url():
            return False
        # the game's folder, and the folders it shares with others (pinedra/SHARED: "FOLDER GAME ...")
        prefix = ("pinedra/%s/" % d,)
        if "pinedra/SHARED" in members:
            for line in t.extractfile(members["pinedra/SHARED"]).read().decode().splitlines():
                w = line.split()
                if len(w) > 1 and not w[0].startswith("#") and d in w[1:]:
                    prefix += ("pinedra/%s/" % w[0],)
        man = members.get("pinedra/MANIFEST")
        if man is None:
            fail("the kept package has no manifest")
        sums = {}
        for line in t.extractfile(man).read().decode().splitlines():
            if len(line) > 66:
                sums[line[66:]] = line[:64]
        keep = set()
        if "pinedra/KEEP" in members:
            keep = set(t.extractfile(members["pinedra/KEEP"]).read().decode().split())
        # in the archive's order: a compressed archive is read forward once
        mine = sorted((p for p in members if p.startswith(prefix)), key=lambda p: members[p].offset)
        if not mine:
            fail("the kept package has no files of %s" % d)
        total = sum(members[p].size for p in mine)
        done = 0
        for i, p in enumerate(mine):
            data = t.extractfile(members[p]).read()
            if hashlib.sha256(data).hexdigest() != sums.get(p):
                fail("%s differs from the package's manifest" % p)
            place(p, data, p in keep)
            done += len(data)
            say("files", i + 1, len(mine), done, total)
    return True


def from_database(d):
    url = db_url()
    if not url:
        fail("no database: neither the offline package nor update_all's drop-in is there")
    try:
        z = zipfile.ZipFile(io.BytesIO(fetch(url)))
        db = json.loads(z.read(z.namelist()[0]))
    except Exception as e:
        fail("the database could not be read (%s): is the MiSTer online?" % e)
    want = tag(d)
    # the game folder's files and those of the folders it shares (tagged with it too)
    mine = sorted((p, e) for p, e in db.get("files", {}).items() if p.startswith("pinedra/")
                  and want in [tag(x) for x in e.get("tags", []) if isinstance(x, str)])
    if not mine:
        fail("the database has no files of %s" % d)
    total = sum(e.get("size", 0) for p, e in mine)
    done = 0
    for i, (p, e) in enumerate(mine):
        dst = os.path.join(FAT, p)
        keep = e.get("overwrite") is False
        # a file that is there already as the database has it stays
        if os.path.exists(dst) and os.path.getsize(dst) == e.get("size"):
            if hashlib.md5(open(dst, "rb").read()).hexdigest() == e.get("hash"):
                done += e.get("size", 0)
                say("files", i + 1, len(mine), done, total)
                continue
        data = None
        for attempt in range(3):
            try:
                data = fetch(e["url"])
                break
            except Exception as x:
                err = x
        if data is None:
            fail("%s could not be downloaded (%s)" % (p, err))
        if len(data) != e.get("size") or hashlib.md5(data).hexdigest() != e.get("hash"):
            fail("%s came different from the database's" % p)
        place(p, data, keep)
        done += len(data)
        say("files", i + 1, len(mine), done, total)


def fetch_progress(url, size):
    """url's bytes, the progress said as one file of SIZE bytes"""
    if url.startswith("file://"):
        with open(url[7:], "rb") as f:
            return f.read()
    out, said = bytearray(), 0
    with urllib.request.urlopen(url, timeout=60, context=context()) as r:
        while True:
            b = r.read(1 << 16)
            if not b:
                break
            out += b
            if len(out) - said >= 1 << 20:
                said = len(out)
                say("files", 0, 1, len(out), size)
    return bytes(out)


def instruments():
    """EAWPats into pinedra/timidity/eawpats and pinedra/timidity/eawpats.cfg when a game with MIDI
    music is installed (the package's timidity folder is there: pinedra/SHARED) and they are not.
    True when they are there; a download that fails says so ("note ...") and leaves FreePats playing:
    Pinedra Collection then plays the game or the tune with FreePats and tries again at its next start"""
    cfg = os.path.join(TIMIDITY, "eawpats.cfg")
    dst = os.path.join(TIMIDITY, "eawpats")
    if os.path.exists(cfg) and os.path.exists(os.path.join(dst, "gravis.cfg")):
        return True
    if not os.path.isdir(TIMIDITY):
        return False
    # one download at a time (Collection's start and the daemon's --sync-menu can meet): the second waits
    # for the first and then finds them there
    lock = open("/tmp/pinedra_instruments.lock", "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    if os.path.exists(cfg) and os.path.exists(os.path.join(dst, "gravis.cfg")):
        return True
    urls = [os.environ["PND_EAW_URL"]] if os.environ.get("PND_EAW_URL") else EAW_URLS
    say("files", 0, 1, 0, EAW_SIZE)     # its size at once, for Pinedra Collection's panel
    data, why = None, "no address"
    for u in urls:
        try:
            got = fetch_progress(u, EAW_SIZE)
        except Exception as e:
            why = "%s: %s" % (u, e)
            continue
        if len(got) == EAW_SIZE and hashlib.sha256(got).hexdigest() == EAW_SHA256:
            data = got
            break
        why = "%s: not the file expected" % u
    if data is None:
        say("note", "the MIDI instruments (EAWPats) could not be downloaded (%s): FreePats plays" % why)
        return False
    # unpacked beside, then put in place, the list written last: what is half there is never taken
    tmp = dst + ".new"
    shutil.rmtree(tmp, ignore_errors=True)
    os.makedirs(tmp)
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as t:
        for m in t.getmembers():
            name = m.name.lstrip("./")
            rel = name[len("eawpats/"):] if name.startswith("eawpats/") else ""
            if not m.isfile() or not rel or rel.startswith("/") or ".." in rel.split("/"):
                continue
            p = os.path.join(tmp, rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "wb") as f:
                f.write(t.extractfile(m).read())
    if not os.path.exists(os.path.join(tmp, "gravis.cfg")):
        shutil.rmtree(tmp, ignore_errors=True)
        say("note", "the MIDI instruments (EAWPats): the archive holds no gravis.cfg: FreePats plays")
        return False
    if os.path.exists(cfg):
        os.remove(cfg)
    shutil.rmtree(dst, ignore_errors=True)
    os.rename(tmp, dst)
    # SDL2_mixer's and SDL_mixer 1.2's Timidity: the General MIDI instruments (gravis.cfg: bank 0, the
    # standard drum kit) and the GS drum kits; the author's credit stays beside them (copyrigh.txt)
    with open(cfg + ".new", "w") as f:
        f.write("# EAWPats 12 by Eric A. Welsh (eawpats/copyrigh.txt), downloaded by pinedra_engine.py instruments\n"
                "dir %s\nsource gravis.cfg\nsource gsdrums.cfg\n" % dst)
    os.rename(cfg + ".new", cfg)
    say("files", 1, 1, EAW_SIZE, EAW_SIZE)
    return True


def install(d):
    if not d or "/" in d or d.startswith("."):
        fail("not a game folder: %r" % d)
    pkg = os.path.join(PND, "package.tar.gz")
    if not (os.path.exists(pkg) and from_package(d, pkg)):
        from_database(d)
    say("ok")


def write_filter(dirs):
    """the drop-in's [pinedra_gpu] with the filter line, its other lines as they were; nothing without
    the drop-in (an offline install, a card set up by hand)"""
    try:
        lines = open(DROPIN, encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        say("ok")
        return
    terms = "pinedra " + " ".join(sorted(set(tag(x) for x in dirs)))
    want = "filter = " + terms.strip()
    out, sect, done = [], None, False
    for line in lines:
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            if sect == SECTION and not done:
                out.append(want)
                done = True
            sect = s[1:-1].strip().lower()
        elif sect == SECTION and "=" in s and s.split("=", 1)[0].strip().lower() == "filter":
            if not done:
                out.append(want)
                done = True
            continue
        out.append(line)
    if sect == SECTION and not done:
        out.append(want)
        done = True
    if not done:
        say("ok")
        return
    text = "\n".join(out) + "\n"
    try:
        if open(DROPIN, encoding="utf-8", errors="replace").read() == text:
            say("ok")
            return
    except OSError:
        pass
    tmp = DROPIN + ".new"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(text)
    os.remove(DROPIN)
    os.rename(tmp, DROPIN)
    say("ok")


def main():
    if len(sys.argv) >= 3 and sys.argv[1] == "install":
        install(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] == "instruments":
        instruments()
        say("ok")
    elif len(sys.argv) >= 2 and sys.argv[1] == "filter":
        write_filter(sys.argv[2:])
    else:
        print(__doc__)
        sys.exit(2)


if __name__ == "__main__":
    main()
