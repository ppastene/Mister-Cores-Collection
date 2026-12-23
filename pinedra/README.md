# Pinedra Collection for MiSTer

Pinedra Collection brings games, apps and demos to the MiSTer: source ports
of classic PC games run on the MiSTer's ARM CPU, and Pinedra GPU, a 3D GPU
core for the MiSTer's FPGA (roughly OpenGL ES 1.1 class), renders every
frame. Each game gets its own entry in MiSTer's menu.

Each Pinedra Collection release ships the Pinedra GPU core and driver it was
tested with. Pinedra GPU stands on its own: developers can use the core and
the driver for their own programs (github.com/catallo/pinedra-gpu).

Pinedra is said "Pin-eh-dra". Its "Pi" sounds like the "Pi" in Pinterest,
not like the Pi in Raspberry Pi.

The name joins two words from 3D graphics. Pineda stands for Juan Pineda,
whose 1988 paper "A Parallel Algorithm for Polygon Rasterization" described
the way Pinedra's core fills triangles. Polyhedra are solid shapes with flat
faces, what 3D games are built from: the wireframe shapes turning behind
Pinedra Collection's pages are polyhedra.

Pinedra GPU (the core and the driver) and Pinedra Collection (the launcher and
its scripts) are open source.

This release has:

- Quake II (Yamagi Quake II) with The Reckoning, Ground Zero and the
  Quake II demo
- Quake (QuakeSpasm) with Scourge of Armagon and Dissolution of Eternity
- Quake III Arena (ioquake3) with Team Arena
- Doom (PrBoom+) with Doom II and Final Doom (The Plutonia Experiment and
  TNT: Evilution)
- Hexen with Deathkings of the Dark Citadel, and Heretic (dsda-doom)
- Tomb Raider (OpenLara)
- Duke Nukem 3D (EDuke32)
- Homeworld (Gardens of Kadesh, ported by jschulbach)
- MDK (MDK SDL, ported by Andrea Bogazzi)
- Star Wars: Dark Forces (The Force Engine, ported by Andrea Bogazzi)
- Crazy Taxi, the arcade game and the Dreamcast game in one entry (the
  games' own programs, drawn by the Pinedra SPEC VR2 core)
- Giga Wing 2 (Tourniquet's port: the arcade game's own program, drawn by
  the Pinedra SPEC VR2 core)
- Zero Gunner 2 (Tourniquet's port: the arcade game's own program, drawn by
  the Pinedra SPEC VR2 core)
- Chaos Field (hust's port: the arcade game's own program, drawn by the
  Pinedra SPEC VR2 core)
- Pilotwings 64 (Turbochop's port, which Pinedra Collection installs from
  their GitHub)
- Abuse (Abuse 1.0.9, ported by Turbochop)
- Cave Story (NXEngine-evo)
- Tyrian (OpenTyrian)
- Marvel vs. Capcom 2 and Capcom vs. SNK 2 (gibletto's ports, which Pinedra
  Collection installs from his GitHub)
- Ikaruga and Under Defeat (hust's ports, drawn by the Pinedra SPEC VR2 core,
  which Pinedra Collection installs from archive.org)
- Super Geometry Dust (Turbochop's port, which Pinedra Collection installs
  from their GitHub)
- Touhou 6, Touhou 7 and Animal Crossing (kimchiman52's ports, which
  Pinedra Collection installs from their GitHub)
- GLExcess, an OpenGL demo from 2001, and Voodoo Lights, a screensaver for
  3dfx's Voodoo from 1997

Pinedra Collection downloads the Quake, Doom, Heretic and Duke Nukem 3D
shareware episodes and the Quake III Arena demo for you ("Get the demo"), and
Cave Story and Tyrian, which are freeware, whole ("Get the game"). "Get the
game" also downloads Abuse, GLExcess, Voodoo Lights and Super Geometry Dust.
More games are coming in later releases.

This is a beta: please report anything that breaks (see "When something goes
wrong"). News and new versions: https://www.patreon.com/pinedragpu

## What you need

- A MiSTer (DE10-Nano) with an up-to-date setup (MiSTer main and Linux as
  installed by `update_all` or the downloader).
- For the full games and mission packs: the files from your own copy (GOG or
  Steam). The demos and the titles "Get the game" downloads need nothing
  else. For Marvel vs. Capcom 2 and Capcom vs. SNK 2: the arcade's ROM set or
  GD-ROM, or an image of your own Dreamcast disc. For Ikaruga and Under
  Defeat: the arcade's GD-ROM. For Touhou 6 and 7: the files of your own copy
  of the Windows game. For Animal Crossing: an image of your own USA
  GameCube disc.
- Keyboard and mouse, or a controller.
- Any display the MiSTer can drive: HDMI, or analog video including 15 kHz
  CRTs. Games start at 640 × 480, which works everywhere.

## Installing

With update_all (MiSTer on the network):

1. Put `downloader_pinedra_gpu.ini` into the SD card's top folder (next to
   `downloader.ini`). Download it from https://github.com/pinedra-collection/db,
   or create it yourself with these two lines:

       [pinedra_gpu]
       db_url = https://raw.githubusercontent.com/pinedra-collection/db/main/pinedra_gpu.json.zip

   A drop-in from before December 2026 names
   `https://pinedra.ai/install/pinedra_gpu.json.zip`: that address keeps
   working as a mirror with the same files, so there is no need to change it.

2. Run `update_all` (or MiSTer's `downloader`). It fetches Pinedra's files
   and keeps them up to date on every later run. Nothing of Pinedra shows up
   in MiSTer's menu yet.
3. Once: Scripts, then `pinedra_setup`. It starts Pinedra's daemon and adds
   it to the MiSTer's startup (the daemon starts a game when its core
   loads), which update_all can't do.
4. MiSTer's menu now has a "Pinedra Collection" folder with Pinedra Collection
   and every game whose files are there.

Without a network, from the offline package (`pinedra_install.sh` and
`pinedra-gpu-VERSION.tar.gz` from the newest release on
https://github.com/pinedra-collection/collection/releases/latest, each release
with its own page there; https://pinedra.ai/releases/ mirrors them):

1. Copy `pinedra_install.sh` into the card's `Scripts` folder and
   `pinedra-gpu-VERSION.tar.gz` next to it (or into the card's top folder,
   or onto a USB drive).
2. On the MiSTer: Scripts, then `pinedra_install`. It takes a few minutes.
   It installs Pinedra and updates the games you have. The package stays on
   the card as `pinedra/package.tar.gz`, and Pinedra Collection takes a game's
   engine data from it when you install that game.

What Pinedra touches on the card: the `pinedra` folder (Pinedra's files, and
the engine data and cores of your games), `games/pinedra` (game data, saves and
settings), the filter line in the drop-in ini (which games update_all
fetches), the `_Pinedra Collection` menu folder (created by `pinedra_setup` or the
offline installer: a shortcut to Pinedra Collection and one per game whose files
are there), `Scripts/pinedra_setup.sh` (and `pinedra_install.sh` from the
package), and one line in `linux/user-startup.sh`. It doesn't touch
`MiSTer.ini`. All games run on one core, `pinedra/config/Pinedra Collection.rbf`:
each game's shortcut loads it under the game's own core name, `p_` plus the
game's name (`p_Quake`), so settings, controller maps and `MiSTer.ini`
sections of another project's core with the same name stay separate. A
`MiSTer.ini` section for one of the games uses that name (`[p_Quake]`, or
`+p_*` for all of them). The offline installer logs to `pinedra/install.log`.

## Adding a game's files

A game's engine data comes onto the card with the game: when you install its
files or its demo, Pinedra Collection installs the engine data too (a dialog
shows the progress), and from then on update_all keeps it up to date. Remove
a game's files and the next update_all removes its engine data. Copy the
files back by hand and Launch reads "Install". So the card only
holds and updates the games you actually have.

The Quake II demo comes with Pinedra: "Get the demo" on Quake II's page
installs it, and it plays the demo's three levels until you add the full
game (with update_all it's there right away). Other demos can't ship with
Pinedra, so Pinedra Collection downloads them on the MiSTer ("Get the demo" on the
game's page): the Quake, Doom, Heretic and Duke Nukem 3D shareware episodes
and the Quake III Arena demo. Cave Story is freeware: "Get the game" downloads all
of it, with Aeon Genesis' English translation. So is Tyrian 2.1, which "Get
the game" downloads too. Tyrian 2000 (GOG) works as well: put its folder into
the install folder and use "Install game files".

Marvel vs. Capcom 2 and Capcom vs. SNK 2 are gibletto's ports, which
Pinedra Collection downloads from his GitHub when you install a game's files.
They run through his own MiSTer main program: the first time, Pinedra
Collection asks before it adds the game's section to `MiSTer.ini`, and keeps
a copy of the file beside it. Their music in the Music Player and their
pictures in Pinedra Collection come from the Dreamcast disc, as a .gdi, .cue
or .iso image or its files (not a .chd). With the arcade game alone there is
no music, and the picture is the game's title screen from libretro-thumbnails,
downloaded once. gibletto's ports: https://github.com/gibletto/mvc2-naomi-dc and
https://github.com/gibletto/cvs2-naomi-dc

Ikaruga is hust's port, which Pinedra Collection installs the same way, from
hust's archive.org item, and starts through its own MiSTer main program. It needs the
arcade's GD-ROM as MAME's ikaruga set has it: gdl-0010.chd and ikaruga.zip.
Its first start unpacks the GD-ROM, which takes under a minute. Until then its
picture in Pinedra Collection is the title screen from libretro-thumbnails,
after that one made from the game's own files. The Pinedra SPEC VR2 core draws
for it. Its options (Rotate and Flip for a screen that lies flat or a monitor
on its side, HDMI integer scale, NAOMI BIOS) are on its Settings in Pinedra
Collection, where a change counts from the next launch, and in its OSD, where
a change takes effect after Reset game. NAOMI BIOS starts the game as the
arcade board does, through the board's own start screens and with its system
menu; the BIOS is in MAME's ikaruga.zip or naomi.zip. If you installed Ikaruga
before it ran on this core, Pinedra Collection offers the update. hust's port:
https://archive.org/details/ikaruga-mister

Under Defeat is hust's port too, installed and started the same way. It needs
the arcade's GD-ROM as MAME's undefeat set has it: gdl-0035.chd and
undefeat.zip. Its first start unpacks the GD-ROM, which takes a minute or two.
The Pinedra SPEC VR2 core draws for it too, and it has the NAOMI BIOS option as
Ikaruga has. Its other options are in its OSD. hust's port:
https://archive.org/details/underdefeat-mister

Touhou 6, Touhou 7 and Animal Crossing are kimchiman52's ports, which
Pinedra Collection installs the same way, from their GitHub, and starts through
their own MiSTer main programs. Touhou 6 needs the files of your own copy of
the game at version 1.02h: its six .DAT files and its bgm folder (the Steam
edition's files do not work). Touhou 7 needs version 1.00b's th07.dat and
thbgm.dat. Animal Crossing needs the image of your own USA disc (GAFE01,
revision 0) as a .iso or .gcm. Their options are in their OSD. kimchiman52's
ports: https://github.com/kimchiman52/th06-mister,
https://github.com/kimchiman52/th07-mister and
https://github.com/kimchiman52/animal-crossing-mister

While Pinedra Collection runs, it asks for new releases of these ports. A
newer one puts UPDATE on the game's picture and an Update button beside
Launch. Settings, General, Check for updates turns this off: nothing is asked,
no UPDATE shows and no title pictures are downloaded until you turn it on
again.

Start Pinedra Collection from the "Pinedra Collection" menu folder. The Games page shows
every game as a picture, made on the MiSTer from the game's own files
(Pinedra ships none), with a state tag in the corner when it can't start yet.
Pick one and press A (Enter) for its page: Launch starts it, Settings has its
options. For a game without its files, open it and choose Install game files
(for the Quake II demo: Settings, "Full game"): Pinedra Collection shows which files it
needs and the install folder, `pinedra/install` on the card. Copy them there
(over the network, or with the card in a PC), choose Install again, and the
game gets set up and shows up in the menu. Where a game's music comes
separately, it works the same way: the game's settings in Pinedra Collection then show
"Music" with Install.

Each game's files live in their own folder in `games/pinedra` on the card
(`/media/fat/games/pinedra/<game>`), together with its settings, saves and
screenshots. A game's folder in `games/pinedra` on a USB drive is found on
whichever drive holds it, as MiSTer finds a core's games: MiSTer can number
its USB drives differently after a restart. The `pinedra` folder only holds Pinedra's own files. In
Pinedra Collection, Settings, Storage, "Default games folder" picks where new installs go
(`games/pinedra` on the SD card or on a USB drive), and Settings, General,
"Menu folder" picks where the "Pinedra Collection" folder sits in MiSTer's menu (at
the top or inside one of its folders). Each game can also live somewhere
else: its settings in Pinedra Collection end with "Game files", which shows where it is,
and Move takes its files, saves included, to another drive (mission packs,
Team Arena and Doom's games move along with the game whose folder they
share). Delete next to it removes the game's files, saves included, after
asking: a game's mission packs or expansion go with it, the other games in
its folder (Doom II next to Doom) stay, and Pinedra's own settings for the
game stay. The engine data leaves with
the next update_all. Updating from a version before that moves each game's
files out of `pinedra` into `games/pinedra` once, by itself.

There are two ways to bring a game's files, and Pinedra Collection's Install lists the
files for each:

1. GOG's setup file, as is: Pinedra Collection unpacks it right on the MiSTer.
2. The folders of the game installed on a PC (GOG or Steam).

Files packed in a `.7z` archive can go into the install folder as they are:
Pinedra Collection unpacks the archive while it installs.

Mission packs need the full version of their game.

Homeworld needs three files from your own copy: `Homeworld.big`,
`HW_Comp.vce` and `HW_Music.wxd`. They are in the classic game's folder
`Homeworld1Classic/Data` of the Homeworld Remastered Collection (GOG or
Steam). An original CD version works too, in English and patched to 1.05:
from its folder copy `Update.big` as well, which holds the patch's data.
Add the `Movies` folder if you want the cutscenes.

Dark Forces uses the original PC game's DARK.GOB, SOUNDS.GOB, SPRITES.GOB,
TEXTURES.GOB and the complete LFD folder. Press Select for graphics and controls.

Pilotwings 64 is Turbochop's port of Nintendo's flight game. It needs an
unmodified dump of your own US cartridge, unpacked, as a `.z64`, `.v64` or
`.n64`. The European and Japanese versions don't work. Its program is
downloaded when you install the game, so the MiSTer has to be online then. The
left stick steers, the right stick looks around. Normal uses 640 x 480 with
MSAA. Enhanced offers 1024 x 768 at 4:3 or 1280 x 720 at 16:9. Both offer
30 or 60 fps. In Enhanced, select Show advanced to change the resolution,
detail distances, mipmaps, MSAA or analogue camera. Turbochop's port:
https://github.com/Turbochop/pilotwings64-pinedra

MDK installs from GOG's setup file, `setup_mdk_1.0_hotfix_(56405).exe`, or
from the `TRAVERSE`, `FALL3D`, `STREAM` and `MISC` folders of the game
installed on a PC (GOG or Steam). GOG's setup file holds the game's texts in
several languages: the install window has a Language row for them, set to
English.

Crazy Taxi is the arcade game and the Dreamcast game in one entry. The arcade
game needs MAME's `crzytaxi.zip` and `naomi.zip`, both. The Dreamcast game
needs the image of your own European disc, as a `.chd`, or as a `.gdi` or a
`.cue` with its track files, with Crazy Taxi in its name. Either one is enough. With both
installed, Version on the game's page chooses which one starts. The programs
are downloaded when you install the game, so the MiSTer has to be online
then. Right after that the install prepares the game's files, which takes a
minute or two. They run at full speed with the Processor clock at 1000 MHz
(Settings, General). To leave, open the OSD and choose Quit to Pinedra
Collection.

Giga Wing 2 is Tourniquet's port of Takumi's arcade game, on the same core.
It needs MAME's `gwing2.zip` and no BIOS set. Its program is downloaded when
you install the game, so the MiSTer has to be online then, and the install
checks the ROM set in a few seconds. To leave, open the OSD and choose Quit to
Pinedra Collection. Tourniquet's port:
https://gitlab.com/DecompRecomp/gigawing2-recomp

Zero Gunner 2 is Tourniquet's port of Psikyo's arcade game, on the same core.
It needs MAME's `zerogu2.zip` and no BIOS set, and installs as Giga Wing 2
does. Tourniquet's port: https://gitlab.com/DecompRecomp/zerogunner2-recomp

Chaos Field is hust's port of MileStone's arcade game, on the same core. It
needs the arcade's GD-ROM as MAME's cfield set has it: `gdl-0025.chd` and
`cfield.zip`, both. Its program is downloaded when you install the game, so
the MiSTer has to be online then. Right after that the install prepares the
game's files, which takes about two minutes. A is the shot, B the sword and X
the field change; Select puts in a coin. F2 on a keyboard opens the arcade's
test menu. NAOMI BIOS on the game's Settings starts it through the arcade
board's own start screens; it needs the BIOS, which is in MAME's cfield.zip or
in naomi.zip. To leave, open the OSD and choose
Quit to Pinedra Collection. hust's port:
https://archive.org/details/chaosfield-mister

Doom's games take add-ons, map packs and mods. Put a `.wad` file (with a
`.deh` file of the same name if it comes with one), or a folder with one
add-on's files, into `addons` in Doom's games folder
(`games/pinedra/doom/addons`), then pick it in the game's settings under
"Selected Add-on". Doom lists the add-ons with maps for Doom, while Doom II, Plutonia
and TNT list those with maps for Doom II. Each add-on keeps its own saves.
Installing from GOG's or Steam's DOOM + DOOM II also brings Sigil, Sigil II,
No Rest for the Living and the Master Levels. If you installed Doom before,
put the setup file (or the game's folder) into the install folder again:
the game's settings then show "Add-ons" with Install now. Classic, Boom and MBF map
packs work, mods made only for GZDoom don't.

## Playing

Pick a game in the "Pinedra Collection" menu folder. Its core loads, Pinedra's logo
plays for a few seconds (any key or button skips it), then the game starts.
Quitting from the game's own menu takes you back to MiSTer's menu, and so
does loading another core from the OSD. In a game's OSD (F12 or the menu
button), "Quit to Pinedra Collection" ends the game and opens Pinedra
Collection: whatever you haven't saved in the game is lost.

Pinedra Collection works with the keyboard (arrows, Enter, Esc, Q and E for the
pages, P to play) or a controller (d-pad or left stick, A, B, the shoulder
buttons, Start). The button hints follow whichever you used last. A on a
setting opens a list of its values.

Per game, Pinedra Collection sets the resolution, vertical sync, the FPS counter
(Show FPS) and, on a FreeSync TV over HDMI, the frame rate: Frame rate locks
the output to a fixed 25 to 100 fps, offering only the rates your TV
supports. A resolution picked in the game's own menu shows up in Pinedra Collection as
well. Show FPS overrides the game's own menu on every launch. The shooters have
Invert look: pushing the right stick up looks down, as some players prefer. The
mouse isn't affected. In Doom, Heretic and Hexen the stick looks up and down only
with mouse look (free look) on in the game's menu.

Pinedra Collection's Settings, Music Player plays the music of your installed games
from their own files, as the games play it: pick a game, then a track, and the
game's next tracks follow. It keeps playing while you browse Pinedra Collection
and stops when a game starts. Start stops it. Right from a game's tracks goes to
the Visualizer button: the music's pictures, full screen (left and right change
them, B goes back). Each game and track shows its music's format: OGG, MP3, WAV,
MIDI, ADX, OPL (the FM synthesizer Heretic, Hexen and Tyrian play their music on) or AICA
(the arcade's sound chip, for Ikaruga's music: it needs Ikaruga 0.2.2 or later,
and the game started once, which unpacks the disc).

Pinedra Collection's Settings, General, Processor clock sets how fast the
MiSTer's processor runs while Pinedra's games run: 800 MHz as it comes, 1000
MHz, which most boards run and the more demanding titles coming soon will
need, or 1200 MHz for boards that won the silicon lottery and have good
cooling (a heatsink with a fan). A higher clock is tested for half a minute
before it's kept. If your MiSTer freezes during the test, turn it off and on
again, and Pinedra Collection goes back to the clock that worked. The clock
goes back to 800 MHz when the game ends, and other cores aren't affected.
Pinedra Collection asks about it once, at its first start after the update.

Settings, General, GPU clock sets how fast Pinedra's GPU runs in games: 125
MHz, about 20% faster, or 100 MHz, the clock the GPU was designed for. Some
MiSTers can't keep up with 125 MHz: choose 100 MHz if a game freezes or shows
wrong pixels. The new clock takes effect from the next start of a game.
Pinedra Collection itself always runs at 100 MHz, so its settings are always
within reach. The first game on 125 MHz is a test: if its picture stops in
the first half minute, Pinedra sets 100 MHz and goes back to Pinedra
Collection by itself, and if your MiSTer froze completely, switching it off
and on again does the same. The start animation shows the clock of the core
that runs, in its corner under the core's version.

The games of the Pinedra SPEC VR2 core, such as Crazy Taxi, have a clock of
their own, once such a game is installed: Settings, General, GPU clock (SPEC
VR2). 133 MHz is the clock that core is made to run at. Choose 120, 109 or
100 MHz if a game freezes or shows wrong pixels. It takes effect from the
next start of a game. No test runs for this clock.

Settings, General, Performance overlay shows the frame rate and where each
frame's time goes (processor, driver, GPU) in the top right corner of every
game: Compact, or Detailed with each processor core's load, the clock, the
free memory and the busiest other programs. Alt + Print Screen switches it in
a game, through compact, detailed and off.

Settings, Themes changes Pinedra Collection's look. Go up and down the list
and the theme changes at once.

While one of Pinedra's games runs, the other programs in the background get the
processor only when the game doesn't need it, so they can't make it stutter.
They keep working, just more slowly (Settings, CPU Activity, Other programs).

Five programs of other projects keep working during games and can make them
stutter: the hybrid ports' launcher, MiSTer Frontier, Zaparoo, MisterZine and
Remote (mrext). Each one has a switch in Settings, CPU Activity. Paused, it waits
while one of Pinedra's games runs and carries on when you leave the game. All
but Zaparoo are paused during games by default. Zaparoo keeps running so that
you can switch games with a card, at the lowest priority like the other
programs. Set it to Paused during games if you don't need that. Its cards then
do nothing in Pinedra's games. While Remote is paused, your phone can't control
the MiSTer until you leave the game.

The Processes button there shows the other programs that used the processor in
the last 30 seconds, like top does: how much of a processor core each one took, how
often a second it woke up, and what happens to it in games. Each wake-up takes
the core from a game for a moment. Programs marked in yellow take 1 % or more,
or wake up 10 times a second or more.

Quake III Arena and Team Arena download missing maps and mods when you join
a server (Pinedra Collection's Auto download, on by default, which also overrides the
game's own menu on every launch).

Keyboard, mouse and player 1's controller go to the game. The analog
output's signal (Auto, 31 kHz or 15 kHz), the 15 kHz lines (interlaced or
progressive), the 15 kHz refresh (60 or 50 Hz) and which screen vertical sync
follows are set once for every game, in Pinedra Collection's Settings, Display.
Changing the signal asks whether your screen shows it and switches back by
itself after 12 seconds if you don't confirm. The OSD (F12 or the menu
button) still has MiSTer's own settings for each game, such as the scaler
and the volume.

Quake II controls: WASD and mouse (space jumps, C crouches, the wheel
switches weapons), or the arrows like the original. On a controller the left
stick moves and the right stick looks, A jumps, B crouches, X and Y switch
weapons, R and the right trigger fire, L and the left trigger walk, Select
opens the inventory and Start the menu. MiSTer sets these buttons up by
itself. Everything can be remapped in the game's own options.

Quake controls: on a controller like Quake II (B swims down, Select shows the
scores). On the keyboard like id's original: arrows move and turn, Ctrl or
the left mouse button fires, space jumps, 1 to 8 pick a weapon, Shift walks,
the mouse looks while you hold its middle button. Everything can be remapped
in the game's own options.

Quake III Arena controls: on a controller like Quake II (Select shows the
scores, the d-pad moves and turns, and in the menus the d-pad or left stick
moves, A selects, B or Start goes back). Keyboard and mouse like id's
original, WASD and mouse. In the console, commands need a leading `/` while a
match is running (without it the line goes to chat).

Duke Nukem 3D controls: on a controller the left stick moves and the right
stick looks, A jumps, B crouches, X and Y switch weapons, R and the right
trigger fire, L opens doors and uses things, the left trigger kicks, Select
uses the inventory item (the stick buttons choose it) and Start opens the
menu. Keyboard and mouse as in EDuke32, everything can be remapped in the
game's own options.

Cave Story controls: on a controller the d-pad or the left stick moves and
looks up and down, B jumps, A fires, L and R switch weapons, Y opens the
inventory, X the map and Start the menu. On the keyboard the game's own
keys: the arrows, Z jumps, X fires, A and S switch weapons, Q the
inventory, W the map.

Tyrian controls: on a controller the d-pad or the left stick moves and goes
through the menus, A fires, B changes the rear weapon's mode, X or L fires the
left sidekick, Y or R the right one, Start opens the game's menu and Select
pauses. On the keyboard the game's own keys, which its setup menu shows and
changes. The game gives the ship inertia: it speeds up over a few frames and
drifts on after you let go, as in 1995. On Tyrian's Settings in Pinedra
Collection, Ship inertia Off makes it move at full speed at once and stop the
moment you let go.

Marvel vs. Capcom 2 and Capcom vs. SNK 2 controls: set the buttons once in
the OSD (System, Define joystick buttons), as for any core: it asks for the
game's own buttons in the game's order. A pad not set up yet plays as the
cabinet, Y X L over B A R, Select inserts a coin. Hold Start and Coin for two
seconds to quit. Test opens the arcade's own test menu once you have set a
button for it.

## Screens

Games start at 640 × 480, which a 15 kHz CRT shows in full, and so does any
HDMI display. Every game's Resolution menu also offers 640 × 240 (240p): the
game drawn in 240 lines, which a 15 kHz CRT shows without interlace, so
without flicker and a little faster, at half the vertical detail (small text
gets hard to read). CRTs hide the edges of the picture (overscan), and the HUD
with them: Pinedra Collection's Settings, Display, "CRT visible area" shrinks every game
at 640 × 480 (and Pinedra Collection) into the middle of the screen with a black border.
Higher resolutions (HDMI) aren't affected. Pick the largest value where
Pinedra Collection's yellow frame shows on all four sides (with Pinedra Collection's Screen at
640 × 480). If your CRT shows the picture off-center, the same page shifts
it left, right, up and down for every game, like a TV's own position
controls (HDMI isn't affected). The games of the Pinedra SPEC VR2 core, such
as Crazy Taxi, fill the whole picture, and the visible area doesn't reach
them. For them the same page has "CRT picture width (SPEC VR2)", once such a
game is installed: it loads that core with a test picture, where left and
right make the picture narrower or wider, A keeps the width and B leaves it
as it was. The height stays as it is. Higher resolutions (800 × 600 up to
1920 × 1080) are for HDMI and VGA monitors: set them in Pinedra Collection or in the
game. Pinedra Collection shows each resolution's aspect ratio (4:3, 16:9, 5:4).
Pinedra Collection's own Screen setting is Auto: 1280 × 720 when a display is on HDMI
(and `MiSTer.ini` has no `direct_video`), otherwise 640 × 480. You can also
set 640 × 480, 960 × 540, 1024 × 768 or 1280 × 720.

On HDMI the MiSTer scales every picture to its single output mode.
Resolutions that aren't a whole multiple of it, such as 1024 × 768 on a
1080p display, look smoother with a scaler filter than with plain scaling.
The core's OSD (video processing) takes MiSTer's filter files, as for any
MiSTer core: a horizontal filter, a vertical one (a scanline filter there
gives the lines of a CRT) and a shadow mask. MiSTer keeps them for each
game. The output mode is the `video_mode` line in `MiSTer.ini`
(MiSTer's default is 720p; Pinedra doesn't change it). Some resolutions fit
it exactly and stay sharp without a filter:

| Output | 16:9 | 4:3 (black bars at the sides) |
|---|---|---|
| 1080p | 640 × 360, 960 × 540, 1920 × 1080 | 480 × 360, 720 × 540, 1440 × 1080 |
| 720p | 640 × 360, 1280 × 720 | 480 × 360, 960 × 720 |

480 × 360 and 640 × 360 take the GPU less work than 640 × 480, 720 × 540 a
little more; 960 × 720, 1280 × 720 and up are for lighter games. With `vscale_mode=4` or `5` (integer scaling) in `MiSTer.ini`,
the MiSTer switches its HDMI output to a whole multiple of the game's
resolution, so 960 × 540 can go out as 540p, which many TVs can't display
(black screen): pick 640 × 360, or another `vscale_mode`. Pinedra Collection
warns at launch when a game's resolution would go out that way: Back, or
Proceed to start anyway. "Don't show this again" turns the warning off, and
Settings, General, "Size warning" turns it back on.

Is your screen turned on its side, as in an arcade cabinet for vertical
games? Pinedra Collection draws itself upright on it: Settings, Display,
"Screen orientation". CW is for a screen turned clockwise, CCW for one
turned counter-clockwise. Auto, which is the default, follows `osd_rotate`
in `MiSTer.ini`, the setting that turns MiSTer's own menu: 1 is CW and 2 is
CCW. The resolutions stay the same, 640 × 480 on a 15 kHz CRT included, and
the CRT picture's position on the same page then moves the picture the way
you see it. Games are not turned, so this is for a cabinet with games made
for such a screen. The OSD in Pinedra's games is not turned either.

## When something goes wrong

- A Pinedra core stays black: Pinedra's daemon probably isn't running. Run
  `pinedra_setup` from the Scripts menu. Once is enough, from then on it
  starts with the MiSTer. It also repairs `linux/user-startup.sh` when the
  daemon couldn't start from it, for example after the file was saved on
  Windows.
- A Pinedra core still stays black, even after loading it again: power the
  MiSTer off and on once. A restart while a game was rendering can leave the
  FPGA's memory connection in a state only a power cycle clears (the reset
  button no longer causes this).
- A game that quits on its own shows an error screen: what happened and the
  last lines of the log. "Save a bug report" writes one text file to the
  card, `pinedra/bugreports/bugreport-DATE-TIME.txt`, with the log, the
  versions, the settings and `MiSTer.ini`. Please send it along with a few
  words on what you were doing, via https://www.patreon.com/pinedragpu.
- Pinedra Collection's System page can save a bug report too.
- A game stutters every few seconds: look at Settings, CPU Activity, Processes
  for a program marked in yellow. The bug report lists them too.
- Running update_all (or the offline installer) again repairs an
  installation. Your settings, saves and game files stay.

## Updating

update_all fetches every new version, nothing else to do. With the offline
package: install the new package the same way. Settings, saves and game
files stay. Files from the previous version that the new one no longer has
get removed.

Some games get their program from their own project (Crazy Taxi and Giga
Wing 2, for example). After an update, Pinedra Collection downloads their
new programs in the background while it runs. A line at the bottom shows the
progress, and you can keep using everything else. A game that is being
updated says UPDATING and starts as soon as its program is there. With
Settings, General, Check for updates off, nothing is downloaded and these
games start with the programs they have.

## Removing

Installed with update_all: over SSH, run `/media/fat/Scripts/pinedra_setup.sh
--off` (stops the daemon, takes it out of `linux/user-startup.sh` and removes
the "Pinedra Collection" menu folder), then `/media/fat/Scripts/update.sh
--uninstall pinedra_gpu`: Downloader removes Pinedra's files, the setup
script and `downloader_pinedra_gpu.ini`.

From the offline package: over SSH,
`/media/fat/Scripts/pinedra_install.sh --uninstall`. It removes Pinedra's
files, the engine data, the cores and the line in `linux/user-startup.sh`.

Both leave your game files and saves (`games/pinedra`, or wherever you moved
a game) and Pinedra's settings (`pinedra/settings`) on the card: delete those
folders to remove them too.

## Licences

Pinedra's own parts are open source: the core under the GPL 3 and the driver
under the LGPL 3 (https://github.com/catallo/pinedra-gpu), Pinedra Collection
and its scripts under the MPL 2.0
(https://github.com/pinedra-collection/collection). Each game
runs on a source port under its own
licence, as do the libraries (SDL2, OpenAL Soft and others). Their texts are
in `pinedra/licenses`. The source code of every port and library as built
for this release, with Pinedra's changes, is available next to the release:
`pinedra-gpu-VERSION-sources.tar.gz` on each release's page at
https://github.com/pinedra-collection/collection/releases (and at https://pinedra.ai/releases/VERSION/).
The Quake II demo data is id Software's, under its own licence
(`pinedra/q2/q2demo/license.txt`): it may be copied free of charge, with that
licence next to it. The instruments the games play their MIDI music with are
EAWPats by Eric A. Welsh (`pinedra/timidity/eawpats/copyrigh.txt`), which
your MiSTer downloads from Gentoo's mirrors the first time you play a game
with MIDI music from Pinedra Collection, or a MIDI tune in its Music Player;
until then, and wherever the download fails, FreePats plays
(`pinedra/licenses`).
