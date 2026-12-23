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
                                     A game whose program is its own repository's release (the folder's
                                     source.txt, a line a package: "URL SHA256 SIZE unpack" and a folder of
                                     DIR where it has several) gets it then: downloaded, checked and
                                     unpacked into pinedra/DIR, plain files alone, and pinedra/DIR/pinned.txt
                                     written last (the packages' SHA-256, then the files they gave), which
                                     Pinedra Collection reads
                                     Last, the folder's own prepare.sh where it has one: what the game's
                                     program reads, made from the player's files (a game that draws through
                                     a core that shows nothing before its first frame)
    pinedra_engine.py prepare DIR [WHAT]
                                     that last step alone, for a game whose program is there: Pinedra
                                     Collection runs it after it has installed more of the game's files,
                                     and before a Launch of a version whose files are not made yet, which
                                     it names (WHAT is prepare.sh's own argument)
    pinedra_engine.py pinned DIR     the programs of DIR's pins alone (source.txt's "unpack" lines), where
                                     the ones unpacked are of another pin: Pinedra Collection runs it in
                                     the background, after an update of Pinedra's brought a new pin for
                                     a game that is installed. Nothing where the pins' programs are there
                                     already. SIGTERM (Pinedra Collection leaves) ends it where nothing is
                                     half done: "stopped" in place of "ok", exit status 0
    pinedra_engine.py instruments    the MIDI instruments (EAWPats, below) when a game with MIDI music
                                     is installed (the package's pinedra/timidity is there) and they
                                     are not: Pinedra Collection runs it, in sight, the first time a
                                     game with MIDI music is played or a MIDI tune in its Music Player
    pinedra_engine.py filter DIR ... update_all's filter for Pinedra's database, in the file that names
                                     the database (downloader_pinedra_gpu.ini, or where the player put
                                     its section: db_home): "pinedra" (every file that is no
                                     game's: the release's database tags them so) and the game folders named,
                                     so that update_all keeps those games' files and no other's

Progress on stdout, one line each: "files DONE TOTAL BYTES_DONE BYTES_TOTAL", and before the first of them
"read BYTES_DONE BYTES_TOTAL" while the package an offline install kept is read through; the end: "ok", or
"error MESSAGE" and exit status 1. PND_FAT names another top folder (tests), PND_DB_URL another
database.
"""
import fcntl
import hashlib
import io
import json
import os
import shutil
import signal
import ssl
import subprocess
import sys
import tarfile
import urllib.request
import zipfile

FAT = os.environ.get("PND_FAT", "/media/fat")
PND = os.path.join(FAT, "pinedra")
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


def db_files():
    """The ini files MiSTer's Downloader takes its databases from, in its own order (its
    docs/drop-in-databases.md): downloader.ini, the files of the folder downloader/ beside it, then the files
    downloader_*.ini, each lot by name. Hidden files are not read."""
    out = [os.path.join(FAT, "downloader.ini")]
    for folder, head in ((os.path.join(FAT, "downloader"), ""), (FAT, "downloader_")):
        try:
            names = os.listdir(folder)
        except OSError:
            continue
        out += sorted(os.path.join(folder, n) for n in names
                      if n.startswith(head) and n.endswith(".ini") and not n.startswith("."))
    return [f for f in out if os.path.isfile(f)]


def db_home():
    """(file, address) of Pinedra's database as the Downloader has it: the first of its ini files with a section
    [pinedra_gpu], which is the one it uses when the section is there twice. The file Pinedra gives out is
    downloader_pinedra_gpu.ini, but a player may have put the section into downloader.ini, or the file into the
    folder downloader/ or under another name: update_all then updates the card all the same, and until 0.46.2
    this program found no database there, so that a game's files came from an old offline package or not at
    all. (None, None) without the section; the address is None for a section that names none."""
    for f in db_files():
        try:
            lines = open(f, encoding="utf-8", errors="replace").read().splitlines()
        except OSError:
            continue
        sect, found, url = None, False, None
        for line in lines:
            t = line.strip()
            if t.startswith("[") and t.endswith("]"):
                if found:
                    break                       # the section there twice in a file: its first
                sect = t[1:-1].strip().lower()
                found = sect == SECTION
            elif found and "=" in t and not t.startswith((";", "#")):
                k, v = t.split("=", 1)
                if k.strip().lower() == "db_url" and url is None:
                    url = v.strip()
        if found:
            return f, url or None
    return None, None


def db_url():
    return os.environ.get("PND_DB_URL") or db_home()[1]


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


def folders_of(d, shared):
    """the paths of the package a game's folder needs: its own, and those of the folders that SHARED (its text) names
    it for ("FOLDER GAME ...")"""
    out = ("pinedra/%s/" % d,)
    for line in shared.splitlines():
        w = line.split()
        if len(w) > 1 and not w[0].startswith("#") and d in w[1:]:
            out += ("pinedra/%s/" % w[0],)
    return out


def from_package(d, pkg):
    """the game's files from the kept package; False, with nothing placed, when the package is of another
    release than the one installed and update_all's drop-in is there: an offline install that update_all
    has updated since keeps its first package, whose files are that release's and which lacks the games
    added after it, so update_all's database gives them"""
    meta = {"pinedra/VERSIONS", "pinedra/SHARED", "pinedra/MANIFEST", "pinedra/KEEP"}
    # the archive read once, in its order (it is compressed, and a second look means all of it again: a minute on
    # the MiSTer): what the game needs is kept as it comes by, by the folders the installed release's SHARED gives it
    try:
        with open(os.path.join(PND, "SHARED"), encoding="utf-8", errors="replace") as f:
            guess = folders_of(d, f.read())
    except OSError:
        guess = folders_of(d, "")
    members, kept, said, size = {}, {}, 0, os.path.getsize(pkg)
    with open(pkg, "rb") as raw, tarfile.open(fileobj=raw, mode="r:gz") as t:
        for m in t:
            if raw.tell() - said >= 1 << 20:
                said = raw.tell()
                say("read", said, size)
            if not m.isfile():
                continue
            p = m.name.lstrip("./")
            members[p] = m
            if p in meta or p.startswith(guess):
                kept[p] = t.extractfile(m).read()
                if (p == "pinedra/VERSIONS" and db_url()
                        and release_of(kept[p].decode("utf-8", "replace")) != installed_release()):
                    return False
        ver = kept.get("pinedra/VERSIONS")
        rel = release_of(ver.decode("utf-8", "replace")) if ver else None
        if rel != installed_release() and db_url():
            return False
        # the game's folder, and the folders it shares with others (pinedra/SHARED: "FOLDER GAME ...")
        prefix = folders_of(d, kept.get("pinedra/SHARED", b"").decode())
        if "pinedra/MANIFEST" not in kept:
            fail("the kept package has no manifest")
        sums = {}
        for line in kept["pinedra/MANIFEST"].decode().splitlines():
            if len(line) > 66:
                sums[line[66:]] = line[:64]
        keep = set(kept.get("pinedra/KEEP", b"").decode().split())
        mine = sorted((p for p in members if p.startswith(prefix)), key=lambda p: members[p].offset)
        if not mine and rel != installed_release():
            # an offline install from before this game, on a card that update_all's files name no database on
            fail("this card's offline package (%s) is from before this game, and no downloader ini names "
                 "Pinedra's database. Put downloader_pinedra_gpu.ini into the card's top folder, then try again"
                 % (rel or "no release named"))
        if not mine:
            fail("the kept package has no files of %s" % d)
        total = sum(members[p].size for p in mine)
        done = 0
        for i, p in enumerate(mine):
            data = kept.pop(p) if p in kept else t.extractfile(members[p]).read()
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


class Stopped(BaseException):
    """SIGTERM while a package is downloaded (pinned, stoppable)"""


def pinned(d, stoppable=False):
    """A game whose program is its own repository's release: pinedra/DIR/source.txt says where, a line a package,
    "URL SHA256 SIZE unpack" and, where the game has several, the folder of DIR that package goes into. Each
    package (a .tar.gz, its files at its top) is downloaded, checked and unpacked: plain files alone, none over a
    file of the folder that is the release's own (pinedra/FILES's, and the three every such folder has).
    pinedra/DIR/pinned.txt is written last: the packages' SHA-256 with a '+' between them, then each file they
    gave. With a pinned.txt that names these packages and its files there nothing is done; the files of a package
    before that the new ones lack are removed. An unpacking that was cut short left no list, or the list before:
    the next run writes every file again.
    One at a time for a folder (/tmp/pinedra_pinned.DIR.lock, held to the end). The daemon waits on the same
    lock before it starts the folder's game, so that no game starts on programs half unpacked: this program goes
    on when Pinedra Collection, which started it, has its core taken away.
    STOPPABLE (the command "pinned", which Pinedra Collection runs in the background): SIGTERM ends it where
    nothing is half done. Pinedra Collection sends it when it leaves, for a game's start among others, so that
    nothing is downloaded or written to the card under a game. A download is dropped at once. A package that is
    being unpacked is finished first, and after the last one the list is written as ever, "ok". Else "stopped",
    exit status 0, no list: the next run fetches again."""
    base = os.path.join(PND, d)
    try:
        lines = open(os.path.join(base, "source.txt"), encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        return
    pins = []
    for line in lines:
        v = line.split()
        if len(v) not in (4, 5) or v[3] != "unpack":
            continue
        sub = v[4] if len(v) == 5 else ""
        if sub and not sub.replace("-", "").replace("_", "").isalnum():
            fail("%s/source.txt names a folder that is not one: %r" % (d, sub))
        try:
            pins.append((v[0], v[1].lower(), int(v[2]), sub))
        except ValueError:
            fail("%s/source.txt does not name the program's size" % d)
    if not pins:
        return
    lock = open("/tmp/pinedra_pinned.%s.lock" % d, "w")
    fcntl.flock(lock, fcntl.LOCK_EX)            # (let go when the function ends, or the program)
    ident = "+".join(p[1] for p in pins)
    # the release's own files of the folder, which no package's file of the same name replaces
    own = {"run.sh", "VERSION", "source.txt"}
    try:
        for line in open(os.path.join(PND, "FILES"), encoding="utf-8", errors="replace"):
            if line.startswith("pinedra/%s/" % d):
                own.add(line.strip()[len("pinedra/%s/" % d):])
    except OSError:
        pass
    note = os.path.join(base, "pinned.txt")
    try:
        old = [l for l in open(note, encoding="utf-8").read().split("\n") if l]
    except OSError:
        old = []
    if old and old[0] == ident and all(os.path.isfile(os.path.join(base, f)) for f in old[1:]):
        return
    total, done, names = sum(p[2] for p in pins), 0, []
    stop = {"asked": False, "now": False}       # SIGTERM came; a download runs, which it may end at once

    def on_term(sig, frame):
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        stop["asked"] = True
        if stop["now"]:
            raise Stopped()

    def stopped():
        if os.path.exists(tmp):
            os.remove(tmp)
        say("stopped")
        sys.exit(0)
    if stoppable:
        signal.signal(signal.SIGTERM, on_term)
    say("phase", 3)                             # for Pinedra Collection: the program from its repository
    say("files", 0, len(pins), 0, total)
    # onto the card as it comes, not into memory (a program is tens of megabytes), and unpacked from there
    tmp = os.path.join(base, "pinned.download")
    for k, (url, sha, size, sub) in enumerate(pins):
        h, got, said = hashlib.sha256(), 0, 0
        try:
            stop["now"] = True
            if stop["asked"]:
                raise Stopped()                 # (between two packages: the ones before are whole)
            r = open(url[7:], "rb") if url.startswith("file://") else urllib.request.urlopen(url, timeout=60,
                                                                                           context=context())
            with r, open(tmp, "wb") as f:
                while True:
                    b = r.read(1 << 16)
                    if not b:
                        break
                    f.write(b)
                    h.update(b)
                    got += len(b)
                    if got > size:
                        break                   # more than the release names: not it, and not written to its end
                    if got - said >= 1 << 20:
                        said = got
                        say("files", k, len(pins), done + min(got, size), total)
            stop["now"] = False
        except Stopped:
            stopped()
        except Exception as e:
            stop["now"] = False
            if os.path.exists(tmp):
                os.remove(tmp)
            fail("the game's program could not be downloaded, is the MiSTer online? (%s)" % e)
        if stop["asked"]:
            stopped()                           # (it came as the download ended: nothing is unpacked yet)
        if got != size or h.hexdigest() != sha:
            os.remove(tmp)
            fail("the game's program as downloaded is not the one this release names")
        had = len(names)
        try:
            with tarfile.open(tmp, mode="r:gz") as t:
                for m in t:
                    rel = m.name[2:] if m.name.startswith("./") else m.name
                    if not m.isfile() or not rel or rel.startswith("/") or ".." in rel.split("/"):
                        continue
                    rel = sub + "/" + rel if sub else rel
                    if rel in own or rel in ("pinned.txt", "pinned.download"):
                        continue                # the release's own file of that name stays
                    dst = os.path.join(base, rel)
                    os.makedirs(os.path.dirname(dst), exist_ok=True)
                    with t.extractfile(m) as i, open(dst + ".new", "wb") as o:
                        shutil.copyfileobj(i, o, 1 << 20)
                    os.chmod(dst + ".new", 0o755)
                    if os.path.exists(dst):     # (a rename over a file leaks space on exFAT: place())
                        os.remove(dst)
                    os.rename(dst + ".new", dst)
                    names.append(rel)
        except (tarfile.TarError, OSError, EOFError) as e:
            os.remove(tmp)
            fail("the game's program could not be unpacked (%s)" % e)
        os.remove(tmp)
        if len(names) == had:
            fail("the game's program as downloaded holds no file")
        done += size
        say("files", k + 1, len(pins), done, total)
    for f in old[1:]:
        if f not in names and ".." not in f.split("/") and not f.startswith("/"):
            try:
                os.remove(os.path.join(base, f))
            except OSError:
                pass
    with open(note + ".new", "w", encoding="utf-8") as f:
        f.write("\n".join([ident] + names) + "\n")
    if os.path.exists(note):
        os.remove(note)
    os.rename(note + ".new", note)


def prepare(d, what=None):
    """A game folder's own step once the game's files and its program are there: pinedra/DIR/prepare.sh, where the
    folder has one. It makes what the program reads from the player's files, which would otherwise be the game's
    first start's work, before any picture. Its first line is "expect N", the lines to come, and each line after
    it counts as a step of the progress; when it ends with a status that is not 0, its last line is why. `what` is
    the script's own argument: the one version of the game to make the files of, where it has more than one."""
    hook = os.path.join(PND, d, "prepare.sh")
    if not os.path.exists(hook):
        return
    p = subprocess.Popen(["sh", hook] + ([what] if what else []), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, universal_newlines=True)
    expect, seen, last = 0, 0, ""
    for line in p.stdout:
        line = line.rstrip()
        if line.startswith("expect "):
            try:
                expect = int(line.split()[1])
            except (IndexError, ValueError):
                expect = 0
            if expect:
                say("phase", 4)                 # the game's files are made
                say("files", 0, expect, 0, expect)
            continue
        if not line:
            continue
        seen, last = seen + 1, line
        if expect:
            say("files", min(seen, expect), expect, min(seen, expect), expect)
    if p.wait() != 0:
        fail(last or "the game's files could not be made")


def install(d):
    if not d or "/" in d or d.startswith("."):
        fail("not a game folder: %r" % d)
    pkg = os.path.join(PND, "package.tar.gz")
    if not (os.path.exists(pkg) and from_package(d, pkg)):
        from_database(d)
    pinned(d)
    prepare(d)
    say("ok")


def write_filter(dirs):
    """Pinedra's database section with the filter line, its other lines as they were, in the file the Downloader
    takes the section from (db_home). The other lines of that file, which may be the player's downloader.ini, stay
    byte for byte: each line keeps its own ending. Nothing without the section (an offline install, a card set up
    by hand)."""
    home = db_home()[0]
    if not home:
        say("ok")
        return
    with open(home, "rb") as f:
        raw = f.read()
    lines = raw.decode("utf-8", "surrogateescape").splitlines(keepends=True)
    eol = "\r\n" if raw.count(b"\r\n") * 2 > raw.count(b"\n") else "\n"
    terms = "pinedra " + " ".join(sorted(set(tag(x) for x in dirs)))
    want = "filter = " + terms.strip()
    out, sect, done, first = [], None, False, True

    def put():
        # after the section's last line that is not empty, so that the gap before the next section stays
        k = len(out)
        while k > 0 and not out[k - 1].strip():
            k -= 1
        if k > 0 and not out[k - 1].endswith(("\n", "\r")):
            out[k - 1] += eol
        out.insert(k, want + eol)

    for line in lines:
        t = line.strip()
        if t.startswith("[") and t.endswith("]"):
            if sect == SECTION and first and not done:
                put()
                done = True
            if sect == SECTION:
                first = False                   # the section there again: the Downloader does not read that one
            sect = t[1:-1].strip().lower()
        elif sect == SECTION and first and "=" in t and t.split("=", 1)[0].strip().lower() == "filter":
            if not done:
                out.append(want + (line[len(line.rstrip("\r\n")):] or eol))
                done = True
            continue
        out.append(line)
    if sect == SECTION and first and not done:
        put()
        done = True
    if not done:
        say("ok")
        return
    data = "".join(out).encode("utf-8", "surrogateescape")
    if data == raw:
        say("ok")
        return
    tmp = home + ".new"
    with open(tmp, "wb") as f:
        f.write(data)
    os.remove(home)
    os.rename(tmp, home)
    say("ok")


def main():
    if len(sys.argv) >= 3 and sys.argv[1] == "install":
        install(sys.argv[2])
    elif len(sys.argv) in (3, 4) and sys.argv[1] == "prepare":
        d = sys.argv[2]
        if not d or "/" in d or d.startswith("."):
            fail("not a game folder: %r" % d)
        what = sys.argv[3] if len(sys.argv) == 4 else None
        if what is not None and not (what.isalnum() and what.isascii()):
            fail("not a version's name: %r" % what)
        prepare(d, what)
        say("ok")
    elif len(sys.argv) == 3 and sys.argv[1] == "pinned":
        d = sys.argv[2]
        if not d or "/" in d or d.startswith("."):
            fail("not a game folder: %r" % d)
        pinned(d, stoppable=True)
        say("ok")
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
