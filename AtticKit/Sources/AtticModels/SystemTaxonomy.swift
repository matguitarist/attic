/// The library convention a given system folder was scanned from. Recorded
/// per system (not globally) since a single ROMs root can mix conventions.
public enum LibraryFormat: String, Sendable, Codable, CaseIterable {
    case batocera
    case esde
}

/// What kind of machine a system is — groups the sidebar and Cabinet Mode.
/// Declaration order is display order.
public enum SystemCategory: String, Sendable, Hashable, CaseIterable {
    case console
    case handheld
    case arcade
    case computer
}

/// One MVP system's identity across the three vocabularies that need to be
/// reconciled: Batocera/RetroBat's folder short-name, ES-DE's folder
/// short-name, and RetroArch core `.info` files' `systemid` field.
public struct SystemDefinition: Sendable, Hashable {
    public let canonicalID: CanonicalSystemID
    public let displayName: String
    public let batoceraShortName: String
    public let esdeShortName: String
    /// RetroArch core `.info` `systemid` values known to map to this system.
    /// Confirmed against real installed cores' `.info` files (nestopia,
    /// snes9x, genesis_plus_gx, mednafen_psx/swanstation, mgba) in Phase 5;
    /// the first entry is the confirmed value, later entries are defensive
    /// fallback aliases in case a different installed core disagrees.
    public let retroArchSystemIDs: [String]
    public let category: SystemCategory
    /// More ROM folder names that mean this system (e.g. msx2, amiga1200,
    /// videopac), as Batocera, RetroBat and ES-DE variously name them.
    public let otherShortNames: [String]

    public init(
        canonicalID: CanonicalSystemID,
        displayName: String,
        batoceraShortName: String,
        esdeShortName: String,
        retroArchSystemIDs: [String],
        category: SystemCategory = .console,
        otherShortNames: [String] = []
    ) {
        self.canonicalID = canonicalID
        self.displayName = displayName
        self.batoceraShortName = batoceraShortName
        self.esdeShortName = esdeShortName
        self.retroArchSystemIDs = retroArchSystemIDs
        self.category = category
        self.otherShortNames = otherShortNames
    }

    /// Every ROM folder name recognized for this system, most common first.
    public var allShortNames: [String] {
        ([batoceraShortName, esdeShortName] + otherShortNames)
            .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
    }
}

/// Canonical system table, and lookup functions from each format-specific
/// vocabulary to a `SystemDefinition`.
public enum SystemTaxonomy {
    /// The original 5 MVP systems' `retroArchSystemIDs` were confirmed
    /// against real installed cores' `.info` files (Phase 5). Systems added
    /// afterward use well-known libretro core `systemid` conventions
    /// instead, since there was no matching real install to verify
    /// against — lower-stakes than it sounds, since this field only drives
    /// auto-suggesting a default core in Settings, not folder
    /// detection/scraping, which key off `batoceraShortName`/`esdeShortName`
    /// and `CanonicalSystemID` instead.
    public static let allSystems: [SystemDefinition] = systems + ROMHacks.definitions(basedOn: systems)

    private static let systems: [SystemDefinition] = [
        SystemDefinition(
            canonicalID: .nes,
            displayName: "Nintendo Entertainment System",
            batoceraShortName: "nes",
            esdeShortName: "nes",
            retroArchSystemIDs: ["nes"]
        ),
        SystemDefinition(
            canonicalID: .snes,
            displayName: "Super Nintendo Entertainment System",
            batoceraShortName: "snes",
            esdeShortName: "snes",
            retroArchSystemIDs: ["super_nes", "snes"],
            otherShortNames: ["snes-msu1", "snes-msu"]
        ),
        SystemDefinition(
            canonicalID: .satellaview,
            displayName: "Nintendo Satellaview",
            batoceraShortName: "satellaview",
            esdeShortName: "satellaview",
            retroArchSystemIDs: ["satellaview"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .sufami,
            displayName: "Bandai SuFami Turbo",
            batoceraShortName: "sufami",
            esdeShortName: "sufami",
            retroArchSystemIDs: ["sufami"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .genesis,
            displayName: "Sega Genesis / Mega Drive",
            batoceraShortName: "megadrive",
            esdeShortName: "genesis",
            retroArchSystemIDs: ["mega_drive", "megadrive", "genesis"],
            otherShortNames: ["megadrive-msu", "msu-md"]
        ),
        SystemDefinition(
            canonicalID: .psx,
            displayName: "Sony PlayStation",
            batoceraShortName: "psx",
            esdeShortName: "psx",
            retroArchSystemIDs: ["playstation", "psx"]
        ),
        SystemDefinition(
            canonicalID: .gba,
            displayName: "Game Boy Advance",
            batoceraShortName: "gba",
            esdeShortName: "gba",
            retroArchSystemIDs: ["game_boy_advance", "gba"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .mastersystem,
            displayName: "Sega Master System",
            batoceraShortName: "mastersystem",
            esdeShortName: "mastersystem",
            retroArchSystemIDs: ["master_system", "sega_master_system"]
        ),
        SystemDefinition(
            canonicalID: .gamegear,
            displayName: "Sega Game Gear",
            batoceraShortName: "gamegear",
            esdeShortName: "gamegear",
            retroArchSystemIDs: ["game_gear", "sega_game_gear"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .segacd,
            displayName: "Sega CD",
            batoceraShortName: "megacd",
            esdeShortName: "segacd",
            retroArchSystemIDs: ["sega_cd", "mega_cd", "megacd"]
        ),
        SystemDefinition(
            canonicalID: .saturn,
            displayName: "Sega Saturn",
            batoceraShortName: "saturn",
            esdeShortName: "saturn",
            retroArchSystemIDs: ["saturn", "sega_saturn"]
        ),
        SystemDefinition(
            canonicalID: .dreamcast,
            displayName: "Sega Dreamcast",
            batoceraShortName: "dreamcast",
            esdeShortName: "dreamcast",
            retroArchSystemIDs: ["dreamcast", "sega_dreamcast"]
        ),
        SystemDefinition(
            canonicalID: .sega32x,
            displayName: "Sega 32X",
            batoceraShortName: "sega32x",
            esdeShortName: "sega32x",
            retroArchSystemIDs: ["sega_32x", "32x"]
        ),
        SystemDefinition(
            canonicalID: .atari2600,
            displayName: "Atari 2600",
            batoceraShortName: "atari2600",
            esdeShortName: "atari2600",
            retroArchSystemIDs: ["atari_2600", "atari2600"]
        ),
        SystemDefinition(
            canonicalID: .atari5200,
            displayName: "Atari 5200",
            batoceraShortName: "atari5200",
            esdeShortName: "atari5200",
            retroArchSystemIDs: ["atari_5200", "atari5200"]
        ),
        SystemDefinition(
            canonicalID: .atari7800,
            displayName: "Atari 7800",
            batoceraShortName: "atari7800",
            esdeShortName: "atari7800",
            retroArchSystemIDs: ["atari_7800", "atari7800"]
        ),
        SystemDefinition(
            canonicalID: .atarilynx,
            displayName: "Atari Lynx",
            batoceraShortName: "lynx",
            esdeShortName: "atarilynx",
            retroArchSystemIDs: ["atari_lynx", "lynx"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .atarijaguar,
            displayName: "Atari Jaguar",
            batoceraShortName: "jaguar",
            esdeShortName: "atarijaguar",
            retroArchSystemIDs: ["atari_jaguar", "jaguar"]
        ),
        SystemDefinition(
            canonicalID: .pcengine,
            displayName: "NEC TurboGrafx-16",
            batoceraShortName: "pcengine",
            // Confirmed directly against a real ES-DE library ("tg16" — not
            // "turbografx16", which some ES-DE forks/docs use instead).
            esdeShortName: "tg16",
            retroArchSystemIDs: ["pc_engine", "turbografx_16", "pce"]
        ),
        SystemDefinition(
            canonicalID: .pcenginecd,
            displayName: "NEC TurboGrafx-CD",
            batoceraShortName: "pcenginecd",
            esdeShortName: "turbografxcd",
            retroArchSystemIDs: ["pc_engine_cd", "turbografx_16_cd", "pce_cd"],
            // RetroBat's TurboGrafx-CD folder.
            otherShortNames: ["tgcd"]
        ),
        SystemDefinition(
            canonicalID: .pcfx,
            displayName: "NEC PC-FX",
            batoceraShortName: "pcfx",
            esdeShortName: "pcfx",
            retroArchSystemIDs: ["pc_fx", "pcfx"]
        ),
        SystemDefinition(
            canonicalID: .supergrafx,
            displayName: "NEC SuperGrafx",
            batoceraShortName: "supergrafx",
            esdeShortName: "supergrafx",
            retroArchSystemIDs: ["pc_engine_supergrafx", "supergrafx", "sgx"]
        ),
        SystemDefinition(
            canonicalID: .threedo,
            displayName: "3DO",
            batoceraShortName: "3do",
            esdeShortName: "3do",
            retroArchSystemIDs: ["3do", "panasonic_3do"]
        ),
        SystemDefinition(
            canonicalID: .cdi,
            displayName: "Philips CD-i",
            batoceraShortName: "cdi",
            esdeShortName: "cdimono1",
            retroArchSystemIDs: ["cd_i", "cdi", "philips_cd_i"]
        ),
        SystemDefinition(
            canonicalID: .virtualboy,
            displayName: "Nintendo Virtual Boy",
            batoceraShortName: "virtualboy",
            esdeShortName: "virtualboy",
            retroArchSystemIDs: ["virtual_boy", "virtualboy"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .neogeo,
            displayName: "SNK Neo Geo",
            batoceraShortName: "neogeo",
            esdeShortName: "neogeo",
            retroArchSystemIDs: ["neogeo", "neo_geo"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .cps1,
            displayName: "Capcom CPS-1",
            batoceraShortName: "cps1",
            esdeShortName: "cps1",
            retroArchSystemIDs: [],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .cps2,
            displayName: "Capcom CPS-2",
            batoceraShortName: "cps2",
            esdeShortName: "cps2",
            retroArchSystemIDs: [],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .cps3,
            displayName: "Capcom CPS-3",
            batoceraShortName: "cps3",
            esdeShortName: "cps3",
            retroArchSystemIDs: [],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .triforce,
            displayName: "Triforce",
            batoceraShortName: "triforce",
            esdeShortName: "triforce",
            retroArchSystemIDs: [],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .gb,
            displayName: "Nintendo Game Boy",
            batoceraShortName: "gb",
            esdeShortName: "gb",
            retroArchSystemIDs: ["game_boy", "gb"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .gbc,
            displayName: "Nintendo Game Boy Color",
            batoceraShortName: "gbc",
            esdeShortName: "gbc",
            retroArchSystemIDs: ["game_boy_color", "gbc"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .n64,
            displayName: "Nintendo 64",
            batoceraShortName: "n64",
            esdeShortName: "n64",
            retroArchSystemIDs: ["nintendo_64", "n64"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .n64dd,
            displayName: "Nintendo 64DD",
            batoceraShortName: "n64dd",
            esdeShortName: "n64dd",
            retroArchSystemIDs: ["n64dd"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .nds,
            displayName: "Nintendo DS",
            batoceraShortName: "nds",
            esdeShortName: "nds",
            retroArchSystemIDs: ["nds", "nintendo_ds"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .dsiware,
            displayName: "Nintendo DSiWare",
            batoceraShortName: "dsiware",
            esdeShortName: "dsiware",
            retroArchSystemIDs: ["dsiware"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .n3ds,
            displayName: "Nintendo 3DS",
            batoceraShortName: "3ds",
            esdeShortName: "n3ds",
            retroArchSystemIDs: ["3ds", "nintendo_3ds"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .gamecube,
            displayName: "Nintendo GameCube",
            batoceraShortName: "gamecube",
            esdeShortName: "gc",
            retroArchSystemIDs: ["gamecube"],
            category: .console, otherShortNames: ["ngc"]
        ),
        SystemDefinition(
            canonicalID: .wii,
            displayName: "Nintendo Wii",
            batoceraShortName: "wii",
            esdeShortName: "wii",
            retroArchSystemIDs: ["wii"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .wiiware,
            displayName: "Nintendo WiiWare",
            batoceraShortName: "wiiware",
            esdeShortName: "wiiware",
            retroArchSystemIDs: ["wiiware"]
        ),
        SystemDefinition(
            canonicalID: .wiiu,
            displayName: "Nintendo Wii U",
            batoceraShortName: "wiiu",
            esdeShortName: "wiiu",
            retroArchSystemIDs: ["wiiu"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .fds,
            displayName: "Famicom Disk System",
            batoceraShortName: "fds",
            esdeShortName: "fds",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .pokemini,
            displayName: "Pokémon Mini",
            batoceraShortName: "pokemini",
            esdeShortName: "pokemini",
            retroArchSystemIDs: ["pokemon_mini"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .gameandwatch,
            displayName: "Game & Watch",
            batoceraShortName: "gameandwatch",
            esdeShortName: "gameandwatch",
            retroArchSystemIDs: ["handheld_electronic", "game_and_watch"],
            category: .handheld, otherShortNames: ["gw"]
        ),
        SystemDefinition(
            canonicalID: .sg1000,
            displayName: "Sega SG-1000",
            batoceraShortName: "sg1000",
            esdeShortName: "sg-1000",
            retroArchSystemIDs: ["sg_1000", "sg1000"],
            category: .console, otherShortNames: ["sc3000", "multivision"]
        ),
        SystemDefinition(
            canonicalID: .naomi,
            displayName: "Sega NAOMI",
            batoceraShortName: "naomi",
            esdeShortName: "naomi",
            retroArchSystemIDs: ["naomi"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .naomigd,
            displayName: "Sega NAOMI GD-ROM",
            batoceraShortName: "naomigd",
            esdeShortName: "naomigd",
            retroArchSystemIDs: ["naomigd"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .atomiswave,
            displayName: "Sammy Atomiswave",
            batoceraShortName: "atomiswave",
            esdeShortName: "atomiswave",
            retroArchSystemIDs: ["atomiswave"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .naomi2,
            displayName: "Sega NAOMI 2",
            batoceraShortName: "naomi2",
            esdeShortName: "naomi2",
            retroArchSystemIDs: ["naomi2"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .model1,
            displayName: "Sega Model 1",
            batoceraShortName: "model1",
            // ES-DE has no Model 1 system; the same name, should it get one.
            esdeShortName: "model1",
            retroArchSystemIDs: ["model1"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .model2,
            displayName: "Sega Model 2",
            batoceraShortName: "model2",
            esdeShortName: "model2",
            retroArchSystemIDs: ["model2"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .hikaru,
            displayName: "Sega Hikaru",
            batoceraShortName: "hikaru",
            // ES-DE has no Hikaru system; the same name, should it get one.
            esdeShortName: "hikaru",
            retroArchSystemIDs: ["hikaru"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .stv,
            displayName: "Sega ST-V",
            batoceraShortName: "stv",
            esdeShortName: "stv",
            retroArchSystemIDs: ["stv"],
            category: .arcade, otherShortNames: ["segastv"]
        ),
        SystemDefinition(
            canonicalID: .namco2x6,
            displayName: "Namco System 246/256",
            batoceraShortName: "namco2x6",
            esdeShortName: "namco2x6",
            retroArchSystemIDs: ["namco2x6"],
            category: .arcade, otherShortNames: ["namco246", "namco256", "sys246", "sys256"]
        ),
        SystemDefinition(
            canonicalID: .chihiro,
            displayName: "Sega Chihiro",
            batoceraShortName: "chihiro",
            esdeShortName: "chihiro",
            retroArchSystemIDs: [],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .namco22,
            displayName: "Namco System 22",
            batoceraShortName: "namco22",
            esdeShortName: "namco22",
            retroArchSystemIDs: ["namco22"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .neogeo64,
            displayName: "Hyper Neo Geo 64",
            batoceraShortName: "neogeo64",
            esdeShortName: "neogeo64",
            retroArchSystemIDs: ["hng64"],
            category: .arcade, otherShortNames: ["hng64", "hyperneogeo64"]
        ),
        SystemDefinition(
            canonicalID: .zinc,
            displayName: "Sony ZN-1 / ZN-2",
            batoceraShortName: "zinc",
            esdeShortName: "zinc",
            retroArchSystemIDs: ["zinc"],
            category: .arcade, otherShortNames: ["sonyzn", "psxarcade", "zn1", "zn2"]
        ),
        SystemDefinition(
            canonicalID: .gaelco,
            displayName: "Gaelco",
            batoceraShortName: "gaelco",
            // ES-DE has no Gaelco system; the same name, should it get one.
            esdeShortName: "gaelco",
            retroArchSystemIDs: ["gaelco"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .model3,
            displayName: "Sega Model 3",
            batoceraShortName: "model3",
            esdeShortName: "model3",
            retroArchSystemIDs: ["model3"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .psp,
            displayName: "Sony PlayStation Portable",
            batoceraShortName: "psp",
            esdeShortName: "psp",
            retroArchSystemIDs: ["playstation_portable", "psp"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .pspminis,
            displayName: "PSP Minis",
            batoceraShortName: "pspminis",
            esdeShortName: "pspminis",
            retroArchSystemIDs: ["psp_minis"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .ps2,
            displayName: "Sony PlayStation 2",
            batoceraShortName: "ps2",
            esdeShortName: "ps2",
            retroArchSystemIDs: ["playstation2", "ps2"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .ps3,
            displayName: "Sony PlayStation 3",
            batoceraShortName: "ps3",
            esdeShortName: "ps3",
            retroArchSystemIDs: ["playstation3", "ps3"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .ps4,
            displayName: "Sony PlayStation 4",
            batoceraShortName: "ps4",
            esdeShortName: "ps4",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .psvita,
            displayName: "Sony PlayStation Vita",
            batoceraShortName: "psvita",
            esdeShortName: "psvita",
            retroArchSystemIDs: [],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .xbox,
            displayName: "Microsoft Xbox",
            batoceraShortName: "xbox",
            esdeShortName: "xbox",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .xbox360,
            displayName: "Microsoft Xbox 360",
            batoceraShortName: "xbox360",
            esdeShortName: "xbox360",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .xbla,
            displayName: "Xbox Live Arcade",
            batoceraShortName: "xbla",
            esdeShortName: "xbla",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .msx,
            displayName: "MSX",
            batoceraShortName: "msx1",
            esdeShortName: "msx",
            retroArchSystemIDs: ["msx"],
            category: .computer, otherShortNames: ["msx2", "msx2+", "msxturbor", "msx1", "msx2plus"]
        ),
        SystemDefinition(
            canonicalID: .dos,
            displayName: "MS-DOS",
            batoceraShortName: "dos",
            esdeShortName: "dos",
            retroArchSystemIDs: ["dos"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .wonderswan,
            displayName: "Bandai WonderSwan",
            batoceraShortName: "wswan",
            esdeShortName: "wonderswan",
            retroArchSystemIDs: ["wonderswan"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .wonderswancolor,
            displayName: "Bandai WonderSwan Color",
            batoceraShortName: "wswanc",
            esdeShortName: "wonderswancolor",
            retroArchSystemIDs: ["wonderswan_color"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .ngp,
            displayName: "SNK Neo Geo Pocket",
            batoceraShortName: "ngp",
            esdeShortName: "ngp",
            retroArchSystemIDs: ["neo_geo_pocket"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .ngpc,
            displayName: "SNK Neo Geo Pocket Color",
            batoceraShortName: "ngpc",
            esdeShortName: "ngpc",
            retroArchSystemIDs: ["neo_geo_pocket_color"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .neogeocd,
            displayName: "SNK Neo Geo CD",
            batoceraShortName: "neogeocd",
            esdeShortName: "neogeocd",
            retroArchSystemIDs: ["neo_geo_cd"],
            category: .console, otherShortNames: ["neogeocdjp"]
        ),
        SystemDefinition(
            canonicalID: .atarist,
            displayName: "Atari ST",
            batoceraShortName: "atarist",
            esdeShortName: "atarist",
            retroArchSystemIDs: ["atari_st"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .atari800,
            displayName: "Atari 8-bit",
            batoceraShortName: "atari800",
            esdeShortName: "atari800",
            retroArchSystemIDs: ["atari_8bit", "atari800"],
            category: .computer, otherShortNames: ["atarixe", "xegs"]
        ),
        SystemDefinition(
            canonicalID: .colecovision,
            displayName: "ColecoVision",
            batoceraShortName: "colecovision",
            esdeShortName: "colecovision",
            retroArchSystemIDs: ["colecovision"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .intellivision,
            displayName: "Mattel Intellivision",
            batoceraShortName: "intellivision",
            esdeShortName: "intellivision",
            retroArchSystemIDs: ["intellivision"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .vectrex,
            displayName: "Vectrex",
            batoceraShortName: "vectrex",
            esdeShortName: "vectrex",
            retroArchSystemIDs: ["vectrex"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .odyssey2,
            displayName: "Magnavox Odyssey²",
            batoceraShortName: "o2em",
            esdeShortName: "odyssey2",
            retroArchSystemIDs: ["odyssey2"],
            category: .console, otherShortNames: ["videopac", "videopacplus"]
        ),
        SystemDefinition(
            canonicalID: .channelf,
            displayName: "Fairchild Channel F",
            batoceraShortName: "channelf",
            esdeShortName: "channelf",
            retroArchSystemIDs: ["channel_f"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .c64,
            displayName: "Commodore 64",
            batoceraShortName: "c64",
            esdeShortName: "c64",
            retroArchSystemIDs: ["commodore_c64", "c64"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .amiga,
            displayName: "Commodore Amiga",
            batoceraShortName: "amiga500",
            esdeShortName: "amiga",
            retroArchSystemIDs: ["commodore_amiga", "amiga"],
            category: .computer, otherShortNames: ["amiga600", "amiga1200", "amiga4000"]
        ),
        SystemDefinition(
            canonicalID: .zxspectrum,
            displayName: "ZX Spectrum",
            batoceraShortName: "zxspectrum",
            esdeShortName: "zxspectrum",
            retroArchSystemIDs: ["zx_spectrum"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .amstradcpc,
            displayName: "Amstrad CPC",
            batoceraShortName: "amstradcpc",
            esdeShortName: "amstradcpc",
            retroArchSystemIDs: ["cpc", "amstrad_cpc"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .amigacd32,
            displayName: "Commodore Amiga CD32",
            batoceraShortName: "amigacd32",
            esdeShortName: "amigacd32",
            retroArchSystemIDs: ["amiga_cd32"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .cdtv,
            displayName: "Commodore CDTV",
            batoceraShortName: "amigacdtv",
            esdeShortName: "cdtv",
            retroArchSystemIDs: ["commodore_cdtv"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .gx4000,
            displayName: "Amstrad GX4000",
            batoceraShortName: "gx4000",
            esdeShortName: "gx4000",
            retroArchSystemIDs: ["amstrad_gx4000"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .megaduck,
            displayName: "Mega Duck",
            batoceraShortName: "megaduck",
            esdeShortName: "megaduck",
            retroArchSystemIDs: ["mega_duck"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .moto,
            displayName: "Thomson MO/TO",
            batoceraShortName: "thomson",
            esdeShortName: "moto",
            retroArchSystemIDs: ["thomson_moto"],
            category: .computer, otherShortNames: ["to8"]
        ),
        SystemDefinition(
            canonicalID: .spectravideo,
            displayName: "Spectravideo",
            batoceraShortName: "spectravideo",
            esdeShortName: "spectravideo",
            retroArchSystemIDs: ["spectravideo"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .supervision,
            displayName: "Watara Supervision",
            batoceraShortName: "supervision",
            esdeShortName: "supervision",
            retroArchSystemIDs: ["supervision"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .x1,
            displayName: "Sharp X1",
            batoceraShortName: "x1",
            esdeShortName: "x1",
            retroArchSystemIDs: ["sharp_x1"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .segapico,
            displayName: "Sega Pico",
            batoceraShortName: "pico",
            esdeShortName: "segapico",
            retroArchSystemIDs: ["sega_pico"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .pet,
            displayName: "Commodore PET",
            batoceraShortName: "pet",
            // ES-DE has no Commodore PET system; the same name, should it get one.
            esdeShortName: "pet",
            retroArchSystemIDs: ["commodore_pet"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .scummvm,
            displayName: "ScummVM",
            batoceraShortName: "scummvm",
            esdeShortName: "scummvm",
            retroArchSystemIDs: ["scummvm"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .doom,
            displayName: "DOOM",
            batoceraShortName: "prboom",
            esdeShortName: "doom",
            retroArchSystemIDs: ["doom", "prboom", "uzdoom"],
            category: .computer, otherShortNames: ["prboom", "uzdoom", "gzdoom"]
        ),
        SystemDefinition(
            canonicalID: .quake,
            displayName: "Quake",
            batoceraShortName: "tyrquake",
            esdeShortName: "quake",
            retroArchSystemIDs: ["quake_1", "quake", "tyrquake"],
            category: .computer, otherShortNames: ["tyrquake"]
        ),
        SystemDefinition(
            canonicalID: .cannonball,
            displayName: "Cannonball",
            batoceraShortName: "cannonball",
            esdeShortName: "cannonball",
            retroArchSystemIDs: ["cannonball"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .cavestory,
            displayName: "Cave Story",
            batoceraShortName: "cavestory",
            esdeShortName: "cavestory",
            retroArchSystemIDs: ["cave_story"],
            category: .computer, otherShortNames: ["nxengine"]
        ),
        SystemDefinition(
            canonicalID: .dinothawr,
            displayName: "Dinothawr",
            batoceraShortName: "dinothawr",
            esdeShortName: "dinothawr",
            retroArchSystemIDs: ["dinothawr"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .ecwolf,
            displayName: "Wolfenstein 3D",
            batoceraShortName: "ecwolf",
            esdeShortName: "ecwolf",
            retroArchSystemIDs: ["wolfenstein_3d", "ecwolf"],
            category: .computer, otherShortNames: ["wolf3d"]
        ),
        SystemDefinition(
            canonicalID: .reminiscence,
            displayName: "Flashback",
            batoceraShortName: "reminiscence",
            esdeShortName: "reminiscence",
            retroArchSystemIDs: ["flashback", "reminiscence"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .doom3,
            displayName: "DOOM 3",
            batoceraShortName: "doom3",
            esdeShortName: "doom3",
            retroArchSystemIDs: ["doom_3", "boom3"],
            category: .computer, otherShortNames: ["boom3"]
        ),
        SystemDefinition(
            canonicalID: .j2me,
            displayName: "Java ME",
            batoceraShortName: "j2me",
            esdeShortName: "j2me",
            retroArchSystemIDs: ["j2me"],
            category: .handheld, otherShortNames: ["javame"]
        ),
        SystemDefinition(
            canonicalID: .devilutionx,
            displayName: "Diablo",
            batoceraShortName: "devilutionx",
            esdeShortName: "devilutionx",
            retroArchSystemIDs: [],
            category: .computer, otherShortNames: ["diablo"]
        ),
        SystemDefinition(
            canonicalID: .easyrpg,
            displayName: "EasyRPG",
            batoceraShortName: "easyrpg",
            esdeShortName: "easyrpg",
            retroArchSystemIDs: ["easyrpg"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .x68000,
            displayName: "Sharp X68000",
            batoceraShortName: "x68000",
            esdeShortName: "x68000",
            retroArchSystemIDs: ["sharp_x68000", "x68000"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .pc88,
            displayName: "NEC PC-8801",
            batoceraShortName: "pc88",
            esdeShortName: "pc88",
            retroArchSystemIDs: ["pc_88", "pc88"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .pc98,
            displayName: "NEC PC-9801",
            batoceraShortName: "pc98",
            esdeShortName: "pc98",
            retroArchSystemIDs: ["pc_98", "pc98"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .pico8,
            displayName: "PICO-8",
            batoceraShortName: "pico8",
            esdeShortName: "pico8",
            retroArchSystemIDs: ["pico8"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .tic80,
            displayName: "TIC-80",
            batoceraShortName: "tic80",
            esdeShortName: "tic80",
            retroArchSystemIDs: ["tic80"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .wasm4,
            displayName: "WASM-4",
            batoceraShortName: "wasm4",
            esdeShortName: "wasm4",
            retroArchSystemIDs: ["wasm4"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .arduboy,
            displayName: "Arduboy",
            batoceraShortName: "arduboy",
            esdeShortName: "arduboy",
            retroArchSystemIDs: ["arduboy"],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .vic20,
            displayName: "Commodore VIC-20",
            batoceraShortName: "vic20",
            esdeShortName: "vic20",
            retroArchSystemIDs: ["commodore_vic20", "vic20"],
            category: .computer, otherShortNames: ["c20"]
        ),
        SystemDefinition(
            canonicalID: .plus4,
            displayName: "Commodore Plus/4",
            batoceraShortName: "plus4",
            esdeShortName: "plus4",
            retroArchSystemIDs: ["commodore_plus4", "plus4"],
            category: .computer, otherShortNames: ["c16", "cplus4"]
        ),
        SystemDefinition(
            canonicalID: .c128,
            displayName: "Commodore 128",
            batoceraShortName: "c128",
            esdeShortName: "c128",
            retroArchSystemIDs: ["commodore_c128", "c128"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .zx81,
            displayName: "Sinclair ZX81",
            batoceraShortName: "zx81",
            esdeShortName: "zx81",
            retroArchSystemIDs: ["zx81"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .macintosh,
            displayName: "Apple Macintosh",
            batoceraShortName: "macintosh",
            esdeShortName: "macintosh",
            retroArchSystemIDs: ["mac68k", "macintosh"],
            category: .computer, otherShortNames: ["mac"]
        ),
        SystemDefinition(
            canonicalID: .steam,
            displayName: "Steam",
            batoceraShortName: "steam",
            esdeShortName: "steam",
            retroArchSystemIDs: [],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .ports,
            displayName: "Ports",
            batoceraShortName: "ports",
            esdeShortName: "ports",
            retroArchSystemIDs: [],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .mame,
            displayName: "MAME",
            batoceraShortName: "mame",
            esdeShortName: "mame",
            retroArchSystemIDs: ["mame"],
            category: .arcade, otherShortNames: ["arcade", "hbmame", "cave"]
        ),
        SystemDefinition(
            canonicalID: .fbneo,
            displayName: "FinalBurn Neo",
            batoceraShortName: "fbneo",
            esdeShortName: "fbneo",
            retroArchSystemIDs: ["fb_alpha", "fbneo"],
            category: .arcade, otherShortNames: ["fba"]
        ),
        SystemDefinition(
            canonicalID: .sgb,
            displayName: "Super Game Boy",
            batoceraShortName: "sgb",
            esdeShortName: "sgb",
            retroArchSystemIDs: ["super_game_boy"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .advision,
            displayName: "Entex Adventure Vision",
            batoceraShortName: "advision",
            esdeShortName: "advision",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .arcadia,
            displayName: "Emerson Arcadia 2001",
            batoceraShortName: "arcadia",
            esdeShortName: "arcadia",
            retroArchSystemIDs: ["arcadia"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .astrocade,
            displayName: "Bally Astrocade",
            batoceraShortName: "astrocade",
            esdeShortName: "astrocde",
            retroArchSystemIDs: [],
            category: .console, otherShortNames: ["astrocde"]
        ),
        SystemDefinition(
            canonicalID: .apfm1000,
            displayName: "APF M-1000",
            batoceraShortName: "apfm1000",
            esdeShortName: "apfm1000",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .socrates,
            displayName: "VTech Socrates",
            batoceraShortName: "socrates",
            esdeShortName: "socrates",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .pv2000,
            displayName: "Casio PV-2000",
            batoceraShortName: "pv2000",
            esdeShortName: "pv2000",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .tutor,
            displayName: "Tomy Tutor",
            batoceraShortName: "tutor",
            esdeShortName: "tutor",
            retroArchSystemIDs: [],
            category: .computer, otherShortNames: ["pyuuta"]
        ),
        SystemDefinition(
            canonicalID: .aquarius,
            displayName: "Mattel Aquarius",
            batoceraShortName: "aquarius",
            esdeShortName: "aquarius",
            retroArchSystemIDs: [],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .vg5k,
            displayName: "Philips VG 5000",
            batoceraShortName: "vg5k",
            esdeShortName: "vg5k",
            retroArchSystemIDs: [],
            category: .computer, otherShortNames: ["vg5000"]
        ),
        SystemDefinition(
            canonicalID: .p2000t,
            displayName: "Philips P2000T",
            batoceraShortName: "p2000t",
            esdeShortName: "p2000t",
            retroArchSystemIDs: ["p2000t"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .crvision,
            displayName: "VTech CreatiVision",
            batoceraShortName: "crvision",
            esdeShortName: "crvision",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .cassettevision,
            displayName: "Epoch Cassette Vision",
            batoceraShortName: "cassettevision",
            esdeShortName: "cassettevision",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .scv,
            displayName: "Epoch Super Cassette Vision",
            batoceraShortName: "scv",
            esdeShortName: "scv",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .vc4000,
            displayName: "Interton VC 4000",
            batoceraShortName: "vc4000",
            esdeShortName: "vc4000",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .pv1000,
            displayName: "Casio PV-1000",
            batoceraShortName: "pv1000",
            esdeShortName: "pv1000",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .supracan,
            displayName: "Funtech Super A'Can",
            batoceraShortName: "supracan",
            esdeShortName: "supracan",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .vsmile,
            displayName: "VTech V.Smile",
            batoceraShortName: "vsmile",
            esdeShortName: "vsmile",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .loopy,
            displayName: "Casio Loopy",
            batoceraShortName: "loopy",
            esdeShortName: "casloopy",
            retroArchSystemIDs: [],
            category: .console, otherShortNames: ["casloopy"]
        ),
        SystemDefinition(
            canonicalID: .uzebox,
            displayName: "Uzebox",
            batoceraShortName: "uzebox",
            esdeShortName: "uzebox",
            retroArchSystemIDs: ["uzebox"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .lowresnx,
            displayName: "LowRes NX",
            batoceraShortName: "lowresnx",
            esdeShortName: "lowresnx",
            retroArchSystemIDs: ["lowres_nx"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .lutro,
            displayName: "Lutro",
            batoceraShortName: "lutro",
            esdeShortName: "lutro",
            retroArchSystemIDs: ["lutro"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .vircon32,
            displayName: "Vircon32",
            batoceraShortName: "vircon32",
            esdeShortName: "vircon32",
            retroArchSystemIDs: ["vircon32"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .gamate,
            displayName: "Bit Corporation Gamate",
            batoceraShortName: "gamate",
            esdeShortName: "gamate",
            retroArchSystemIDs: [],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .gamecom,
            displayName: "Tiger Game.com",
            batoceraShortName: "gamecom",
            esdeShortName: "gamecom",
            retroArchSystemIDs: [],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .gmaster,
            displayName: "Hartung Game Master",
            batoceraShortName: "gmaster",
            esdeShortName: "gmaster",
            retroArchSystemIDs: [],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .gamepock,
            displayName: "Epoch Game Pocket Computer",
            batoceraShortName: "gamepock",
            esdeShortName: "gamepock",
            retroArchSystemIDs: [],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .lcdgames,
            displayName: "LCD Games",
            batoceraShortName: "lcdgames",
            esdeShortName: "lcdgames",
            retroArchSystemIDs: [],
            category: .handheld, otherShortNames: ["handheld"]
        ),
        SystemDefinition(
            canonicalID: .apple2,
            displayName: "Apple II",
            batoceraShortName: "apple2",
            esdeShortName: "apple2",
            retroArchSystemIDs: ["apple_ii"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .apple2gs,
            displayName: "Apple IIGS",
            batoceraShortName: "apple2gs",
            esdeShortName: "apple2gs",
            retroArchSystemIDs: ["apple_iigs"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .bbcmicro,
            displayName: "BBC Micro",
            batoceraShortName: "bbcmicro",
            esdeShortName: "bbcmicro",
            retroArchSystemIDs: ["bbc_micro"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .electron,
            displayName: "Acorn Electron",
            batoceraShortName: "electron",
            esdeShortName: "electron",
            retroArchSystemIDs: ["acorn_electron"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .atom,
            displayName: "Acorn Atom",
            batoceraShortName: "atom",
            esdeShortName: "atom",
            retroArchSystemIDs: ["acorn_atom"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .archimedes,
            displayName: "Acorn Archimedes",
            batoceraShortName: "archimedes",
            esdeShortName: "archimedes",
            retroArchSystemIDs: ["acorn_archimedes"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .coco,
            displayName: "Tandy Color Computer",
            batoceraShortName: "coco",
            esdeShortName: "coco",
            retroArchSystemIDs: ["coco"],
            category: .computer, otherShortNames: ["trs80coco"]
        ),
        SystemDefinition(
            canonicalID: .dragon32,
            displayName: "Dragon 32/64",
            batoceraShortName: "dragon32",
            esdeShortName: "dragon32",
            retroArchSystemIDs: ["dragon32"],
            category: .computer, otherShortNames: ["dragon64", "dragon"]
        ),
        SystemDefinition(
            canonicalID: .ti99,
            displayName: "Texas Instruments TI-99/4A",
            batoceraShortName: "ti99",
            esdeShortName: "ti99",
            retroArchSystemIDs: ["ti99"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .oricatmos,
            displayName: "Oric Atmos",
            batoceraShortName: "oricatmos",
            esdeShortName: "oric",
            retroArchSystemIDs: ["oric"],
            category: .computer, otherShortNames: ["oric"]
        ),
        SystemDefinition(
            canonicalID: .samcoupe,
            displayName: "SAM Coupé",
            batoceraShortName: "samcoupe",
            esdeShortName: "samcoupe",
            retroArchSystemIDs: ["sam_coupe"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .fm7,
            displayName: "Fujitsu FM-7",
            batoceraShortName: "fm7",
            esdeShortName: "fm7",
            retroArchSystemIDs: ["fm7"],
            category: .computer, otherShortNames: ["fm77av"]
        ),
        SystemDefinition(
            canonicalID: .fmtowns,
            displayName: "Fujitsu FM Towns",
            batoceraShortName: "fmtowns",
            esdeShortName: "fmtowns",
            retroArchSystemIDs: ["fm_towns"],
            category: .computer, otherShortNames: ["fmtmarty"]
        ),
        SystemDefinition(
            canonicalID: .camplynx,
            displayName: "Camputers Lynx",
            batoceraShortName: "camplynx",
            esdeShortName: "camplynx",
            retroArchSystemIDs: [],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .adam,
            displayName: "Coleco Adam",
            batoceraShortName: "adam",
            esdeShortName: "adam",
            retroArchSystemIDs: ["coleco_adam"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .bk,
            displayName: "Elektronika BK",
            batoceraShortName: "bk",
            esdeShortName: "bk",
            retroArchSystemIDs: ["bk"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .switch,
            displayName: "Nintendo Switch",
            batoceraShortName: "switch",
            esdeShortName: "switch",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .gametank,
            displayName: "GameTank",
            batoceraShortName: "gametank",
            esdeShortName: "gametank",
            retroArchSystemIDs: ["gametank"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .playdia,
            displayName: "Bandai Playdia",
            batoceraShortName: "playdia",
            esdeShortName: "playdia",
            retroArchSystemIDs: ["playdia"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .enterprise,
            displayName: "Enterprise 64/128",
            batoceraShortName: "enterprise",
            esdeShortName: "enterprise",
            retroArchSystemIDs: ["enterprise_128", "ep128"],
            category: .computer, otherShortNames: ["ep128"]
        ),
        SystemDefinition(
            canonicalID: .tvc,
            displayName: "Videoton TVC",
            batoceraShortName: "tvc",
            esdeShortName: "tvc",
            retroArchSystemIDs: ["videoton_tvc"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .commanderx16,
            displayName: "Commander X16",
            batoceraShortName: "commanderx16",
            esdeShortName: "commanderx16",
            retroArchSystemIDs: ["commander_x16"],
            category: .computer, otherShortNames: ["x16"]
        ),
        SystemDefinition(
            canonicalID: .dice,
            displayName: "DICE",
            batoceraShortName: "dice",
            esdeShortName: "dice",
            retroArchSystemIDs: ["dice"],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .vemulator,
            displayName: "Sega Dreamcast VMU",
            batoceraShortName: "vemulator",
            esdeShortName: "vemulator",
            retroArchSystemIDs: ["vmu", "dreamcast_vmu"],
            category: .handheld, otherShortNames: ["vmu"]
        ),
        SystemDefinition(
            canonicalID: .gong,
            displayName: "Pong",
            batoceraShortName: "gong",
            esdeShortName: "gong",
            retroArchSystemIDs: ["gong"],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .studio2,
            displayName: "RCA Studio II",
            batoceraShortName: "studio2",
            esdeShortName: "studio2",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .pcw,
            displayName: "Amstrad PCW",
            batoceraShortName: "pcw",
            esdeShortName: "pcw",
            retroArchSystemIDs: [],
            category: .computer, otherShortNames: ["amstradpcw"]
        ),
        SystemDefinition(
            canonicalID: .gp32,
            displayName: "GamePark GP32",
            batoceraShortName: "gp32",
            esdeShortName: "gp32",
            retroArchSystemIDs: [],
            category: .handheld
        ),
        SystemDefinition(
            canonicalID: .tvgames,
            displayName: "Plug & Play TV Games",
            batoceraShortName: "tvgames",
            esdeShortName: "tvgames",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .laseractive,
            displayName: "Pioneer LaserActive",
            batoceraShortName: "laseractive",
            esdeShortName: "laseractive",
            retroArchSystemIDs: [],
            category: .console
        ),
        SystemDefinition(
            canonicalID: .ngage,
            displayName: "Nokia N-Gage",
            batoceraShortName: "ngage",
            esdeShortName: "ngage",
            retroArchSystemIDs: [],
            category: .handheld, otherShortNames: ["symbian"]
        ),
        SystemDefinition(
            canonicalID: .zc210,
            displayName: "Zelda Classic",
            batoceraShortName: "zc210",
            esdeShortName: "zc210",
            retroArchSystemIDs: [],
            category: .console, otherShortNames: ["zeldaclassic", "zquest"]
        ),
        SystemDefinition(
            canonicalID: .vpinball,
            displayName: "Visual Pinball X",
            batoceraShortName: "vpinball",
            esdeShortName: "vpinball",
            retroArchSystemIDs: [],
            category: .arcade
        ),
        SystemDefinition(
            canonicalID: .daphne,
            displayName: "Daphne",
            batoceraShortName: "daphne",
            esdeShortName: "daphne",
            retroArchSystemIDs: ["daphne"],
            category: .arcade, otherShortNames: ["singe", "actionmax"]
        ),
        SystemDefinition(
            canonicalID: .quake2,
            displayName: "Quake II",
            batoceraShortName: "quake2",
            esdeShortName: "quake2",
            retroArchSystemIDs: ["quake_2", "vitaquake2"],
            category: .computer, otherShortNames: ["vitaquake2"]
        ),
        SystemDefinition(
            canonicalID: .quake3,
            displayName: "Quake III",
            batoceraShortName: "quake3",
            esdeShortName: "quake3",
            retroArchSystemIDs: ["quake_3", "vitaquake3"],
            category: .computer, otherShortNames: ["vitaquake3"]
        ),
        SystemDefinition(
            canonicalID: .eduke32,
            displayName: "EDuke32",
            batoceraShortName: "eduke32",
            esdeShortName: "eduke32",
            retroArchSystemIDs: ["eduke32"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .mrboom,
            displayName: "MrBoom",
            batoceraShortName: "mrboom",
            esdeShortName: "mrboom",
            retroArchSystemIDs: ["mrboom"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .superbroswar,
            displayName: "Super Mario War",
            batoceraShortName: "superbroswar",
            esdeShortName: "superbroswar",
            retroArchSystemIDs: ["superbroswar"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .xrick,
            displayName: "xrick",
            batoceraShortName: "xrick",
            esdeShortName: "xrick",
            retroArchSystemIDs: ["xrick"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .bennugd,
            displayName: "BennuGD",
            batoceraShortName: "bennugd",
            esdeShortName: "bennugd",
            retroArchSystemIDs: ["bennugd"],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .flash,
            displayName: "Flash",
            batoceraShortName: "flash",
            esdeShortName: "flash",
            retroArchSystemIDs: [],
            category: .computer
        ),
        SystemDefinition(
            canonicalID: .love,
            displayName: "LÖVE",
            batoceraShortName: "love",
            esdeShortName: "love",
            retroArchSystemIDs: [],
            category: .computer
        )
    ]

    private static let byBatoceraShortName: [String: SystemDefinition] =
        Dictionary(uniqueKeysWithValues: allSystems.map { ($0.batoceraShortName, $0) })

    private static let byESDEShortName: [String: SystemDefinition] =
        Dictionary(uniqueKeysWithValues: allSystems.map { ($0.esdeShortName, $0) })

    private static let byCanonicalID: [CanonicalSystemID: SystemDefinition] =
        Dictionary(uniqueKeysWithValues: allSystems.map { ($0.canonicalID, $0) })

    private static let byRetroArchSystemID: [String: SystemDefinition] = {
        var map: [String: SystemDefinition] = [:]
        for definition in allSystems {
            for id in definition.retroArchSystemIDs {
                map[id] = definition
            }
        }
        return map
    }()

    public static func system(forBatoceraShortName name: String) -> SystemDefinition? {
        byBatoceraShortName[name]
    }

    public static func system(forESDEShortName name: String) -> SystemDefinition? {
        byESDEShortName[name]
    }

    public static func system(forRetroArchSystemID id: String) -> SystemDefinition? {
        byRetroArchSystemID[id]
    }

    public static func definition(for id: CanonicalSystemID) -> SystemDefinition? {
        byCanonicalID[id]
    }

    /// Looks up a system folder short-name against both conventions' short-name
    /// tables, since the format hasn't necessarily been detected yet at the
    /// point a folder is first encountered.
    private static let byOtherShortName: [String: SystemDefinition] = {
        var map: [String: SystemDefinition] = [:]
        for definition in allSystems {
            for name in definition.otherShortNames { map[name] = definition }
        }
        return map
    }()

    public static func system(forShortName name: String) -> SystemDefinition? {
        byBatoceraShortName[name] ?? byESDEShortName[name] ?? byOtherShortName[name]
    }
}
