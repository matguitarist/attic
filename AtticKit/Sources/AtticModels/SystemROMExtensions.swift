import Foundation

/// The file types each system's games come in — what the library scanner
/// lists, so stray files in a ROM folder (readmes, saves, a calculator
/// program) don't show up as games.
///
/// Generated from ES-DE's macOS `es_systems.xml` (the same lists ES-DE
/// writes into each folder's `systeminfo.txt`), merging every ES-DE system
/// whose short name Attic maps to the system:
/// https://gitlab.com/es-de/emulationstation-de/-/blob/master/resources/systems/macos/es_systems.xml
public enum SystemROMExtensions {
    static let byCanonicalID: [CanonicalSystemID: Set<String>] = [
        .nes: ["3dsen", "7z", "fds", "nes", "unf", "unif", "zip"],
        .snes: ["7z", "bin", "bml", "bs", "bsx", "dx2", "fig", "gd3", "gd7", "mgd", "sfc", "smc", "st", "swc", "zip"],
        .genesis: ["32x", "68k", "7z", "bin", "bms", "chd", "cue", "gen", "gg", "iso", "m3u", "md", "mdx", "sg", "sgd", "smd", "sms", "zip"],
        .psx: ["7z", "bin", "cbn", "ccd", "chd", "cue", "ecm", "exe", "img", "iso", "m3u", "mdf", "mds", "minipsf", "pbp", "psexe", "psf", "toc", "z", "zip", "znx"],
        .gba: ["7z", "agb", "bin", "cgb", "dmg", "gb", "gba", "gbc", "gbx", "sgb", "zip"],
        .mastersystem: ["68k", "7z", "bin", "bms", "chd", "col", "cue", "gen", "gg", "iso", "m3u", "md", "mdx", "rom", "sg", "sgd", "smd", "sms", "zip"],
        .gamegear: ["68k", "7z", "bin", "bms", "chd", "col", "cue", "gen", "gg", "iso", "m3u", "md", "mdx", "rom", "sg", "sgd", "smd", "sms", "zip"],
        .segacd: ["68k", "7z", "bin", "bms", "chd", "cue", "gen", "gg", "iso", "m3u", "md", "mdx", "sg", "sgd", "smd", "sms", "zip"],
        .saturn: ["7z", "bin", "ccd", "chd", "cue", "iso", "m3u", "mds", "toc", "zip"],
        .dreamcast: ["7z", "cdi", "chd", "cue", "dat", "elf", "gdi", "iso", "lst", "m3u", "mdf", "mds", "zip"],
        .sega32x: ["32x", "68k", "7z", "bin", "chd", "cue", "gen", "iso", "m3u", "md", "smd", "sms", "zip"],
        .atari2600: ["7z", "a26", "bin", "rom", "zip"],
        .atari5200: ["7z", "a52", "atr", "atx", "bin", "car", "cas", "cdm", "com", "rom", "xex", "xfd", "zip"],
        .atari7800: ["7z", "a78", "bin", "zip"],
        .atarilynx: ["7z", "lnx", "lyx", "o", "zip"],
        .atarijaguar: ["7z", "abs", "bin", "cdi", "cof", "cue", "j64", "jag", "prg", "rom", "zip"],
        .pcengine: ["7z", "ccd", "chd", "cue", "img", "iso", "m3u", "pce", "rom", "sgx", "toc", "zip"],
        .pcenginecd: ["7z", "ccd", "chd", "cue", "img", "iso", "m3u", "pce", "sgx", "toc", "zip"],
        .pcfx: ["7z", "ccd", "chd", "cue", "m3u", "toc", "zip"],
        .supergrafx: ["7z", "ccd", "chd", "cue", "pce", "rom", "sgx", "zip"],
        .threedo: ["7z", "bin", "chd", "cue", "iso", "zip"],
        .cdi: ["chd", "cue", "iso", "nrg", "toc"],
        .virtualboy: ["7z", "bin", "vb", "vboy", "zip"],
        .neogeo: ["7z", "neo", "zip"],
        .cps1: ["7z", "zip"],
        .cps2: ["7z", "zip"],
        .cps3: ["7z", "zip"],
        .triforce: ["7z", "ciso", "dff", "dol", "elf", "gcm", "gcz", "iso", "json", "m3u", "rvz", "tgc", "wad", "wbfs", "wia", "zip"],
        .gb: ["7z", "bs", "cgb", "dmg", "gb", "gbc", "gbx", "sfc", "sgb", "smc", "zip"],
        .gbc: ["7z", "bs", "cgb", "dmg", "gb", "gbc", "gbx", "sfc", "sgb", "smc", "zip"],
        .n64: ["7z", "app", "bin", "d64", "n64", "ndd", "u1", "v64", "z64", "zip"],
        .nds: ["7z", "app", "bin", "dsi", "ids", "nds", "zip"],
        .n3ds: ["3ds", "3dsx", "7z", "app", "axf", "cci", "cxi", "elf", "z3dsx", "zcci", "zcxi", "zip"],
        .gamecube: ["7z", "ciso", "dff", "dol", "elf", "gcm", "gcz", "iso", "json", "m3u", "rvz", "tgc", "wad", "wbfs", "wia", "zip"],
        .wii: ["7z", "ciso", "dff", "dol", "elf", "gcm", "gcz", "iso", "json", "m3u", "rvz", "tgc", "wad", "wbfs", "wia", "zip"],
        .wiiu: ["elf", "rpx", "tmd", "wua", "wud", "wuhb", "wux"],
        .fds: ["7z", "fds", "nes", "unf", "unif", "zip"],
        .pokemini: ["7z", "min", "zip"],
        .gameandwatch: ["7z", "mgw", "zip"],
        .sg1000: ["68k", "7z", "bin", "bms", "chd", "cue", "gen", "gg", "iso", "m3u", "md", "mdx", "ri", "rom", "sc", "sg", "sgd", "smd", "sms", "zip"],
        .naomi: ["7z", "bin", "dat", "elf", "lst", "zip"],
        .atomiswave: ["7z", "bin", "dat", "elf", "lst", "zip"],
        .naomi2: ["7z", "bin", "dat", "elf", "lst", "zip"],
        .naomigd: ["7z", "bin", "dat", "elf", "lst", "zip"],
        .model1: ["7z", "zip"],
        .hikaru: ["7z", "zip"],
        .amigacd32: ["7z", "adf", "adz", "ccd", "chd", "cue", "dms", "fdi", "hdf", "hdz", "ipf", "iso", "lha", "m3u", "mds", "nrg", "rp9", "uae", "zip"],
        .cdtv: ["7z", "adf", "adz", "ccd", "chd", "cue", "dms", "fdi", "hdf", "hdz", "ipf", "iso", "lha", "m3u", "mds", "nrg", "rp9", "uae", "zip"],
        .gx4000: ["7z", "bin", "cdt", "cpr", "dsk", "kcr", "m3u", "sna", "tap", "tar", "voc", "zip"],
        .megaduck: ["7z", "bin", "duck", "zip"],
        .moto: ["7z", "fd", "k7", "m5", "m7", "rom", "sap", "zip"],
        .spectravideo: ["7z", "bin", "cas", "col", "dsk", "m3u", "mx1", "mx2", "ri", "rom", "sc", "sg", "zip"],
        .supervision: ["7z", "bin", "sv", "zip"],
        .x1: ["2d", "2hd", "7z", "88d", "cmd", "d88", "dup", "dx1", "hdm", "tap", "tfd", "xdf", "zip"],
        .segapico: ["7z", "bin", "md", "pco", "zip"],
        .pet: ["7z", "bin", "crt", "d2m", "d4m", "d64", "d6z", "d71", "d7z", "d80", "d81", "d82", "d8z", "g41", "g4z", "g64", "g6z", "gz", "m3u", "nbz", "nib", "p00", "prg", "t64", "tap", "vfl", "vsf", "x64", "x6z", "zip"],
        .model2: ["7z", "zip"],
        .stv: ["7z", "zip"],
        .gaelco: ["7z", "zip"],
        .namco2x6: ["zip"],
        .namco22: ["7z", "zip"],
        .neogeo64: ["7z", "zip"],
        .zinc: ["7z", "zip"],
        .pspminis: ["7z", "chd", "cso", "elf", "iso", "pbp", "prx", "zip", "zso"],
        .wiiware: ["wad"],
        .dsiware: ["7z", "dsi", "nds", "zip"],
        .n64dd: ["7z", "bin", "d64", "n64", "ndd", "u1", "v64", "z64", "zip"],
        .satellaview: ["7z", "bml", "bs", "fig", "sfc", "smc", "st", "swc", "zip"],
        .sufami: ["7z", "bml", "bs", "fig", "sfc", "smc", "st", "zip"],
        .model3: ["7z", "zip"],
        .psp: ["7z", "chd", "cso", "elf", "iso", "pbp", "prx", "zip", "zso"],
        .ps2: ["bin", "chd", "ciso", "cso", "dump", "elf", "gz", "img", "iso", "isz", "m3u", "mdf", "ngr", "nrg", "zso"],
        .ps3: ["app", "iso", "ps3", "ps3dir"],
        // Game folders (CUSA…, with eboot.bin) named like Game.ps4.
        .ps4: ["ps4"],
        // Vita3K plays games installed in it; a .psvita file names one by
        // its title ID (ES-DE's convention).
        .psvita: ["psvita"],
        // Mac games installed through Steam; a .steam file names one by its
        // app ID (see SteamLibrary).
        .steam: ["steam"],
        // Mac apps (Ship of Harkinian, OpenGOAL, GZDoom…) and scripts that
        // start a game, run as they are (see PortLaunch).
        .ports: ["app", "command", "sh"],
        .scummvm: ["scummvm"],
        .doom: ["gzdoom", "ipk3", "iwad", "pk3", "pwad", "uzdoom", "wad"],
        .quake: ["pak", "quake"],
        .easyrpg: ["7z", "easyrpg", "zip"],
        .x68000: ["2hd", "7z", "88d", "cmd", "d88", "dim", "dup", "hdf", "hdm", "img", "m3u", "xdf", "zip"],
        .pc88: ["d88", "m3u", "u88", "zip"],
        .pc98: ["2hd", "88d", "98d", "cmd", "cue", "d88", "d98", "dup", "fdd", "fdi", "hdd", "hdi", "hdm", "hdn", "m3u", "nhd", "tfd", "thd", "xdf", "zip"],
        .pico8: ["p8", "png"],
        .tic80: ["tic"],
        .wasm4: ["wasm"],
        .arduboy: ["7z", "hex", "zip"],
        .vic20: ["20", "40", "60", "7z", "a0", "b0", "crt", "d64", "d71", "d80", "d81", "d82", "g64", "m3u", "nib", "prg", "rom", "t64", "tap", "x64", "zip"],
        .plus4: ["7z", "crt", "d64", "d71", "d80", "d81", "d82", "g64", "m3u", "prg", "t64", "tap", "x64", "zip"],
        .c128: ["7z", "crt", "d64", "d71", "d80", "d81", "d82", "g64", "lnx", "m3u", "prg", "t64", "tap", "x64", "zip"],
        .zx81: ["7z", "p", "t81", "tzx", "zip"],
        .macintosh: ["dsk", "hvf", "img", "zip"],
        .xbox: ["iso", "xiso"],
        .msx: ["7z", "cas", "col", "di1", "di2", "dmk", "dsk", "fd1", "fd2", "m3u", "mx1", "mx2", "ogv", "ri", "rom", "sc", "sg", "wav", "xsa", "zip"],
        .dos: ["7z", "bat", "com", "conf", "cue", "dosz", "exe", "img", "iso", "zip"],
        .wonderswan: ["7z", "pc2", "ws", "zip"],
        .wonderswancolor: ["7z", "pc2", "ws", "wsc", "zip"],
        .ngp: ["7z", "ngc", "ngp", "ngpc", "npc", "zip"],
        .ngpc: ["7z", "ngc", "ngp", "ngpc", "npc", "zip"],
        .neogeocd: ["7z", "chd", "cue", "iso", "zip"],
        .atarist: ["7z", "dim", "ipf", "m3u", "msa", "st", "stx", "zip"],
        .atari800: ["7z", "a52", "atr", "atx", "bin", "car", "cas", "cdm", "com", "dsk", "rom", "xex", "xfd", "zip"],
        .colecovision: ["7z", "bin", "cas", "col", "cv", "dsk", "m3u", "mx1", "mx2", "myv", "ri", "rom", "sc", "sg", "zip"],
        .intellivision: ["7z", "bin", "int", "rom", "zip"],
        .vectrex: ["7z", "bin", "gam", "vc", "vec", "zip"],
        .odyssey2: ["7z", "bin", "zip"],
        .channelf: ["7z", "bin", "chf", "rom", "zip"],
        .c64: ["7z", "bin", "cmd", "crt", "d2m", "d4m", "d64", "d6z", "d71", "d7z", "d80", "d81", "d82", "d8z", "g41", "g4z", "g64", "g6z", "gz", "lnx", "m3u", "nbz", "nib", "p00", "prg", "t64", "tap", "vfl", "vsf", "x64", "x6z", "zip"],
        .amiga: ["7z", "adf", "adz", "ccd", "chd", "cue", "dms", "fdi", "hdf", "hdz", "ipf", "iso", "lha", "m3u", "mds", "nrg", "rp9", "uae", "zip"],
        .zxspectrum: ["7z", "dsk", "gz", "img", "mgt", "rzx", "scl", "sh", "sna", "szx", "tap", "trd", "tzx", "udi", "z80", "zip"],
        .amstradcpc: ["7z", "cdt", "cpr", "dsk", "kcr", "m3u", "sna", "tap", "tar", "voc", "zip"],
        .mame: ["7z", "acgame", "app", "arcadedef", "cmd", "neo", "sh", "zip"],
        .fbneo: ["7z", "iso", "zip"],
        .sgb: ["7z", "gb", "gbc", "sgb", "zip"],
        .advision: ["7z", "bin", "zip"],
        .arcadia: ["7z", "bin", "zip"],
        .astrocade: ["7z", "bin", "zip"],
        .crvision: ["7z", "bin", "rom", "zip"],
        .cassettevision: ["7z", "bin", "zip"],
        .scv: ["0", "7z", "bin", "cart", "rom", "zip"],
        .vc4000: ["7z", "bin", "rom", "zip"],
        .pv1000: ["7z", "bin", "zip"],
        .supracan: ["7z", "bin", "zip"],
        .vsmile: ["7z", "bin", "u1", "u3", "zip"],
        .loopy: ["7z", "bin", "ic1", "zip"],
        .uzebox: ["7z", "uze", "zip"],
        .lowresnx: ["nx"],
        .lutro: ["7z", "lua", "lutro", "zip"],
        .vircon32: ["v32", "zip"],
        .gamate: ["7z", "bin", "zip"],
        .gamecom: ["7z", "bin", "tgc", "zip"],
        .gmaster: ["7z", "bin", "zip"],
        .gamepock: ["7z", "bin", "zip"],
        .lcdgames: ["7z", "zip"],
        .apple2: ["7z", "do", "dsk", "nib", "po", "woz", "zip"],
        .apple2gs: ["2mg", "7z", "do", "dsk", "nib", "po", "woz", "zip"],
        .bbcmicro: ["7z", "csw", "dsd", "ssd", "uef", "zip"],
        .electron: ["7z", "csw", "uef", "zip"],
        .atom: ["40t", "7z", "atm", "csw", "dsk", "tap", "uef", "zip"],
        .archimedes: ["7z", "adf", "apd", "hfe", "zip"],
        .coco: ["7z", "cas", "ccc", "dmk", "dsk", "jvc", "os9", "rom", "vdk", "wav", "zip"],
        .dragon32: ["7z", "cas", "ccc", "dmk", "dsk", "jvc", "os9", "rom", "vdk", "wav", "zip"],
        .ti99: ["7z", "rpk", "zip"],
        .oricatmos: ["7z", "dsk", "tap", "zip"],
        .samcoupe: ["7z", "dsk", "mgt", "sad", "sbt", "zip"],
        .fm7: ["7z", "d77", "d88", "t77", "wav", "zip"],
        .fmtowns: ["chd", "cue", "d77", "d88", "iso", "m3u", "xdf", "zip"],
        .camplynx: ["7z", "bin", "tap", "zip"],
        .adam: ["7z", "bin", "col", "ddp", "dsk", "rom", "zip"],
        .bk: ["7z", "bin", "zip"],
        .apfm1000: ["7z", "bin", "zip"],
        .socrates: ["7z", "bin", "zip"],
        .pv2000: ["7z", "bin", "zip"],
        .tutor: ["7z", "bin", "wav", "zip"],
        .aquarius: ["7z", "bin", "caq", "rom", "zip"],
        .vg5k: ["7z", "k7", "wav", "zip"],
        .p2000t: ["cas", "zip"],
        // Engine ports: the file their core is given (see GamePorts).
        .cannonball: ["game"],
        .cavestory: ["exe"],
        .dinothawr: ["game"],
        .ecwolf: ["pk3"],
        .reminiscence: ["rem"],
        .doom3: ["boom3"],
        .j2me: ["jar"],
        .xbox360: ["iso", "xex", "zar"],
        .xbla: ["iso", "xex", "zar"],
        // Netboot images made with chihiro-netboot.
        .chihiro: ["bin"],
        // A folder of the game's MPQ files.
        .devilutionx: ["game"],
        .switch: ["kip", "nca", "nro", "nso", "nsp", "xci"],
        // Added from Batocera v44 and RetroBat v8.4.
        .gametank: ["gtr", "zip"],
        .playdia: ["bin", "cue", "img", "iso", "zip"],
        .enterprise: ["128", "bas", "com", "dsk", "dtf", "img", "tap", "trn", "vhd", "zip"],
        .tvc: ["cas", "dsk", "img", "tvcwav", "zip"],
        .commanderx16: ["prg", "zip"],
        .dice: ["dmy", "zip"],
        .vemulator: ["bin", "vms", "zip"],
        .gong: ["gong", "zip"],
        .studio2: ["7z", "bin", "st2", "zip"],
        .pcw: ["7z", "dsk", "zip"],
        .gp32: ["7z", "smc", "zip"],
        .tvgames: ["7z", "zip"],
        .laseractive: ["mmi"],
        .ngage: ["ngage", "symbian", "zip"],
        .zc210: ["qst", "zip"],
        .vpinball: ["7z", "vpx", "zip"],
        .daphne: ["7z", "daphne", "ogv", "zip"],
        .quake2: ["pak", "quake2"],
        .quake3: ["pk3", "quake3"],
        .eduke32: ["dat", "grp", "ssi"],
        .mrboom: ["game", "mrboom"],
        .superbroswar: ["sbw", "zip"],
        .xrick: ["zip"],
        .bennugd: ["dcb", "zip"],
        .flash: ["swf"],
        .love: ["7z", "love", "lua", "zip"]
    ]

    /// Lowercased extensions without the dot; `nil` for a system with no
    /// list, whose folders are taken as they are.
    public static func extensions(for systemID: CanonicalSystemID) -> Set<String>? {
        byCanonicalID[systemID.baseSystem]
    }

    /// Folders that are games themselves (`Game.ps3`, `Monkey Island.scummvm`),
    /// the way Batocera and ES-DE store those systems' games.
    public static let gameFolderExtensions: Set<String> = ["ps3", "ps4", "scummvm", "quake", "easyrpg", "app", "game"]

    /// The file inside a game folder that a core is given: one named like
    /// the folder (ScummVM's hook file), Quake's id1/pak0.pak, or an RPG
    /// Maker game's RPG_RT.ldb; else the folder itself (PS3).
    public static func launchFile(forGameFolder folder: URL) -> URL {
        let candidates = [folder.lastPathComponent, "id1/pak0.pak", "RPG_RT.ldb"].map { folder.appending(path: $0) }
        return candidates.first { FileManager.default.fileExists(atPath: $0.path) } ?? folder
    }

    /// Whether a file (or `.ps3`/`.ps4`-style game folder) at this path, relative
    /// to the system folder, is one of the system's games.
    public static func accepts(_ romRelativePath: String, for systemID: CanonicalSystemID) -> Bool {
        guard let extensions = byCanonicalID[systemID.baseSystem] else { return true }
        let ext = (romRelativePath as NSString).pathExtension.lowercased()
        return extensions.contains(ext)
    }
}
