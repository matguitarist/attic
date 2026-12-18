import Foundation
import AtticModels

/// The hand-written part of each system's help page. Everything else on the
/// page (ROM folder, file types, emulators, BIOS) comes from the system
/// taxonomy, the emulator catalog and the core info files, so it can't
/// drift from what Attic actually does.
struct SystemHelpInfo {
    let manufacturer: String
    let year: Int
    /// English Wikipedia article title.
    let wikipediaTitle: String
    /// Resources rather than strings, so the ROMs folders' _sysinfo.txt
    /// can have them in English whatever the app's language.
    var controls: [LocalizedStringResource] = []
    var notes: [LocalizedStringResource] = []

    var wikipediaURL: URL {
        URL(string: "https://en.wikipedia.org/wiki/")!.appending(path: wikipediaTitle)
    }
}

enum SystemHelpContent {
    static func info(for system: CanonicalSystemID) -> SystemHelpInfo? {
        byID[system.baseSystem]
    }

    private static let discNote = LocalizedStringResource("Disc images work best as .chd — one compressed file per disc. For .cue/.bin dumps, keep each .cue next to its .bin files.")
    private static let multiDiscNote = LocalizedStringResource("For multi-disc games, list the discs in an .m3u playlist (one file name per line) and keep only the .m3u visible, so the emulator can swap discs.")
    private static let romsetNote = LocalizedStringResource("Keep each game zipped and named after its romset (for example mslug.zip). Don't unzip or rename them: arcade emulators find games by these names.")
    private static let fbneoVersionNote = LocalizedStringResource("Romsets must match FinalBurn Neo's version (1.0.0.03). Sets from other versions or from another emulator may fail to load.")
    private static let coinControls = LocalizedStringResource("Select inserts a coin, Start starts the game.")
    private static let keishoNote = LocalizedStringResource("Keisho recognizes games by their contents, so romsets from any MAME version work, and a clone finds the files it shares in its parent's zip beside it. In the game, Guide + Start or Escape quits.")
    private static let odinNote = LocalizedStringResource("In Odin, Guide + Start or Ctrl+Q quits, and Guide or Escape opens its menu.")
    private static let mameVersionNote = LocalizedStringResource("These games run in MAME's current core, so the romsets must come from the same MAME version.")
    private static let sixButtonControls = LocalizedStringResource("Six-button fighting games use the four face buttons for light and medium attacks, and L and R for the strongest ones.")

    private static let byID: [CanonicalSystemID: SystemHelpInfo] = [
        .nes: .init(manufacturer: "Nintendo", year: 1983, wikipediaTitle: "Nintendo_Entertainment_System"),
        .snes: .init(manufacturer: "Nintendo", year: 1990, wikipediaTitle: "Super_Nintendo_Entertainment_System"),
        .satellaview: .init(manufacturer: "Nintendo", year: 1995, wikipediaTitle: "Satellaview",
                    notes: [LocalizedStringResource("Satellaview games are .bs dumps of what was broadcast. Snes9x plays them through the BS-X BIOS (BS-X.bin), in the BIOS folder.")]),
        .sufami: .init(manufacturer: "Bandai", year: 1996, wikipediaTitle: "Sufami_Turbo",
                    notes: [LocalizedStringResource("SuFami Turbo cartridges are .st files. Snes9x plays them through the SuFami Turbo BIOS (STBIOS.bin), in the BIOS folder.")]),
        .gba: .init(manufacturer: "Nintendo", year: 2001, wikipediaTitle: "Game_Boy_Advance"),
        .virtualboy: .init(manufacturer: "Nintendo", year: 1995, wikipediaTitle: "Virtual_Boy",
                           controls: [LocalizedStringResource("The Virtual Boy's second D-pad is on the right stick.")],
                           notes: [LocalizedStringResource("Games show in red and black on a flat screen. Attic turns off the core's VR mode, which needs a kind of OpenGL macOS doesn't offer.")]),
        .genesis: .init(manufacturer: "Sega", year: 1988, wikipediaTitle: "Sega_Genesis",
                        controls: [LocalizedStringResource("Six-button games use the four face buttons plus L and R.")]),
        .mastersystem: .init(manufacturer: "Sega", year: 1985, wikipediaTitle: "Master_System"),
        .gamegear: .init(manufacturer: "Sega", year: 1990, wikipediaTitle: "Game_Gear"),
        .segacd: .init(manufacturer: "Sega", year: 1991, wikipediaTitle: "Sega_CD", notes: [discNote, multiDiscNote]),
        .sega32x: .init(manufacturer: "Sega", year: 1994, wikipediaTitle: "32X"),
        .saturn: .init(manufacturer: "Sega", year: 1994, wikipediaTitle: "Sega_Saturn", notes: [discNote, multiDiscNote]),
        .dreamcast: .init(manufacturer: "Sega", year: 1998, wikipediaTitle: "Dreamcast",
                          notes: [LocalizedStringResource("Dreamcast games work best as .chd or .gdi dumps. The BIOS files go in a dc folder inside the BIOS folder.")]),
        .psx: .init(manufacturer: "Sony", year: 1994, wikipediaTitle: "PlayStation_(console)", notes: [discNote, multiDiscNote]),
        .atari2600: .init(manufacturer: "Atari", year: 1977, wikipediaTitle: "Atari_2600"),
        .atari5200: .init(manufacturer: "Atari", year: 1982, wikipediaTitle: "Atari_5200"),
        .atari7800: .init(manufacturer: "Atari", year: 1986, wikipediaTitle: "Atari_7800"),
        .atarilynx: .init(manufacturer: "Atari", year: 1989, wikipediaTitle: "Atari_Lynx"),
        .atarijaguar: .init(manufacturer: "Atari", year: 1993, wikipediaTitle: "Atari_Jaguar",
                            controls: [LocalizedStringResource("The Jaguar's number pad isn't on modern controllers; games that need it map its keys to spare buttons.")]),
        .pcengine: .init(manufacturer: "NEC", year: 1987, wikipediaTitle: "TurboGrafx-16"),
        .pcenginecd: .init(manufacturer: "NEC", year: 1988, wikipediaTitle: "TurboGrafx-CD", notes: [discNote]),
        .supergrafx: .init(manufacturer: "NEC", year: 1989, wikipediaTitle: "PC_Engine_SuperGrafx"),
        .pcfx: .init(manufacturer: "NEC", year: 1994, wikipediaTitle: "PC-FX", notes: [discNote]),
        .threedo: .init(manufacturer: "The 3DO Company", year: 1993, wikipediaTitle: "3DO_Interactive_Multiplayer", notes: [discNote]),
        .cdi: .init(manufacturer: "Philips", year: 1991, wikipediaTitle: "CD-i", notes: [discNote]),
        .neogeo: .init(manufacturer: "SNK", year: 1990, wikipediaTitle: "Neo_Geo_(system)",
                       controls: [LocalizedStringResource("Neo Geo A, B, C and D are the bottom, right, left and top buttons."), coinControls],
                       notes: [romsetNote, fbneoVersionNote,
                               LocalizedStringResource("neogeo.zip (the Neo Geo BIOS set) goes in the BIOS folder, still zipped."),
                               LocalizedStringResource("Games run in free play, so Start begins a game without coins. They first show the Neo Geo boot screen for about 10 seconds.")]),
        .cps1: .init(manufacturer: "Capcom", year: 1988, wikipediaTitle: "CP_System",
                     controls: [coinControls, sixButtonControls], notes: [romsetNote, fbneoVersionNote]),
        .cps2: .init(manufacturer: "Capcom", year: 1993, wikipediaTitle: "CP_System_II",
                     controls: [coinControls, sixButtonControls], notes: [romsetNote, fbneoVersionNote]),
        .cps3: .init(manufacturer: "Capcom", year: 1996, wikipediaTitle: "CP_System_III",
                     controls: [coinControls, sixButtonControls], notes: [romsetNote, fbneoVersionNote]),
        .gb: .init(manufacturer: "Nintendo", year: 1989, wikipediaTitle: "Game_Boy"),
        .gbc: .init(manufacturer: "Nintendo", year: 1998, wikipediaTitle: "Game_Boy_Color"),
        .n64: .init(manufacturer: "Nintendo", year: 1996, wikipediaTitle: "Nintendo_64"),
        .n64dd: .init(manufacturer: "Nintendo", year: 1999, wikipediaTitle: "64DD",
                    notes: [LocalizedStringResource("64DD disks are .ndd files. Mupen64Plus-Next needs the 64DD IPL as IPL.n64 in a Mupen64plus folder inside the BIOS folder; ParaLLEl N64 needs the same file as 64DD_IPL.bin.")]),
        .dsiware: .init(manufacturer: "Nintendo", year: 2008, wikipediaTitle: "DSiWare",
                    notes: [LocalizedStringResource("DSiWare runs on a DSi, so melonDS DS needs a DSi's own files in the BIOS folder: dsi_bios7.bin, dsi_bios9.bin, its firmware and its system NAND."),
                            LocalizedStringResource("Each game is installed on the NAND while you play it and removed afterwards. melonDS DS downloads the game's name and icon from Nintendo the first time.")]),
        .nds: .init(manufacturer: "Nintendo", year: 2004, wikipediaTitle: "Nintendo_DS",
                    controls: [LocalizedStringResource("The touch screen follows the mouse; click to touch.")]),
        .n3ds: .init(manufacturer: "Nintendo", year: 2011, wikipediaTitle: "Nintendo_3DS",
                    controls: [LocalizedStringResource("The touch screen follows the mouse; click to touch.")],
                    notes: [LocalizedStringResource("Use decrypted game dumps (.3ds, .cci or .cxi).")]),
        .gamecube: .init(manufacturer: "Nintendo", year: 2001, wikipediaTitle: "GameCube",
                    controls: [LocalizedStringResource("Dolphin uses its own controller setup. Configure it once in Dolphin (Controllers) — Attic's controller settings don't apply to the Dolphin app.")],
                    notes: [LocalizedStringResource("Dumps work best as .rvz (compressed, lossless) or .iso.")]),
        .wiiware: .init(manufacturer: "Nintendo", year: 2008, wikipediaTitle: "WiiWare",
                    controls: [LocalizedStringResource("Dolphin uses its own controller setup. Configure it once in Dolphin (Controllers) — Attic's controller settings don't apply to the Dolphin app.")],
                    notes: [LocalizedStringResource("Keep each game as a .wad file: Dolphin installs it for the session when it starts.")]),
        .wii: .init(manufacturer: "Nintendo", year: 2006, wikipediaTitle: "Wii",
                    controls: [LocalizedStringResource("Dolphin uses its own controller setup. Configure it once in Dolphin (Controllers) — Attic's controller settings don't apply to the Dolphin app.")],
                    notes: [LocalizedStringResource("Dumps work best as .rvz (compressed, lossless), .wbfs or .iso.")]),
        .wiiu: .init(manufacturer: "Nintendo", year: 2012, wikipediaTitle: "Wii_U",
                    notes: [LocalizedStringResource("Use .wua files (Cemu's compressed format), or .wud/.wux disc images.")]),
        .fds: .init(manufacturer: "Nintendo", year: 1986, wikipediaTitle: "Family_Computer_Disk_System",
                    controls: [LocalizedStringResource("Select switches the disk side in most games.")]),
        .pokemini: .init(manufacturer: "Nintendo", year: 2001, wikipediaTitle: "Pokémon_Mini"),
        .gameandwatch: .init(manufacturer: "Nintendo", year: 1980, wikipediaTitle: "Game_&_Watch",
                    notes: [LocalizedStringResource("Game & Watch games are .mgw files, converted from MAME's artwork and romsets.")]),
        .sg1000: .init(manufacturer: "Sega", year: 1983, wikipediaTitle: "SG-1000"),
        .naomi: .init(manufacturer: "Sega", year: 1998, wikipediaTitle: "Sega_NAOMI",
                    controls: [LocalizedStringResource("Select inserts a coin, Start starts the game.")],
                    notes: [LocalizedStringResource("Keep each game zipped with its MAME romset name. The NAOMI BIOS (naomi.zip) goes in a dc folder inside the BIOS folder.")]),
        .atomiswave: .init(manufacturer: "Sammy", year: 2003, wikipediaTitle: "Atomiswave",
                    controls: [LocalizedStringResource("Select inserts a coin, Start starts the game.")],
                    notes: [LocalizedStringResource("Keep each game zipped with its MAME romset name. The Atomiswave BIOS (awbios.zip) goes in a dc folder inside the BIOS folder.")]),
        .naomi2: .init(manufacturer: "Sega", year: 2000, wikipediaTitle: "Sega_NAOMI_2",
                    controls: [coinControls],
                    notes: [LocalizedStringResource("Keep each game zipped with its MAME romset name. The NAOMI 2 BIOS (naomi2.zip) goes in a dc folder inside the BIOS folder.")]),
        .naomigd: .init(manufacturer: "Sega", year: 2001, wikipediaTitle: "Sega_NAOMI",
                    controls: [coinControls],
                    notes: [LocalizedStringResource("GD-ROM games are MAME romsets: keep each game's zip, and beside it the folder of the same name that holds its .chd. They boot from the NAOMI BIOS (naomi.zip), or NAOMI 2's (naomi2.zip) for NAOMI 2 games, in a dc folder inside the BIOS folder.")]),
        .model1: .init(manufacturer: "Sega", year: 1992, wikipediaTitle: "Sega_Model_1",
                    controls: [coinControls],
                    notes: [romsetNote, keishoNote,
                            LocalizedStringResource("Keisho runs Virtua Racing, Virtua Formula, Virtua Fighter, Star Wars Arcade and Wing War.")]),
        .model2: .init(manufacturer: "Sega", year: 1993, wikipediaTitle: "Sega_Model_2",
                    controls: [coinControls],
                    notes: [romsetNote, keishoNote,
                            LocalizedStringResource("Model 2 is demanding to emulate: the heaviest games may run slowly.")]),
        .stv: .init(manufacturer: "Sega", year: 1995, wikipediaTitle: "Sega_Titan_Video",
                    controls: [coinControls],
                    notes: [romsetNote, mameVersionNote,
                            LocalizedStringResource("Put the ST-V BIOS (stvbios.zip) in the stv folder with the games: MAME looks for it there.")]),
        .chihiro: .init(manufacturer: "Sega", year: 2002, wikipediaTitle: "Sega_Chihiro",
                    controls: [coinControls],
                    notes: [LocalizedStringResource("Games run in xemu Chihiro, a fork of xemu, as netboot images (.bin). Make them from MAME's sets (the game's zip and its .chd) with chihiro-netboot (github.com/Tovarichtch/chihiro-netboot). Games extracted for Cxbx-Reloaded don't work."),
                            LocalizedStringResource("Put MAME's chihiro.zip in BIOS/mame/bios, and mcpx_1.0.bin in the BIOS folder. ver1305.bin, the network board's firmware, is needed for OutRun 2 SP and Gundam."),
                            LocalizedStringResource("xemu Chihiro keeps its own settings, apart from xemu's. Its controls are set in its Chihiro settings.")]),
        .namco22: .init(manufacturer: "Namco", year: 1993, wikipediaTitle: "Namco_System_22",
                    controls: [coinControls],
                    notes: [romsetNote, mameVersionNote]),
        .neogeo64: .init(manufacturer: "SNK", year: 1997, wikipediaTitle: "Hyper_Neo_Geo_64",
                    controls: [coinControls],
                    notes: [romsetNote, mameVersionNote,
                            LocalizedStringResource("Put the board's BIOS (hng64.zip) in the folder with the games: MAME looks for it there."),
                            LocalizedStringResource("MAME's Hyper Neo Geo 64 is still a work in progress: the fighting games run best, the racing games may show glitches.")]),
        .zinc: .init(manufacturer: "Sony", year: 1995, wikipediaTitle: "Sony_ZN-1",
                    controls: [coinControls, sixButtonControls],
                    notes: [romsetNote, mameVersionNote,
                            LocalizedStringResource("Each maker's ZN BIOS (cpzn1.zip and cpzn2.zip for Capcom, coh1000c.zip, taitofx1.zip and the others) goes in the folder with the games: MAME looks for it there.")]),
        .namco2x6: .init(manufacturer: "Namco", year: 2001, wikipediaTitle: "Namco_System_246",
                    controls: [coinControls],
                    notes: [LocalizedStringResource("Keep each game as MAME has it: its zip (the security dongle), and beside it the folder of the same name that holds its .chd. PCSX2x6 runs them; Attic makes what it needs at launch and never changes your files."),
                            LocalizedStringResource("Put MAME's System 256 BIOS (sys256.zip, or sys246.zip) in BIOS/mame/bios."),
                            LocalizedStringResource("MAME keeps most discs in a form PCSX2x6 can't read: the first time you play one, Attic converts a copy into Config/PCSX2x6, which takes a few minutes and needs chdman (brew install rom-tools)."),
                            LocalizedStringResource("Each game's dongle becomes a memory card in Saves/namco2x6, where the game keeps its settings and records.")]),
        .gaelco: .init(manufacturer: "Gaelco", year: 1996, wikipediaTitle: "Gaelco",
                    controls: [coinControls],
                    notes: [romsetNote,
                            LocalizedStringResource("Odin runs ATV Track, Gaelco Football and Smashing Drive. For the other Gaelco games, choose MAME in the game's emulator menu: its romsets must come from the same MAME version."),
                            odinNote]),
        .hikaru: .init(manufacturer: "Sega", year: 1999, wikipediaTitle: "Sega_Hikaru",
                    controls: [coinControls],
                    notes: [romsetNote,
                            LocalizedStringResource("The shared sets hikaru.zip and mie.zip go in BIOS/mame/bios; Attic puts a copy beside the games when Odin starts one."),
                            LocalizedStringResource("Odin runs Air Trix, Brave Firefighters, Planet Harriers, NASCAR Arcade, Star Wars Racer Arcade and Cyber Troopers Virtual-On Force. The first time you play a game, calibrate its controls in its test menu (key 0, or Guide held with R3)."),
                            odinNote]),
        .model3: .init(manufacturer: "Sega", year: 1996, wikipediaTitle: "Sega_Model_3",
                    controls: [LocalizedStringResource("Select inserts a coin, Start starts the game.")],
                    notes: [LocalizedStringResource("Keep each game zipped with its MAME romset name."),
                            LocalizedStringResource("Keisho, the Model 1 and 2 emulator, also runs most Model 3 games: choose it in the system's or the game's emulator menu.")]),
        .pspminis: .init(manufacturer: "Sony", year: 2009, wikipediaTitle: "PlayStation_minis",
                    notes: [LocalizedStringResource("Small PlayStation Store games for the PSP, as .cso or .iso files. They run in PPSSPP like other PSP games.")]),
        .psp: .init(manufacturer: "Sony", year: 2004, wikipediaTitle: "PlayStation_Portable",
                    notes: [LocalizedStringResource("Use .iso or .cso dumps. Attic also installs PPSSPP's support files (fonts and data) into the BIOS folder.")]),
        .ps2: .init(manufacturer: "Sony", year: 2000, wikipediaTitle: "PlayStation_2",
                    notes: [LocalizedStringResource("PCSX2 needs a PS2 BIOS dump in the BIOS folder's pcsx2/bios folder (any region). Dumps work best as .chd or .iso.")]),
        .ps3: .init(manufacturer: "Sony", year: 2006, wikipediaTitle: "PlayStation_3",
                    controls: [LocalizedStringResource("RPCS3 uses its own controller setup. Configure it once in RPCS3 (Pads) — Attic's controller settings don't apply.")],
                    notes: [LocalizedStringResource("Install the PS3 system software once in RPCS3 (File › Install Firmware) with PS3UPDAT.PUP from Sony's website."), LocalizedStringResource("Games can be .iso files or game folders named like Game.ps3 (containing PS3_GAME).")]),
        .ps4: .init(manufacturer: "Sony", year: 2013, wikipediaTitle: "PlayStation_4",
                    controls: [LocalizedStringResource("shadPS4 uses its own controller setup — Attic's controller settings don't apply.")],
                    notes: [LocalizedStringResource("shadPS4 is still young: many games don't start or run slowly yet. Its Mac version runs through Rosetta."), LocalizedStringResource("Games are dumped game folders (with eboot.bin inside), renamed like Game.ps4. Installed .pkg files aren't supported."), LocalizedStringResource("Some games need system modules dumped from your PS4, in shadPS4's sys_modules folder (~/Library/Application Support/shadPS4).")]),
        .psvita: .init(manufacturer: "Sony", year: 2011, wikipediaTitle: "PlayStation_Vita",
                    controls: [LocalizedStringResource("Vita3K uses its own controller setup. Configure it once in Vita3K (Controls) — Attic's controller settings don't apply.")],
                    notes: [LocalizedStringResource("Install the PS Vita firmware once in Vita3K (PSVUPDAT.PUP and the font package, both from Sony's website)."), LocalizedStringResource("Install your games in Vita3K (.vpk, or .pkg with its license). With a psvita folder in your ROMs folder, Attic adds every installed game to the library by itself."), LocalizedStringResource("Each game is a .psvita file holding its title ID, such as PCSE00120.")]),
        .scummvm: .init(manufacturer: "ScummVM", year: 2001, wikipediaTitle: "ScummVM",
                    notes: [LocalizedStringResource("Each game is a folder named like Monkey Island.scummvm holding the game's files and a file of the same name (Monkey Island.scummvm) containing ScummVM's ID for it, such as monkey.")]),
        .doom: .init(manufacturer: "id Software", year: 1993, wikipediaTitle: "Doom_(1993_video_game)",
                    notes: [LocalizedStringResource("Put the game's .wad files here: doom.wad, doom2.wad, or the free freedoom1.wad. Attic installs the prboom.wad PrBoom needs.")]),
        .devilutionx: .init(manufacturer: "Blizzard North", year: 1996, wikipediaTitle: "Diablo_(video_game)",
                    notes: [LocalizedStringResource("Make a folder named diablo.game and put DIABDAT.MPQ from your Diablo CD or GOG copy in it, with Hellfire's .mpq files for Hellfire. DevilutionX runs it.")]),
        .cannonball: .init(manufacturer: "Sega", year: 1986, wikipediaTitle: "Out_Run",
                    notes: [LocalizedStringResource("Put OutRun's arcade ROMs (the files of MAME's outrun set, unzipped) in this folder with an empty file named CannonBall.game: that file is the game in the list.")]),
        .cavestory: .init(manufacturer: "Studio Pixel", year: 2004, wikipediaTitle: "Cave_Story",
                    notes: [LocalizedStringResource("Keep the free original release in its own folder, with Doukutsu.exe and its data folder: the .exe is the game in the list.")]),
        .dinothawr: .init(manufacturer: "Themaister", year: 2013, wikipediaTitle: "Libretro",
                    notes: [LocalizedStringResource("Put the game's files here, with dinothawr.game.")]),
        .ecwolf: .init(manufacturer: "id Software", year: 1992, wikipediaTitle: "Wolfenstein_3D",
                    notes: [LocalizedStringResource("Put the game's data files (.wl6, or .sod for Spear of Destiny) here with ecwolf.pk3 from ECWolf: ecwolf.pk3 is the game in the list.")]),
        .reminiscence: .init(manufacturer: "Delphine Software", year: 1992, wikipediaTitle: "Flashback_(1992_video_game)",
                    notes: [LocalizedStringResource("Put the PC version's files in a Flashback folder, with an empty file named Flashback.rem beside it: that file is the game in the list.")]),
        .doom3: .init(manufacturer: "id Software", year: 2004, wikipediaTitle: "Doom_3",
                    notes: [LocalizedStringResource("Keep the game's base folder (and d3xp for Resurrection of Evil) here, with a .boom3 file for each game that holds the path of its first pak: base/pak000.pk4, or d3xp/pak000.pk4.")]),
        .j2me: .init(manufacturer: "Sun Microsystems", year: 2002, wikipediaTitle: "Java_Platform,_Micro_Edition",
                    notes: [LocalizedStringResource("Java phone games, as .jar files. SquirrelJME runs many of them, not all.")]),
        .quake: .init(manufacturer: "id Software", year: 1996, wikipediaTitle: "Quake_(video_game)",
                    notes: [LocalizedStringResource("The game is a folder named like Quake.quake with Quake's id1 folder inside (id1/pak0.pak, and pak1.pak for the full game).")]),
        .easyrpg: .init(manufacturer: "ASCII, Enterbrain", year: 2000, wikipediaTitle: "RPG_Maker",
                    notes: [LocalizedStringResource("Each game is a .zip, or a folder named like Game.easyrpg with its RPG_RT.ldb inside.")]),
        .x68000: .init(manufacturer: "Sharp", year: 1987, wikipediaTitle: "X68000"),
        .pc88: .init(manufacturer: "NEC", year: 1981, wikipediaTitle: "PC-8800_series"),
        .pc98: .init(manufacturer: "NEC", year: 1982, wikipediaTitle: "PC-9800_series"),
        .pico8: .init(manufacturer: "Lexaloffle", year: 2015, wikipediaTitle: "Pico-8",
                    notes: [LocalizedStringResource("Carts are .p8 or .p8.png files, from the PICO-8 website (Splore) or itch.io. Retro8 runs most of them; the official PICO-8 app runs all.")]),
        .tic80: .init(manufacturer: "Nesbox", year: 2017, wikipediaTitle: "TIC-80"),
        .wasm4: .init(manufacturer: "Aduros", year: 2021, wikipediaTitle: "WebAssembly",
                    notes: [LocalizedStringResource("Games are .wasm files, from wasm4.org.")]),
        .arduboy: .init(manufacturer: "Arduboy", year: 2016, wikipediaTitle: "Arduboy",
                    notes: [LocalizedStringResource("Games are .hex files. A .arduboy download is a zip: take the .hex out of it.")]),
        .vic20: .init(manufacturer: "Commodore", year: 1980, wikipediaTitle: "Commodore_VIC-20"),
        .plus4: .init(manufacturer: "Commodore", year: 1984, wikipediaTitle: "Commodore_Plus/4"),
        .c128: .init(manufacturer: "Commodore", year: 1985, wikipediaTitle: "Commodore_128"),
        .zx81: .init(manufacturer: "Sinclair", year: 1981, wikipediaTitle: "ZX81"),
        .macintosh: .init(manufacturer: "Apple", year: 1984, wikipediaTitle: "Macintosh",
                    notes: [LocalizedStringResource("Mini vMac needs a Mac II ROM (MacII.ROM) and a system disk: games and System 6/7 go on .dsk disk images.")]),
        .xbox: .init(manufacturer: "Microsoft", year: 2001, wikipediaTitle: "Xbox_(console)",
                    controls: [LocalizedStringResource("xemu uses its own controller setup — configure it once in xemu.")],
                    notes: [LocalizedStringResource("xemu needs the Xbox boot ROM (MCPX), a flash BIOS and a hard disk image. Set them once in xemu (Settings › System)."), LocalizedStringResource("Games must be xiso-format .iso dumps.")]),
        .xbox360: .init(manufacturer: "Microsoft", year: 2005, wikipediaTitle: "Xbox_360",
                    controls: [LocalizedStringResource("macXenos uses its own controller setup: configure it once in macXenos.")],
                    notes: [LocalizedStringResource("Games run in macXenos, the Mac port of Xenia, as .iso, .xex or .zar files. No BIOS is needed. Many games run, not all: macXenos's site lists how well each one does.")]),
        .xbla: .init(manufacturer: "Microsoft", year: 2004, wikipediaTitle: "Xbox_Live_Arcade",
                    controls: [LocalizedStringResource("macXenos uses its own controller setup: configure it once in macXenos.")],
                    notes: [LocalizedStringResource("Each game is a .zar archive (or its .xex), run by macXenos, the Mac port of Xenia.")]),
        .msx: .init(manufacturer: "Microsoft, ASCII", year: 1983, wikipediaTitle: "MSX",
                    notes: [LocalizedStringResource("Attic installs blueMSX's machine and database files into the BIOS folder with the core.")]),
        .ports: .init(manufacturer: "Various", year: 1997, wikipediaTitle: "Porting",
                      notes: [LocalizedStringResource("Put Mac apps of games and source ports here (Ship of Harkinian, OpenGOAL, GZDoom, DevilutionX…), or .command scripts that start one. Attic opens them as they are, with no emulator.")]),
        .dos: .init(manufacturer: "Microsoft", year: 1981, wikipediaTitle: "MS-DOS",
                    notes: [LocalizedStringResource("Keep each game zipped (.zip or .dosz); DOSBox Pure runs it straight from the archive and asks which program to start the first time.")]),
        .wonderswan: .init(manufacturer: "Bandai", year: 1999, wikipediaTitle: "WonderSwan",
                    controls: [LocalizedStringResource("Games played vertically can be rotated in RetroArch's core options.")]),
        .wonderswancolor: .init(manufacturer: "Bandai", year: 2000, wikipediaTitle: "WonderSwan_Color",
                    controls: [LocalizedStringResource("Games played vertically can be rotated in RetroArch's core options.")]),
        .ngp: .init(manufacturer: "SNK", year: 1998, wikipediaTitle: "Neo_Geo_Pocket"),
        .ngpc: .init(manufacturer: "SNK", year: 1999, wikipediaTitle: "Neo_Geo_Pocket_Color"),
        .neogeocd: .init(manufacturer: "SNK", year: 1994, wikipediaTitle: "Neo_Geo_CD",
                    notes: [LocalizedStringResource("Use .chd or .cue/.bin dumps. The Neo Geo CD BIOS goes in a neocd folder inside the BIOS folder.")]),
        .atarist: .init(manufacturer: "Atari", year: 1985, wikipediaTitle: "Atari_ST"),
        .atari800: .init(manufacturer: "Atari", year: 1979, wikipediaTitle: "Atari_8-bit_computers"),
        .colecovision: .init(manufacturer: "Coleco", year: 1982, wikipediaTitle: "ColecoVision"),
        .intellivision: .init(manufacturer: "Mattel", year: 1979, wikipediaTitle: "Intellivision"),
        .vectrex: .init(manufacturer: "GCE", year: 1982, wikipediaTitle: "Vectrex"),
        .odyssey2: .init(manufacturer: "Magnavox, Philips", year: 1978, wikipediaTitle: "Magnavox_Odyssey_2"),
        .channelf: .init(manufacturer: "Fairchild", year: 1976, wikipediaTitle: "Fairchild_Channel_F"),
        .c64: .init(manufacturer: "Commodore", year: 1982, wikipediaTitle: "Commodore_64"),
        .amiga: .init(manufacturer: "Commodore", year: 1985, wikipediaTitle: "Amiga",
                    notes: [LocalizedStringResource("Use .adf disks, or .lha/WHDLoad packs for hard-disk installs.")]),
        .zxspectrum: .init(manufacturer: "Sinclair", year: 1982, wikipediaTitle: "ZX_Spectrum"),
        .amstradcpc: .init(manufacturer: "Amstrad", year: 1984, wikipediaTitle: "Amstrad_CPC"),
        .amigacd32: .init(manufacturer: "Commodore", year: 1993, wikipediaTitle: "Amiga_CD32",
                    notes: [discNote, LocalizedStringResource("The CD32 Kickstart (kick40060.CD32) and its extended ROM (kick40060.CD32.ext) go in the BIOS folder.")]),
        .cdtv: .init(manufacturer: "Commodore", year: 1991, wikipediaTitle: "Commodore_CDTV",
                    notes: [discNote, LocalizedStringResource("The CDTV needs Kickstart 1.3 (kick34005.A500) and its extended ROM (kick34005.CDTV) in the BIOS folder.")]),
        .gx4000: .init(manufacturer: "Amstrad", year: 1990, wikipediaTitle: "Amstrad_GX4000"),
        .megaduck: .init(manufacturer: "Welback Holdings", year: 1993, wikipediaTitle: "Mega_Duck"),
        .moto: .init(manufacturer: "Thomson", year: 1984, wikipediaTitle: "Thomson_MO5"),
        .spectravideo: .init(manufacturer: "Spectravideo", year: 1983, wikipediaTitle: "Spectravideo",
                    notes: [LocalizedStringResource("To start a cassette, type CLOAD and then RUN, or BLOAD \"CAS:\",R, depending on the game.")]),
        .supervision: .init(manufacturer: "Watara", year: 1992, wikipediaTitle: "Watara_Supervision"),
        .x1: .init(manufacturer: "Sharp", year: 1982, wikipediaTitle: "Sharp_X1",
                    notes: [LocalizedStringResource("The IPL and font ROMs (IPLROM.X1 and IPLROM.X1T) go in an xmil folder inside the BIOS folder.")]),
        .segapico: .init(manufacturer: "Sega", year: 1993, wikipediaTitle: "Sega_Pico"),
        .pet: .init(manufacturer: "Commodore", year: 1977, wikipediaTitle: "Commodore_PET"),
        .mame: .init(manufacturer: "MAME team", year: 1997, wikipediaTitle: "MAME",
                    controls: [LocalizedStringResource("Select inserts a coin, Start starts the game.")],
                    notes: [LocalizedStringResource("Keep each game zipped with its romset name. Romsets must match the MAME version of the core you use.")]),
        .fbneo: .init(manufacturer: "FinalBurn Neo team", year: 2019, wikipediaTitle: "FinalBurn_Neo",
                    controls: [LocalizedStringResource("Select inserts a coin, Start starts the game.")],
                    notes: [LocalizedStringResource("Keep each game zipped with its romset name. Romsets must match FinalBurn Neo's version (1.0.0.03).")]),
        .triforce: .init(manufacturer: "Namco, Sega, Nintendo", year: 2002, wikipediaTitle: "Triforce_(arcade_board)",
                         controls: [LocalizedStringResource("Dolphin uses its own controller setup. Configure it once in Dolphin (Controllers › Triforce) — Attic's controller settings don't apply.")],
                         notes: [LocalizedStringResource("Triforce games run in Dolphin, the GameCube and Wii emulator, which now includes Triforce support. Use .iso, .gcz or .rvz dumps."),
                                 LocalizedStringResource("A Dolphin already in your Applications folder is used as is; otherwise Attic installs the latest release from dolphin-emu.org.")]),
        .sgb: .init(manufacturer: "Nintendo", year: 1994, wikipediaTitle: "Super_Game_Boy",
                    notes: [LocalizedStringResource("Game Boy games run with the Super Game Boy's borders and colors.")]),
        .advision: .init(manufacturer: "Entex", year: 1982, wikipediaTitle: "Adventure_Vision"),
        .arcadia: .init(manufacturer: "Emerson", year: 1982, wikipediaTitle: "Arcadia_2001"),
        .astrocade: .init(manufacturer: "Bally", year: 1978, wikipediaTitle: "Bally_Astrocade"),
        .crvision: .init(manufacturer: "VTech", year: 1982, wikipediaTitle: "VTech_CreatiVision"),
        .cassettevision: .init(manufacturer: "Epoch", year: 1981, wikipediaTitle: "Cassette_Vision"),
        .scv: .init(manufacturer: "Epoch", year: 1984, wikipediaTitle: "Super_Cassette_Vision"),
        .vc4000: .init(manufacturer: "Interton", year: 1978, wikipediaTitle: "Interton_VC_4000"),
        .pv1000: .init(manufacturer: "Casio", year: 1983, wikipediaTitle: "Casio_PV-1000"),
        .supracan: .init(manufacturer: "Funtech", year: 1995, wikipediaTitle: "Super_A%27Can"),
        .vsmile: .init(manufacturer: "VTech", year: 2005, wikipediaTitle: "V.Smile"),
        .loopy: .init(manufacturer: "Casio", year: 1995, wikipediaTitle: "Casio_Loopy"),
        .uzebox: .init(manufacturer: "Uze", year: 2008, wikipediaTitle: "Uzebox"),
        .lowresnx: .init(manufacturer: "Timo Kloss", year: 2017, wikipediaTitle: "LowRes_NX"),
        .lutro: .init(manufacturer: "libretro", year: 2015, wikipediaTitle: "Lua"),
        .vircon32: .init(manufacturer: "Carra", year: 2022, wikipediaTitle: "Vircon32"),
        .gamate: .init(manufacturer: "Bit Corporation", year: 1990, wikipediaTitle: "Gamate"),
        .gamecom: .init(manufacturer: "Tiger Electronics", year: 1997, wikipediaTitle: "Game.com"),
        .gmaster: .init(manufacturer: "Hartung", year: 1990, wikipediaTitle: "Game_Master_(console)"),
        .gamepock: .init(manufacturer: "Epoch", year: 1984, wikipediaTitle: "Epoch_Game_Pocket_Computer"),
        .lcdgames: .init(manufacturer: "Various", year: 1979, wikipediaTitle: "Handheld_electronic_game",
                    notes: [LocalizedStringResource("Each game is a MAME romset, zipped with its set name, with its artwork in the same zip.")]),
        .apple2: .init(manufacturer: "Apple", year: 1977, wikipediaTitle: "Apple_II"),
        .apple2gs: .init(manufacturer: "Apple", year: 1986, wikipediaTitle: "Apple_IIGS"),
        .bbcmicro: .init(manufacturer: "Acorn Computers", year: 1981, wikipediaTitle: "BBC_Micro"),
        .electron: .init(manufacturer: "Acorn Computers", year: 1983, wikipediaTitle: "Acorn_Electron",
                    notes: [LocalizedStringResource("To start a tape, type *T. then CHAIN\"\" (or CH.\"\").")]),
        .atom: .init(manufacturer: "Acorn Computers", year: 1980, wikipediaTitle: "Acorn_Atom"),
        .archimedes: .init(manufacturer: "Acorn Computers", year: 1987, wikipediaTitle: "Acorn_Archimedes"),
        .coco: .init(manufacturer: "Tandy", year: 1980, wikipediaTitle: "TRS-80_Color_Computer"),
        .dragon32: .init(manufacturer: "Dragon Data", year: 1982, wikipediaTitle: "Dragon_32/64"),
        .ti99: .init(manufacturer: "Texas Instruments", year: 1981, wikipediaTitle: "TI-99/4A",
                    notes: [LocalizedStringResource("Cartridges must be in MAME's .rpk format.")]),
        .oricatmos: .init(manufacturer: "Tangerine Computer Systems", year: 1984, wikipediaTitle: "Oric"),
        .samcoupe: .init(manufacturer: "Miles Gordon Technology", year: 1989, wikipediaTitle: "SAM_Coupé"),
        .fm7: .init(manufacturer: "Fujitsu", year: 1982, wikipediaTitle: "FM-7"),
        .fmtowns: .init(manufacturer: "Fujitsu", year: 1989, wikipediaTitle: "FM_Towns"),
        .camplynx: .init(manufacturer: "Camputers", year: 1983, wikipediaTitle: "Camputers_Lynx"),
        .adam: .init(manufacturer: "Coleco", year: 1983, wikipediaTitle: "Coleco_Adam"),
        .bk: .init(manufacturer: "Elektronika", year: 1985, wikipediaTitle: "Electronika_BK"),
        .apfm1000: .init(manufacturer: "APF Electronics", year: 1978, wikipediaTitle: "APF_Imagination_Machine"),
        .socrates: .init(manufacturer: "VTech", year: 1988, wikipediaTitle: "VTech_Socrates"),
        .pv2000: .init(manufacturer: "Casio", year: 1983, wikipediaTitle: "Casio_PV-2000"),
        .tutor: .init(manufacturer: "Tomy", year: 1982, wikipediaTitle: "Tomy_Tutor"),
        .aquarius: .init(manufacturer: "Mattel", year: 1983, wikipediaTitle: "Mattel_Aquarius"),
        .vg5k: .init(manufacturer: "Philips", year: 1984, wikipediaTitle: "VG-5000"),
        .p2000t: .init(manufacturer: "Philips", year: 1980, wikipediaTitle: "Philips_P2000"),
        .switch: .init(manufacturer: "Nintendo", year: 2017, wikipediaTitle: "Nintendo_Switch",
                       notes: [LocalizedStringResource("Switch games run in Ryujinx. Put prod.keys (and title.keys) from your own Switch in a switch folder inside the BIOS folder; Attic copies them to Ryujinx. Install your console's firmware once from Ryujinx's Tools menu."),
                               LocalizedStringResource("Use .nsp or .xci dumps.")]),
        .gametank: .init(manufacturer: "Clyde Shaffer", year: 2020, wikipediaTitle: "WDC_65C02",
                         notes: [LocalizedStringResource("Open-source 8-bit console. Games are .gtr files; no BIOS is needed.")]),
        .playdia: .init(manufacturer: "Bandai", year: 1994, wikipediaTitle: "Playdia",
                        notes: [LocalizedStringResource("Use .cue/.bin, .iso or Redump .zip dumps (.chd is not supported yet). No BIOS is needed.")]),
        .enterprise: .init(manufacturer: "Enterprise Computers", year: 1985, wikipediaTitle: "Enterprise_(computer)"),
        .tvc: .init(manufacturer: "Videoton", year: 1986, wikipediaTitle: "Videoton_TV_Computer"),
        .commanderx16: .init(manufacturer: "The 8-Bit Guy", year: 2023, wikipediaTitle: "Commander_X16"),
        .dice: .init(manufacturer: "Various", year: 1972, wikipediaTitle: "Pong",
                     controls: [coinControls],
                     notes: [LocalizedStringResource("Emulates early 1970s discrete-logic arcade machines that had no CPU.")]),
        .vemulator: .init(manufacturer: "Sega", year: 1998, wikipediaTitle: "VMU",
                          notes: [LocalizedStringResource("Dreamcast VMU minigames as .vms or .bin files.")]),
        .gong: .init(manufacturer: "Atari", year: 1972, wikipediaTitle: "Pong"),
        .studio2: .init(manufacturer: "RCA", year: 1977, wikipediaTitle: "RCA_Studio_II"),
        .pcw: .init(manufacturer: "Amstrad", year: 1985, wikipediaTitle: "Amstrad_PCW"),
        .gp32: .init(manufacturer: "Game Park", year: 2001, wikipediaTitle: "GP32"),
        .tvgames: .init(manufacturer: "Various", year: 2000, wikipediaTitle: "Dedicated_console",
                        notes: [LocalizedStringResource("Plug-and-play TV games, kept as MAME romsets.")]),
        .laseractive: .init(manufacturer: "Pioneer", year: 1993, wikipediaTitle: "LaserActive",
                            notes: [LocalizedStringResource("LaserActive Mega-LD games run in ares as .mmi mixed-media images.")]),
        .ngage: .init(manufacturer: "Nokia", year: 2003, wikipediaTitle: "N-Gage_(device)",
                      notes: [LocalizedStringResource("Nokia N-Gage games run in EKA2L1. Install the N-Gage device firmware once in EKA2L1.")]),
        .zc210: .init(manufacturer: "Phantom Menace", year: 1999, wikipediaTitle: "Zelda_Classic",
                      notes: [LocalizedStringResource("Zelda Classic quests (.qst) run in ZQuest Classic.")]),
        .vpinball: .init(manufacturer: "Randy Davis", year: 2000, wikipediaTitle: "Visual_Pinball",
                         notes: [LocalizedStringResource("Visual Pinball X tables (.vpx) run in Visual Pinball X.")]),
        .daphne: .init(manufacturer: "Various", year: 1983, wikipediaTitle: "Dragon%27s_Lair",
                       controls: [coinControls],
                       notes: [LocalizedStringResource("Laserdisc arcade games run in DirkSimple.")]),
        .quake2: .init(manufacturer: "id Software", year: 1997, wikipediaTitle: "Quake_II",
                       notes: [LocalizedStringResource("Put baseq2/pak0.pak (and mission pack folders) here.")]),
        .quake3: .init(manufacturer: "id Software", year: 1999, wikipediaTitle: "Quake_III_Arena",
                       notes: [LocalizedStringResource("Put baseq3/pak0.pk3 here.")]),
        .eduke32: .init(manufacturer: "3D Realms", year: 1996, wikipediaTitle: "Duke_Nukem_3D",
                        notes: [LocalizedStringResource("Put DUKE3D.GRP (or another Build engine .grp file) here.")]),
        .mrboom: .init(manufacturer: "Remdy Software", year: 1999, wikipediaTitle: "Bomberman"),
        .superbroswar: .init(manufacturer: "Florian Hufsky", year: 2004, wikipediaTitle: "Super_Mario_Bros."),
        .xrick: .init(manufacturer: "Core Design", year: 1989, wikipediaTitle: "Rick_Dangerous"),
        .bennugd: .init(manufacturer: "SplinterGU", year: 2008, wikipediaTitle: "Fenix_Project"),
        .flash: .init(manufacturer: "Macromedia, Adobe", year: 1996, wikipediaTitle: "Adobe_Flash",
                      notes: [LocalizedStringResource("Flash games (.swf) run in Ruffle.")]),
        .love: .init(manufacturer: "LÖVE Development Team", year: 2008, wikipediaTitle: "L%C3%96VE_(game_framework)",
                     notes: [LocalizedStringResource("LÖVE 2D games (.love) run in the LÖVE app.")])
    ]
}

/// The general (non-system) help pages.
enum HelpTopic: String, CaseIterable, Identifiable {
    case gettingStarted, emulators, controller, cabinet, scraping

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gettingStarted: String(localized: "Getting Started")
        case .emulators: String(localized: "Emulators & BIOS")
        case .controller: String(localized: "Controller")
        case .cabinet: String(localized: "Cabinet Mode")
        case .scraping: String(localized: "Game Info & Art")
        }
    }

    var symbolName: String {
        switch self {
        case .gettingStarted: "star"
        case .emulators: "arcade.stick.console"
        case .controller: "gamecontroller"
        case .cabinet: "tv"
        case .scraping: "photo.on.rectangle.angled"
        }
    }

    /// Each section: a heading and its paragraphs.
    var sections: [(heading: String, paragraphs: [String])] {
        switch self {
        case .gettingStarted:
            [
                (String(localized: "Your ROMs folder"), [
                    String(localized: "Attic reads ROMs folders organized the way Batocera, RetroBat and ES-DE do it: one subfolder per system, named after the system (snes, megadrive, neogeo…). Each system's help page lists the folder names it recognizes."),
                    String(localized: "Add your folder in Settings › General, then choose Rescan Library. Rescan again whenever you add or remove games.")
                ]),
                (String(localized: "Names and artwork"), [
                    String(localized: "Game names, descriptions and artwork already in a gamelist.xml (from ES-DE, Batocera or RetroBat) and in a Media folder (ES-DE's downloaded_media) or a system's images and videos folders are picked up automatically. Arcade games get their real titles from FinalBurn Neo's game list."),
                    String(localized: "For anything still missing, see Game Info & Art.")
                ]),
                (String(localized: "Playing Games"), [
                    String(localized: "Double-click a game, press ⌘↩, or press the confirm button on a controller. The first time, set up emulators in Settings › Emulators — Set Up All Systems installs the recommended one for every system in your library.")
                ])
            ]
        case .emulators:
            [
                (String(localized: "The Emulation folder"), [
                    String(localized: "Everything emulation-related lives in one folder: BIOS files, saves and save states (per system), RetroArch's cores and settings, and the emulators Attic installs. Back it up or copy it to another Mac to take everything with you. Change its location in Settings › General.")
                ]),
                (String(localized: "Installing emulators"), [
                    String(localized: "Attic downloads emulators from their official sources only: RetroArch and its cores from libretro's buildbot, standalone emulators from their own release pages. Each system's page lists the recommended emulator first."),
                    String(localized: "Cores and emulators you installed yourself are detected too. Settings › Emulators also checks for core updates.")
                ]),
                (String(localized: "BIOS files"), [
                    String(localized: "Some systems need the console's BIOS. These files are copyrighted, so Attic never downloads them: dump them from hardware you own and put them in the Emulation folder's BIOS folder. Each system's page shows which files it needs and whether they're there.")
                ]),
                (String(localized: "Custom emulators"), [
                    String(localized: "Any other emulator can be added in Settings › Emulators › Custom Emulators, with its command-line arguments, then chosen per system or per game (Launch With).")
                ])
            ]
        case .controller:
            [
                (String(localized: "Layout"), [
                    String(localized: "Settings › Controller sets which button confirms: the bottom one (Xbox, PlayStation) or the right one (Nintendo, Switch). It applies to Attic, Cabinet Mode and RetroArch's menus.")
                ]),
                (String(localized: "In games"), [
                    String(localized: "By default games use buttons by position, like the console's own pad. Button mapping changes which of your controller's buttons does what in RetroArch games, for every player, and for players 1 and 2 in DuckStation and PCSX2. Select + Start quits a game in RetroArch, DuckStation, PCSX2 and Dolphin. In Dolphin, the controller you used last is player 1."),
                    String(localized: "Hold Select and press R1 to save a state, L1 to load it, Left or Right to change the slot, or R2 to fast-forward."),
                    String(localized: "Save your setup as a profile to switch back to it later; profiles are kept in the Emulation folder.")
                ]),
                (String(localized: "In the library"), [
                    String(localized: "D-pad or left stick: browse. Confirm: play. Y / Triangle: favorite. LB / RB: previous or next system. Menu / Start: Cabinet Mode.")
                ])
            ]
        case .cabinet:
            [
                (String(localized: "Couch mode"), [
                    String(localized: "Cabinet Mode is a full-screen view made for the TV and a controller. Open it with ⌘⇧B, the Cabinet Mode toolbar button, or Menu / Start on a controller; leave it with the back button."),
                    String(localized: "To always start in Cabinet Mode, turn on Open Cabinet Mode at launch in Settings › General.")
                ])
            ]
        case .scraping:
            [
                (String(localized: "Scraping"), [
                    String(localized: "Attic can fetch descriptions, release dates and artwork from ScreenScraper or TheGamesDB. ScreenScraper matches games exactly by file; TheGamesDB searches by title."),
                    String(localized: "Add credentials in Settings › ScreenScraper or TheGamesDB, then use Scrape Missing in the toolbar, or Scrape Info on a single game.")
                ])
            ]
        }
    }
}
