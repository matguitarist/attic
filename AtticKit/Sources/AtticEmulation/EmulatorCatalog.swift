import Foundation
import AtticModels

/// A RetroArch core Attic knows how to install, from libretro's official
/// buildbot — the same source RetroArch's own Online Updater downloads
/// from. Nothing is bundled with Attic itself.
public struct RecommendedCore: Sendable, Hashable, Identifiable {
    /// Matches the dylib's filename without extension, e.g.
    /// "snes9x_libretro" — the same identifier `RetroArchCoreInfo` and
    /// `LaunchTargetReference.retroArchCore` use.
    public let coreIdentifier: String
    public let displayName: String
    /// One line on why you'd pick this core over the others.
    public let summary: String

    public var id: String { coreIdentifier }

    public init(_ coreIdentifier: String, _ displayName: String, _ summary: String) {
        self.coreIdentifier = coreIdentifier
        self.displayName = displayName
        self.summary = summary
    }
}

/// A standalone (non-RetroArch) emulator that's the better choice for some
/// systems, installed from the project's official GitHub release.
public struct StandaloneEmulator: Sendable, Hashable, Identifiable {
    public enum Archive: Sendable, Hashable {
        /// A .zip containing the .app at its root.
        case zip
        /// `downloadURL` is Dolphin's release feed (JSON); the macOS disk
        /// image it links to is downloaded and the .app copied off it.
        case dolphinReleaseFeed
        /// `downloadURL` is a GitHub "latest release" API URL; the asset
        /// whose name ends with the suffix is downloaded (.zip, .dmg, .7z
        /// or .tar.xz). A `*` in it stands for a version.
        case githubRelease(assetSuffix: String)
    }

    public let id: String
    public let name: String
    public let summary: String
    /// The `.app` bundle name inside the archive and once installed.
    /// For an emulator shipped as a bare binary, the folder it's
    /// installed as instead (no `.app`): the archive's contents.
    public let appBundleName: String
    /// Path of the launch binary inside the bundle.
    public let executableRelativePath: String
    /// Passed to `ArgumentTemplate`, so it uses the same placeholders as
    /// user-made custom emulator profiles.
    public let argumentTemplate: String
    public let downloadURL: URL
    public let archive: Archive
    public let homepageURL: URL
    public let license: String
    public let systems: [CanonicalSystemID]
    /// How to keep this emulator's data inside the Emulation folder, when
    /// it supports that. `nil` means it keeps its data in ~/Library.
    public let portableHome: PortableHome?
    /// Only Attic's own install counts, never a copy in /Applications:
    /// for a fork named like the app it comes from (xemu Chihiro's
    /// xemu.app).
    public var installedOnlyByAttic = false
}

/// Keeps a standalone emulator's data in `Emulation/Config/<Name>` by
/// launching it with `HOME` pointed there, then pre-filling its settings
/// file so BIOS, saves and states land in the shared Emulation folders.
///
/// (DuckStation's own `portable.txt` mode was tried and rejected: on macOS
/// it only works from inside the .app bundle and stores everything there,
/// so updating the app would delete memory cards and settings.)
public struct PortableHome: Sendable, Hashable {
    public struct Setting: Sendable, Hashable {
        public let section: String
        public let key: String
        /// May contain `{bios}`, `{saves}` and `{states}` — the latter two
        /// resolve to the launched game's per-system folders.
        public let value: String
        /// Defaults (e.g. controller mappings) are only filled in when
        /// absent, so changes the user makes in the emulator stick; paths
        /// are rewritten every launch to follow the Emulation folder.
        public let onlyIfMissing: Bool

        public init(_ section: String, _ key: String, _ value: String, onlyIfMissing: Bool = false) {
            self.section = section
            self.key = key
            self.value = value
            self.onlyIfMissing = onlyIfMissing
        }
    }

    /// The settings file, relative to the redirected HOME.
    public let settingsRelativePath: String
    public let settings: [Setting]
    /// Bound when "Quit games with Select + Start" is on; removed again
    /// (only if still Attic's value) when it's turned off.
    public var quitComboSettings: [Setting] = []

    /// Where the emulator keeps its players' button bindings, so Attic's
    /// button mapping can be applied to them: player N in `[PadN]`, on
    /// SDL's controller N-1. Keys are named by
    /// `RetroPadButton.duckStationName` (PCSX2 uses the same).
    public struct PadBindings: Sendable, Hashable {
        /// How the emulator names a controller button in a binding.
        public enum Names: Sendable, Hashable {
            /// `SDL-0/A`
            case duckStation
            /// `SDL-0/FaceSouth`
            case pcsx2
        }
        public let names: Names
        public let players: ClosedRange<Int>

        public init(names: Names, players: ClosedRange<Int>) {
            self.names = names
            self.players = players
        }

        public func section(player: Int) -> String { "Pad\(player)" }

        public func binding(_ physical: PhysicalButton, player: Int) -> String {
            "SDL-\(player - 1)/" + (names == .pcsx2 ? physical.pcsx2Name : physical.sdlName)
        }
    }
    public var padBindings: PadBindings?
    /// The emulator's name for each `GameHotkey` in its `[Hotkeys]`
    /// section, bound to Select + the hotkey's button on player 1's
    /// controller when state hotkeys are on.
    public var hotkeys: [GameHotkey: String] = [:]
    /// What `hotkeys` become in the settings file.
    public var hotkeySettings: [Setting] {
        GameHotkey.allCases.compactMap { hotkey in
            hotkeys[hotkey].map {
                Setting("Hotkeys", $0, "SDL-0/\(GameHotkey.modifier.sdlName) & SDL-0/\(hotkey.button.sdlName)")
            }
        }
    }
}

/// A BIOS/firmware file a system needs. These are copyrighted and must be
/// dumped from hardware the user owns, so Attic only *checks* for them
/// and says where they go — it never downloads them.
public struct BIOSRequirement: Sendable, Hashable {
    public let fileName: String
    public let required: Bool
    public let note: String?
    /// Cores that run without this file (they have a built-in replacement),
    /// for which a required file is only optional.
    public let notNeededBy: Set<String>
    /// For a folder requirement: dumps known to work, by their usual file
    /// names, so the user knows what to look for.
    public let supportedDumps: [String]

    public init(_ fileName: String, required: Bool = true, note: String? = nil, notNeededBy: Set<String> = [], supportedDumps: [String] = []) {
        self.fileName = fileName
        self.required = required
        self.note = note
        self.notNeededBy = notNeededBy
        self.supportedDumps = supportedDumps
    }

    /// A name ending in "/" is a folder the emulator scans for any dump
    /// (PCSX2 takes whichever PS2 BIOS it finds there).
    public var isFolder: Bool { fileName.hasSuffix("/") }

    /// The folder this file goes in: BIOS/ itself for most, a subfolder
    /// like BIOS/dc or BIOS/pcsx2/bios for some.
    public func folder(in biosDirectory: URL) -> URL {
        let url = biosDirectory.appending(path: fileName)
        return isFolder ? url : url.deletingLastPathComponent()
    }

    public func isPresent(in biosDirectory: URL) -> Bool {
        let url = biosDirectory.appending(path: fileName)
        guard isFolder else { return FileManager.default.fileExists(atPath: url.path) }
        let entries = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isRegularFileKey], options: .skipsHiddenFiles)) ?? []
        return entries.contains { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
    }
}

/// Everything Attic recommends for running one system.
public struct SystemEmulatorRecommendation: Sendable, Hashable {
    public let systemID: CanonicalSystemID
    /// Best first. The first entry is what "Set Up" installs.
    public let cores: [RecommendedCore]
    public let standalone: [StandaloneEmulator]
    /// BIOS files for the *recommended* core, which RetroArch looks for in
    /// its system directory.
    public let bios: [BIOSRequirement]
    /// When set, the standalone emulator is the better pick and the UI
    /// should lead with it — the core stays available as an alternative.
    public let prefersStandalone: Bool

    public var recommendedCore: RecommendedCore? { cores.first }

    /// The BIOS files as `coreIdentifier` needs them: required ones it has
    /// its own replacement for become optional. Unknown or no core (a
    /// standalone emulator) keeps the list as is.
    public func bios(forCore coreIdentifier: String?) -> [BIOSRequirement] {
        guard let coreIdentifier else { return bios }
        return bios.map { requirement in
            guard requirement.required, requirement.notNeededBy.contains(coreIdentifier) else { return requirement }
            let core = cores.first { $0.coreIdentifier == coreIdentifier }?.displayName ?? coreIdentifier
            let notNeeded = String(localized: "Not needed by \(core)", bundle: .module)
            return BIOSRequirement(requirement.fileName, required: false,
                                   note: [requirement.note, notNeeded].compactMap { $0 }.joined(separator: " · "),
                                   supportedDumps: requirement.supportedDumps)
        }
    }
}

/// The curated table behind Attic's emulator setup. Choices favor
/// accuracy where Apple Silicon handles it comfortably, and every core here
/// was confirmed present on the arm64 macOS buildbot.
public enum EmulatorCatalog {
    public static let buildbotCoresURL = URL(string: "https://buildbot.libretro.com/nightly/apple/osx/arm64/latest/")!
    /// Every core's `.info` file in one archive — Attic needs these to
    /// know which system a core runs and which file extensions it takes.
    public static let coreInfoArchiveURL = URL(string: "https://buildbot.libretro.com/assets/frontend/info.zip")!
    public static let retroArchStableIndexURL = URL(string: "https://buildbot.libretro.com/stable/")!
    public static let retroArchHomepageURL = URL(string: "https://www.retroarch.com")!
    /// libretro's slang shader pack, the one RetroArch's Online Updater
    /// installs, for System Settings' looks (Sharp, CRT, LCD).
    public static let slangShadersURL = URL(string: "https://buildbot.libretro.com/assets/frontend/shaders_slang.zip")!

    /// CRC32 per core, the same file RetroArch's Online Updater reads to
    /// decide whether a core is current.
    public static let buildbotCoreChecksumsURL = buildbotCoresURL.appending(path: ".index-extended")

    /// libretro's downloadable "core system files", by core.
    public static let coreSystemFiles: [String: String] = [
        "ppsspp_libretro": "PPSSPP.zip",
        "dolphin_libretro": "Dolphin.zip",
        "pcsx2_libretro": "LRPS2.zip",
        "bluemsx_libretro": "blueMSX.zip",
        "scummvm_libretro": "ScummVM.zip",
        "prboom_libretro": "PrBoom.zip"
    ]

    public static func systemFilesURL(_ archiveName: String) -> URL {
        URL(string: "https://buildbot.libretro.com/assets/system/")!.appending(path: archiveName)
    }

    public static func coreDownloadURL(for coreIdentifier: String) -> URL {
        buildbotCoresURL.appending(path: "\(coreIdentifier).dylib.zip")
    }

    /// The Metal build is the one libretro recommends for Apple Silicon.
    public static func retroArchDownloadURL(version: String) -> URL {
        retroArchStableIndexURL.appending(path: "\(version)/apple/osx/universal/RetroArch_Metal.dmg")
    }

    // MARK: - Standalone emulators

    public static let duckStation = StandaloneEmulator(
        id: "duckstation",
        name: "DuckStation",
        summary: String(localized: "The most accurate and polished PlayStation emulator, with upscaling and per-game fixes.", bundle: .module),
        appBundleName: "DuckStation.app",
        executableRelativePath: "Contents/MacOS/DuckStation",
        argumentTemplate: "-batch -nogui -fullscreen {romPath}",
        downloadURL: URL(string: "https://github.com/stenzek/duckstation/releases/download/latest/duckstation-mac-release.zip")!,
        archive: .zip,
        homepageURL: URL(string: "https://www.duckstation.org")!,
        license: "CC BY-NC-ND 4.0",
        systems: [.psx],
        // Verified against the real app: with HOME redirected, DuckStation
        // creates its whole data directory under it and never touches
        // ~/Library — but only if Library/Application Support already exists.
        portableHome: PortableHome(
            settingsRelativePath: "Library/Application Support/DuckStation/settings.ini",
            settings: [
                .init("Main", "SetupWizardIncomplete", "false"),
                .init("Main", "ConfirmPowerOff", "false"),
                .init("BIOS", "SearchDirectory", "{bios}"),
                .init("MemoryCards", "Directory", "{saves}"),
                .init("Folders", "SaveStates", "{states}")
            ] + duckStationControllerDefaults,
            quitComboSettings: [
                // DuckStation chords use " & "; PowerOff in -batch mode exits.
                .init("Hotkeys", "PowerOff", "SDL-0/Back & SDL-0/Start")
            ],
            padBindings: .init(names: .duckStation, players: twoPlayers),
            hotkeys: [
                .saveState: "SaveSelectedSaveState", .loadState: "LoadSelectedSaveState",
                .nextSlot: "SelectNextSaveStateSlot", .previousSlot: "SelectPreviousSaveStateSlot",
                .fastForward: "FastForward"
            ]
        )
    )

    // Dreamcast deliberately has no standalone entry: the Flycast core is
    // the same emulator, and as a core its config, saves and states live in
    // the Emulation folder like every other RetroArch system — the
    // standalone app keeps its settings in ~/Library.
    /// What DuckStation's setup wizard would map automatically for the
    /// first SDL game controller (copied from a wizard-configured install).
    /// Attic skips the wizard, and without these the controller does
    /// nothing in game.
    private static let duckStationControllerDefaults: [PortableHome.Setting] =
        [.init("InputSources", "SDL", "true", onlyIfMissing: true)] + twoPlayers.flatMap(duckStationPadDefaults)

    /// The two controller ports: each player on their own SDL controller.
    /// More would need the emulator's multitap.
    static let twoPlayers = 1...2

    private static func duckStationPadDefaults(player: Int) -> [PortableHome.Setting] {
        [.init("Pad\(player)", "Type", "AnalogController", onlyIfMissing: true)] + [
        ("Up", "DPadUp"), ("Down", "DPadDown"), ("Left", "DPadLeft"), ("Right", "DPadRight"),
        ("Cross", "A"), ("Circle", "B"), ("Square", "X"), ("Triangle", "Y"),
        ("Select", "Back"), ("Start", "Start"), ("Analog", "Guide"),
        ("L1", "LeftShoulder"), ("R1", "RightShoulder"),
        ("L2", "+LeftTrigger"), ("R2", "+RightTrigger"),
        ("L3", "LeftStick"), ("R3", "RightStick"),
        ("LUp", "-LeftY"), ("LDown", "+LeftY"), ("LLeft", "-LeftX"), ("LRight", "+LeftX"),
        ("RUp", "-RightY"), ("RDown", "+RightY"), ("RLeft", "-RightX"), ("RRight", "+RightX"),
        ("LargeMotor", "LargeMotor"), ("SmallMotor", "SmallMotor")
    ].map { PortableHome.Setting("Pad\(player)", $0.0, "SDL-\(player - 1)/\($0.1)", onlyIfMissing: true) }
    }

    /// Triforce support was merged into mainline Dolphin, so the regular
    /// release runs both GameCube and Triforce games. No `portableHome`:
    /// Dolphin keeps its data in ~/Library/Application Support/Dolphin,
    /// where any controller setup made in Dolphin itself already lives.
    public static let dolphin = StandaloneEmulator(
        id: "dolphin",
        name: "Dolphin",
        summary: String(localized: "The GameCube and Wii emulator, which also runs Triforce arcade games.", bundle: .module),
        appBundleName: "Dolphin.app",
        executableRelativePath: "Contents/MacOS/Dolphin",
        // -b exits Dolphin when the game stops; -C overrides a setting for
        // this run only, without saving it. Stopping doesn't ask first, so
        // Select + Start quits at once.
        argumentTemplate: "-b -C Dolphin.Display.Fullscreen=True -C Dolphin.Interface.ConfirmStop=False -e {romPath}",
        downloadURL: URL(string: "https://dolphin-emu.org/update/latest/beta/")!,
        archive: .dolphinReleaseFeed,
        homepageURL: URL(string: "https://dolphin-emu.org")!,
        license: "GPL-2.0-or-later",
        systems: [.gamecube, .wii, .wiiware, .triforce],
        portableHome: nil
    )

    public static let xemu = StandaloneEmulator(
        id: "xemu",
        name: "xemu",
        summary: String(localized: "The original Xbox emulator.", bundle: .module),
        appBundleName: "xemu.app",
        executableRelativePath: "Contents/MacOS/xemu",
        argumentTemplate: "-full-screen -dvd_path {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/xemu-project/xemu/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-universal.zip"),
        homepageURL: URL(string: "https://xemu.app")!,
        license: "GPL-2.0",
        systems: [.xbox],
        portableHome: nil
    )

    /// Tovarichtch's xemu fork, the one that runs Sega Chihiro games, from
    /// netboot images (.bin) made with his chihiro-netboot tool. Its Mac
    /// build is unsigned; it's set up by `xemuChihiroLaunch`.
    public static let xemuChihiro = StandaloneEmulator(
        id: "xemu-chihiro",
        name: "xemu Chihiro",
        summary: String(localized: "xemu made to run Sega's Chihiro arcade board, with its light guns and drive boards.", bundle: .module),
        appBundleName: "xemu.app",
        executableRelativePath: "Contents/MacOS/xemu",
        argumentTemplate: "-full-screen -dvd_path {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/Tovarichtch/xemu/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-universal-unsigned.zip"),
        homepageURL: URL(string: "https://github.com/Tovarichtch/xemu")!,
        license: "GPL-2.0",
        systems: [.chihiro],
        portableHome: nil,
        installedOnlyByAttic: true
    )

    /// DevilutionX, Diablo and Hellfire rebuilt. A game is the folder of
    /// its MPQ files (`diablo.game`), given with --data-dir; it finds
    /// Hellfire's files there by itself.
    public static let devilutionX = StandaloneEmulator(
        id: "devilutionx",
        name: "DevilutionX",
        summary: String(localized: "Diablo and Hellfire, rebuilt for today's computers.", bundle: .module),
        appBundleName: "devilutionX.app",
        executableRelativePath: "Contents/MacOS/devilutionX",
        argumentTemplate: "--data-dir {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/diasurgical/devilutionX/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macOS-universal.dmg"),
        homepageURL: URL(string: "https://github.com/diasurgical/devilutionX")!,
        license: "Sustainable Use License",
        systems: [.devilutionx],
        portableHome: nil
    )

    /// macXenos, the Mac port of Xenia Canary with a Metal renderer:
    /// signed, notarized and universal. It takes the game (.iso, .xex or a
    /// .zar archive) as its only argument and keeps its data where the
    /// user's own setup is, like xemu.
    public static let macXenos = StandaloneEmulator(
        id: "macxenos",
        name: "macXenos",
        summary: String(localized: "Xenia, the Xbox 360 emulator, ported to the Mac.", bundle: .module),
        appBundleName: "macXenos.app",
        executableRelativePath: "Contents/MacOS/macXenos",
        argumentTemplate: "--fullscreen=true {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/bourbonicfisky/macXenos/releases/latest")!,
        archive: .githubRelease(assetSuffix: ".dmg"),
        homepageURL: URL(string: "https://macxenos.com")!,
        license: "BSD-3-Clause",
        systems: [.xbox360, .xbla],
        portableHome: nil
    )

    /// PCSX2's Mac build is Intel-only, so it runs through Rosetta; the
    /// core runs natively and stays the first pick. Its release archive
    /// names the app with its version ("PCSX2-v2.8.2.app"); it's installed
    /// as PCSX2.app. Verified against the real app: with HOME redirected,
    /// all its data goes under it.
    public static let pcsx2 = StandaloneEmulator(
        id: "pcsx2",
        name: "PCSX2",
        summary: String(localized: "The PS2 emulator's own app. Intel-only, so it runs through Rosetta.", bundle: .module),
        appBundleName: "PCSX2.app",
        executableRelativePath: "Contents/MacOS/PCSX2",
        argumentTemplate: "-batch -nogui -fullscreen -- {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/PCSX2/pcsx2/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-Qt.tar.xz"),
        homepageURL: URL(string: "https://pcsx2.net")!,
        license: "GPL-3.0",
        systems: [.ps2],
        portableHome: PortableHome(
            settingsRelativePath: "Library/Application Support/PCSX2/inis/PCSX2.ini",
            settings: [
                .init("UI", "SetupWizardIncomplete", "false"),
                .init("UI", "ConfirmShutdown", "false"),
                // The same folder the PCSX2 core reads, so one dump serves both.
                .init("Folders", "Bios", "{bios}/pcsx2/bios"),
                .init("Folders", "MemoryCards", "{saves}"),
                .init("Folders", "Savestates", "{states}"),
                .init("InputSources", "SDL", "true", onlyIfMissing: true)
            ] + pcsx2ControllerDefaults,
            quitComboSettings: [
                // In -batch mode, shutting down exits PCSX2.
                .init("Hotkeys", "ShutdownVM", "SDL-0/Back & SDL-0/Start")
            ],
            padBindings: .init(names: .pcsx2, players: twoPlayers),
            hotkeys: pcsx2Hotkeys
        )
    )

    /// PCSX2 made for Namco's System 246, 256 and Super 256 arcade boards.
    /// It boots a game from a `.acgame` file, which Attic writes from the
    /// MAME set at launch (see `EmulationFolder.preparePCSX2x6Game`), with
    /// MAME's System 256 BIOS. Intel-only, so it runs through Rosetta; its
    /// archive names the app "PCSX2-v0.2.22.app", installed as PCSX2.app.
    /// It's PCSX2 underneath, so with HOME redirected its data goes there.
    public static let pcsx2x6 = StandaloneEmulator(
        id: "pcsx2x6",
        name: "PCSX2x6",
        summary: String(localized: "PCSX2 made for Namco's System 246 and 256 arcade boards. Intel-only, so it runs through Rosetta.", bundle: .module),
        appBundleName: "PCSX2.app",
        executableRelativePath: "Contents/MacOS/PCSX2",
        argumentTemplate: "-batch -nogui -fullscreen -- {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/PS2Homebrew-arcade/pcsx2x6/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-Qt.tar.xz"),
        homepageURL: URL(string: "https://ps2homebrew-arcade.github.io/pcsx2x6/")!,
        license: "GPL-3.0",
        systems: [.namco2x6],
        portableHome: PortableHome(
            settingsRelativePath: "Library/Application Support/PCSX2x6/inis/PCSX2.ini",
            settings: [
                .init("UI", "SetupWizardIncomplete", "false"),
                .init("UI", "ConfirmShutdown", "false"),
                .init("AutoUpdater", "CheckAtStartup", "false"),
                // The dongles are its memory cards, and hold each game's
                // settings and records: they're the system's saves.
                .init("Folders", "MemoryCards", "{saves}"),
                .init("Folders", "Savestates", "{states}"),
                .init("InputSources", "SDL", "true", onlyIfMissing: true)
            ] + pcsx2ControllerDefaults,
            quitComboSettings: [
                .init("Hotkeys", "ShutdownVM", "SDL-0/Back & SDL-0/Start")
            ],
            padBindings: .init(names: .pcsx2, players: twoPlayers),
            hotkeys: pcsx2Hotkeys
        )
    )

    /// Player 1 on the first SDL controller, player 2 on the second
    /// (PCSX2's own defaults are keyboard keys). PCSX2 names SDL buttons
    /// by position: FaceSouth is A on an Xbox pad, Cross on a PlayStation one.
    private static let pcsx2Hotkeys: [GameHotkey: String] = [
        .saveState: "SaveStateToSlot", .loadState: "LoadStateFromSlot",
        .nextSlot: "NextSaveStateSlot", .previousSlot: "PreviousSaveStateSlot",
        .fastForward: "HoldTurbo"
    ]

    private static let pcsx2ControllerDefaults = twoPlayers.flatMap(pcsx2PadDefaults)

    private static func pcsx2PadDefaults(player: Int) -> [PortableHome.Setting] {
        [.init("Pad\(player)", "Type", "DualShock2", onlyIfMissing: true)] + [
        ("Up", "DPadUp"), ("Down", "DPadDown"), ("Left", "DPadLeft"), ("Right", "DPadRight"),
        ("Cross", "FaceSouth"), ("Circle", "FaceEast"), ("Square", "FaceWest"), ("Triangle", "FaceNorth"),
        ("Select", "Back"), ("Start", "Start"), ("Analog", "Guide"),
        ("L1", "LeftShoulder"), ("R1", "RightShoulder"),
        ("L2", "+LeftTrigger"), ("R2", "+RightTrigger"),
        ("L3", "LeftStick"), ("R3", "RightStick"),
        ("LUp", "-LeftY"), ("LDown", "+LeftY"), ("LLeft", "-LeftX"), ("LRight", "+LeftX"),
        ("RUp", "-RightY"), ("RDown", "+RightY"), ("RLeft", "-RightX"), ("RRight", "+RightX"),
        ("LargeMotor", "LargeMotor"), ("SmallMotor", "SmallMotor")
    ].map { PortableHome.Setting("Pad\(player)", $0.0, "SDL-\(player - 1)/\($0.1)", onlyIfMissing: true) }
    }

    public static let rpcs3 = StandaloneEmulator(
        id: "rpcs3",
        name: "RPCS3",
        summary: String(localized: "The PlayStation 3 emulator, native on Apple Silicon.", bundle: .module),
        appBundleName: "RPCS3.app",
        executableRelativePath: "Contents/MacOS/rpcs3",
        argumentTemplate: "--no-gui --fullscreen {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/RPCS3/rpcs3-binaries-mac-arm64/releases/latest")!,
        archive: .githubRelease(assetSuffix: "_macos_aarch64.7z"),
        homepageURL: URL(string: "https://rpcs3.net")!,
        license: "GPL-2.0",
        systems: [.ps3],
        portableHome: nil
    )

    /// Native on Apple Silicon. Games are installed into it (its own
    /// data stays in ~/Library) and run by title ID, from a `.psvita` file
    /// holding it; the SDL frontend is a plain window that quits with the
    /// game.
    public static let vita3K = StandaloneEmulator(
        id: "vita3k",
        name: "Vita3K",
        summary: String(localized: "The PS Vita emulator, native on Apple Silicon.", bundle: .module),
        appBundleName: "Vita3K.app",
        executableRelativePath: "Contents/MacOS/Vita3K",
        argumentTemplate: "--frontend sdl -F -r {titleID}",
        downloadURL: URL(string: "https://api.github.com/repos/Vita3K/Vita3K/releases/latest")!,
        archive: .githubRelease(assetSuffix: "macos-arm64-latest.dmg"),
        homepageURL: URL(string: "https://vita3k.org")!,
        license: "GPL-2.0",
        systems: [.psvita],
        portableHome: nil
    )

    /// A bare Intel binary (with its Vulkan libraries) rather than an app,
    /// so it runs through Rosetta and installs as a folder. It keeps its
    /// data in ~/Library/Application Support/shadPS4 whatever HOME says.
    public static let shadPS4 = StandaloneEmulator(
        id: "shadps4",
        name: "shadPS4",
        summary: String(localized: "The PS4 emulator. Early days: many games don't run yet. Intel-only, so it runs through Rosetta.", bundle: .module),
        appBundleName: "shadPS4",
        executableRelativePath: "shadps4",
        argumentTemplate: "--fullscreen true -g {romPath}/eboot.bin",
        downloadURL: URL(string: "https://api.github.com/repos/shadps4-emu/shadPS4/releases/latest")!,
        archive: .githubRelease(assetSuffix: "macos-sdl-*.zip"),
        homepageURL: URL(string: "https://shadps4.net")!,
        license: "GPL-2.0",
        systems: [.ps4],
        portableHome: nil
    )

    /// Sega Model 1, 2 and 3, native on Apple Silicon (Vulkan through
    /// the MoltenVK it bundles). Called sm2-emu until 0.9.63 (see
    /// `renamedEmulators`). It finds games by their contents rather than
    /// their names, so any MAME romset version works. It has no HOME based
    /// setup: its settings and saves go where `keishoArguments(for:)`
    /// points them, inside the Emulation folder.
    public static let keisho = StandaloneEmulator(
        id: "keisho",
        name: "Keisho",
        summary: String(localized: "The Sega Model 1, 2 and 3 emulator, native on Apple Silicon.", bundle: .module),
        appBundleName: "Keisho.app",
        executableRelativePath: "Contents/MacOS/Keisho",
        // --rom-dir lets a clone find the parent zip it shares chips with.
        argumentTemplate: "--fullscreen --rom-dir {romDir} {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/Keisho-Emu/Keisho/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos.dmg"),
        homepageURL: URL(string: "https://github.com/Keisho-Emu/Keisho")!,
        license: "GPL-3.0",
        systems: [.model1, .model2, .model3],
        portableHome: nil
    )

    /// Emulators whose project took a new name, by their old catalog ID:
    /// the old name (its Config and Emulators folders, its settings file's
    /// stem) and the emulator it is now. An install under the old name is
    /// carried over at launch (see `EmulationFolder.adoptRenamedEmulators`).
    public static let renamedEmulators: [String: (oldName: String, emulator: StandaloneEmulator)] = [
        "sm2-emu": ("sm2-emu", keisho)
    ]

    /// Sega Hikaru and Gaelco's ATV Track board (ATV Track, Gaelco
    /// Football, Smashing Drive), emulated at a low level. It runs a game
    /// by its MAME set name from the games folder, where it also finds
    /// Hikaru's shared sets (hikaru, mie). Its settings file is passed with
    /// `-c` (see `EmulationFolder.odinLaunchArguments`).
    public static let odin = StandaloneEmulator(
        id: "odin",
        name: "Odin",
        summary: String(localized: "The Sega Hikaru and Gaelco ATV Track emulator, low-level and accurate.", bundle: .module),
        appBundleName: "Odin.app",
        executableRelativePath: "Contents/MacOS/odin",
        argumentTemplate: "-f -R {romDir} -r {romNameNoExt}",
        downloadURL: URL(string: "https://api.github.com/repos/Tovarichtch/Odin/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos.dmg"),
        homepageURL: URL(string: "https://github.com/Tovarichtch/Odin")!,
        license: "GPL-3.0",
        systems: [.hikaru, .gaelco],
        portableHome: nil
    )

    /// Nintendo Switch, from Ryubing's builds of Ryujinx (universal app).
    /// Its release feed answers like GitHub's. Its data folder is set with
    /// --root-data-dir (see `EmulationFolder.ryujinxArguments`), where Attic
    /// copies the keys the user put in BIOS/switch. Firmware is installed
    /// from Ryujinx's own menu.
    public static let ryujinx = StandaloneEmulator(
        id: "ryujinx",
        name: "Ryujinx",
        summary: String(localized: "The Nintendo Switch emulator, native on Apple Silicon.", bundle: .module),
        appBundleName: "Ryujinx.app",
        executableRelativePath: "Contents/MacOS/Ryujinx",
        argumentTemplate: "--fullscreen {romPath}",
        downloadURL: URL(string: "https://git.ryujinx.app/api/v1/repos/projects/Ryubing/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos_universal.app.tar.gz"),
        homepageURL: URL(string: "https://ryujinx.app")!,
        license: "MIT",
        systems: [.switch],
        portableHome: nil
    )

    /// The Model 1 I/O boards' firmware, which some Model 1 and Model 2
    /// games read (Daytona USA, Virtua Cop). Most full sets include it; a
    /// split set needs the device set. MAME reads it here; for Keisho,
    /// which only looks beside the game, Attic copies it there at launch
    /// (see `EmulationFolder.keishoArguments`).
    public static let model1IOBoards: [BIOSRequirement] = [
        BIOSRequirement("mame/bios/model1io.zip", required: false, note: "I/O board, for games whose zip doesn't include it: Virtua Racing, Virtua Fighter, Star Wars Arcade, Daytona USA, Desert Tank"),
        BIOSRequirement("mame/bios/model1io2.zip", required: false, note: "Newer I/O board: Wing War, NetMerc, Virtua Cop")
    ]

    /// The sets every Hikaru game shares. Odin reads them from beside the
    /// game; Attic copies them there at launch (see
    /// `EmulationFolder.odinLaunchArguments`).
    public static let hikaruSharedSets: [BIOSRequirement] = [
        BIOSRequirement("mame/bios/hikaru.zip", note: "Hikaru BIOS"),
        BIOSRequirement("mame/bios/mie.zip", note: "MIE, the board's I/O controller"),
        BIOSRequirement("mame/bios/jvs13551.zip", required: false, note: "I/O board program; without it Odin imitates the board")
    ]

    public static let ares = StandaloneEmulator(
        id: "ares",
        name: "ares",
        summary: String(localized: "Multi-system emulator with Pioneer LaserActive support, native on Apple Silicon.", bundle: .module),
        appBundleName: "ares.app",
        executableRelativePath: "Contents/MacOS/ares",
        argumentTemplate: "--fullscreen {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/ares-emulator/ares/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-universal.zip"),
        homepageURL: URL(string: "https://ares-emu.net")!,
        license: "ISC",
        systems: [.laseractive],
        portableHome: nil
    )

    public static let eka2l1 = StandaloneEmulator(
        id: "eka2l1",
        name: "EKA2L1",
        summary: String(localized: "The Symbian OS and Nokia N-Gage emulator, native on Apple Silicon.", bundle: .module),
        appBundleName: "eka2l1.app",
        executableRelativePath: "Contents/MacOS/eka2l1",
        argumentTemplate: "--fullscreen {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/EKA2L1/EKA2L1/releases/tags/continous")!,
        archive: .githubRelease(assetSuffix: "-MacOS-arm64.dmg"),
        homepageURL: URL(string: "https://github.com/EKA2L1/EKA2L1")!,
        license: "GPL-2.0",
        systems: [.ngage],
        portableHome: nil
    )

    public static let zquestClassic = StandaloneEmulator(
        id: "zquest-classic",
        name: "ZQuest Classic",
        summary: String(localized: "Runs Zelda Classic quests (.qst), native on Apple Silicon.", bundle: .module),
        appBundleName: "ZQuest Classic.app",
        executableRelativePath: "Contents/MacOS/zplayer",
        argumentTemplate: "-fullscreen -standalone {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/ZQuestClassic/ZQuestClassic/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-mac-universal.dmg"),
        homepageURL: URL(string: "https://zquestclassic.com")!,
        license: "GPL-3.0",
        systems: [.zc210],
        portableHome: nil
    )

    public static let vpinball = StandaloneEmulator(
        id: "vpinball",
        name: "Visual Pinball X",
        summary: String(localized: "Plays Visual Pinball X tables (.vpx), native on Apple Silicon.", bundle: .module),
        appBundleName: "VPinballX_GL.app",
        executableRelativePath: "Contents/MacOS/VPinballX_GL",
        argumentTemplate: "-Play {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/vpinball/vpinball/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-arm64.zip"),
        homepageURL: URL(string: "https://github.com/vpinball/vpinball")!,
        license: "GPL-3.0",
        systems: [.vpinball],
        portableHome: nil
    )

    public static let ruffle = StandaloneEmulator(
        id: "ruffle",
        name: "Ruffle",
        summary: String(localized: "The Flash Player emulator, native on Apple Silicon.", bundle: .module),
        appBundleName: "Ruffle.app",
        executableRelativePath: "Contents/MacOS/ruffle",
        argumentTemplate: "--fullscreen {romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/ruffle-rs/ruffle/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos-universal.tar.gz"),
        homepageURL: URL(string: "https://ruffle.rs")!,
        license: "MIT / Apache-2.0",
        systems: [.flash],
        portableHome: nil
    )

    public static let love = StandaloneEmulator(
        id: "love",
        name: "LÖVE",
        summary: String(localized: "Runs LÖVE 2D Lua games (.love), native on Apple Silicon.", bundle: .module),
        appBundleName: "love.app",
        executableRelativePath: "Contents/MacOS/love",
        argumentTemplate: "{romPath}",
        downloadURL: URL(string: "https://api.github.com/repos/love2d/love/releases/latest")!,
        archive: .githubRelease(assetSuffix: "-macos.zip"),
        homepageURL: URL(string: "https://love2d.org")!,
        license: "zlib",
        systems: [.love],
        portableHome: nil
    )

    public static let standaloneEmulators: [StandaloneEmulator] = [duckStation, dolphin, xemu, xemuChihiro, macXenos, devilutionX, rpcs3, pcsx2, pcsx2x6, vita3K, shadPS4, keisho, odin, ryujinx, ares, eka2l1, zquestClassic, vpinball, ruffle, love]

    // MARK: - Per-system table

    private static let genesisPlusGX = RecommendedCore("genesis_plus_gx_libretro", "Genesis Plus GX", String(localized: "Highly accurate Sega 8/16-bit and Sega CD.", bundle: .module))
    private static let picoDrive = RecommendedCore("picodrive_libretro", "PicoDrive", String(localized: "Fast; the only option with 32X support.", bundle: .module))
    // Shared by several systems below.
    private static let gambatte = RecommendedCore("gambatte_libretro", "Gambatte", String(localized: "Accurate and light — the usual Game Boy choice.", bundle: .module))
    private static let sameBoy = RecommendedCore("sameboy_libretro", "SameBoy", String(localized: "The most accurate Game Boy core.", bundle: .module))
    private static let gearboy = RecommendedCore("gearboy_libretro", "Gearboy", String(localized: "Fast, with Super Game Boy support.", bundle: .module))
    private static let flycast = RecommendedCore("flycast_libretro", "Flycast", String(localized: "Dreamcast, NAOMI and Atomiswave, with upscaling.", bundle: .module))
    private static let beetleWonderSwan = RecommendedCore("mednafen_wswan_libretro", "Beetle WonderSwan", String(localized: "Accurate WonderSwan and WonderSwan Color.", bundle: .module))
    private static let beetleNGP = RecommendedCore("mednafen_ngp_libretro", "Beetle NeoPop", String(localized: "Accurate Neo Geo Pocket and Pocket Color.", bundle: .module))
    private static let race = RecommendedCore("race_libretro", "RACE", String(localized: "Lighter Neo Geo Pocket core.", bundle: .module))
    private static let dolphinCore = RecommendedCore("dolphin_libretro", "Dolphin", String(localized: "Dolphin as a RetroArch core; the standalone app is more complete.", bundle: .module))
    private static let fbneo = RecommendedCore("fbneo_libretro", "FinalBurn Neo", String(localized: "The reference Neo Geo and arcade emulator.", bundle: .module))
    private static let mameCurrent = RecommendedCore("mame_libretro", "MAME", String(localized: "Current MAME; needs romsets from the same MAME version.", bundle: .module))
    private static let beetlePCE = RecommendedCore("mednafen_pce_libretro", "Beetle PCE", String(localized: "Accurate PC Engine, CD and SuperGrafx.", bundle: .module))
    private static let puaeCD = RecommendedCore("puae_libretro", "PUAE", String(localized: "The Amiga core, set to the CD32 or CDTV for these discs.", bundle: .module))
    private static let amiberryCore = RecommendedCore("amiberry_libretro", "Amiberry", String(localized: "Fast Amiga, CD32 and CDTV core.", bundle: .module))
    private static let ep128Core = RecommendedCore("ep128emu_core_libretro", "ep128emu", String(localized: "Enterprise 64/128 and Videoton TVC.", bundle: .module))
    private static let beetlePCEFast = RecommendedCore("mednafen_pce_fast_libretro", "Beetle PCE Fast", String(localized: "Lighter PC Engine core.", bundle: .module))

    private static let amiarcadiaCore = RecommendedCore("amiarcadia_libretro", "AmiArcadia", String(localized: "Arcadia 2001, Interton VC 4000 and their clones.", bundle: .module))
    private static let jollycvCore = RecommendedCore("jollycv_libretro", "JollyCV", String(localized: "ColecoVision, CreatiVision and My Vision.", bundle: .module))
    private static let pd777Core = RecommendedCore("pd777_libretro", "pd777", String(localized: "The Epoch Cassette Vision.", bundle: .module))
    private static let emuscvCore = RecommendedCore("emuscv_libretro", "EmuSCV", String(localized: "The Epoch Super Cassette Vision.", bundle: .module))
    private static let uzemCore = RecommendedCore("uzem_libretro", "Uzem", String(localized: "The Uzebox open-source console.", bundle: .module))
    private static let lowresnxCore = RecommendedCore("lowresnx_libretro", "LowRes NX", String(localized: "The LowRes NX fantasy console.", bundle: .module))
    private static let lutroCore = RecommendedCore("lutro_libretro", "Lutro", String(localized: "Lua games made for Lutro.", bundle: .module))
    private static let vircon32Core = RecommendedCore("vircon32_libretro", "Vircon32", String(localized: "The Vircon32 fantasy console.", bundle: .module))
    private static let mameRomsets = RecommendedCore("mame_libretro", "MAME", String(localized: "Each game is a MAME romset with its artwork.", bundle: .module))
    private static let applewinCore = RecommendedCore("applewin_libretro", "AppleWin", String(localized: "The Apple II, IIe and IIc.", bundle: .module))
    private static let b2Core = RecommendedCore("b2_libretro", "b2", String(localized: "The BBC Micro.", bundle: .module))
    private static let geartownsCore = RecommendedCore("geartowns_libretro", "GearTowns", String(localized: "The FM Towns and FM Towns Marty.", bundle: .module))
    private static let bkCore = RecommendedCore("bk_libretro", "BK", String(localized: "The Elektronika BK-0010 and BK-0011.", bundle: .module))
    /// MAME running a machine with the game in one of its slots (see `MAMEMachine`).
    private static let mameMachine = RecommendedCore("mame_libretro", "MAME", String(localized: "Runs the machine with the game in its drive or slot. Its MAME set goes in the BIOS folder.", bundle: .module))
    /// The MAME set of `system`'s machine, which MAME needs to start it.
    private static func mameSet(_ system: CanonicalSystemID) -> BIOSRequirement {
        BIOSRequirement(MAMEMachine.machine(for: system)?.biosSetFileName ?? "", required: false, note: "MAME's set for this machine, needed when MAME runs it")
    }
    public static let recommendations: [SystemEmulatorRecommendation] = [
        .init(systemID: .nes, cores: [
            RecommendedCore("mesen_libretro", "Mesen", String(localized: "Most accurate NES core.", bundle: .module)),
            RecommendedCore("nestopia_libretro", "Nestopia UE", String(localized: "Accurate and lighter.", bundle: .module)),
            RecommendedCore("fceumm_libretro", "FCEUmm", String(localized: "Fast, broad mapper support.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),

        .init(systemID: .snes, cores: [
            RecommendedCore("snes9x_libretro", "Snes9x", String(localized: "Accurate and fast — the usual choice.", bundle: .module)),
            RecommendedCore("bsnes_libretro", "bsnes", String(localized: "Cycle-accurate; heavier.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),

        // Snes9x is the core that reads BS-X and Sufami Turbo cartridges.
        .init(systemID: .satellaview, cores: [
            RecommendedCore("snes9x_libretro", "Snes9x", String(localized: "Plays Satellaview broadcasts through the BS-X BIOS.", bundle: .module))
        ], standalone: [], bios: [BIOSRequirement("BS-X.bin", note: "BS-X Japan, Rev 1")], prefersStandalone: false),
        .init(systemID: .sufami, cores: [
            RecommendedCore("snes9x_libretro", "Snes9x", String(localized: "Plays SuFami Turbo cartridges through its BIOS.", bundle: .module))
        ], standalone: [], bios: [BIOSRequirement("STBIOS.bin")], prefersStandalone: false),

        .init(systemID: .genesis, cores: [genesisPlusGX, picoDrive], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .mastersystem, cores: [genesisPlusGX, picoDrive], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .gamegear, cores: [genesisPlusGX, picoDrive], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .segacd, cores: [genesisPlusGX, picoDrive], standalone: [], bios: [
            BIOSRequirement("bios_CD_U.bin", note: "US"),
            BIOSRequirement("bios_CD_E.bin", required: false, note: "Europe"),
            BIOSRequirement("bios_CD_J.bin", required: false, note: "Japan")
        ], prefersStandalone: false),
        .init(systemID: .sega32x, cores: [picoDrive], standalone: [], bios: [], prefersStandalone: false),

        .init(systemID: .psx, cores: [
            RecommendedCore("swanstation_libretro", "SwanStation", String(localized: "DuckStation's engine as a RetroArch core.", bundle: .module)),
            RecommendedCore("mednafen_psx_hw_libretro", "Beetle PSX HW", String(localized: "Very accurate, with upscaling.", bundle: .module)),
            RecommendedCore("pcsx_rearmed_libretro", "PCSX ReARMed", String(localized: "Fast; can run without a BIOS.", bundle: .module))
        ], standalone: [duckStation], bios: [
            BIOSRequirement("scph5501.bin", note: "US", notNeededBy: ["pcsx_rearmed_libretro"]),
            BIOSRequirement("scph5502.bin", required: false, note: "Europe"),
            BIOSRequirement("scph5500.bin", required: false, note: "Japan")
        ], prefersStandalone: true),

        .init(systemID: .gba, cores: [
            RecommendedCore("mgba_libretro", "mGBA", String(localized: "Accurate and fast — the standard GBA core.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("gba_bios.bin", required: false, note: "Improves accuracy")
        ], prefersStandalone: false),

        .init(systemID: .saturn, cores: [
            RecommendedCore("mednafen_saturn_libretro", "Beetle Saturn", String(localized: "Most accurate Saturn core.", bundle: .module)),
            RecommendedCore("yabasanshiro_libretro", "YabaSanshiro", String(localized: "Faster, less accurate.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("sega_101.bin", required: false, note: "Japan; for Japanese games"),
            BIOSRequirement("mpr-17933.bin", note: "US/Europe", notNeededBy: ["yabasanshiro_libretro"])
        ], prefersStandalone: false),

        .init(systemID: .dreamcast, cores: [
            RecommendedCore("flycast_libretro", "Flycast", String(localized: "The Dreamcast core.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("dc/dc_boot.bin", required: false, note: "Flycast can boot most games without it")
        ], prefersStandalone: false),

        .init(systemID: .atari2600, cores: [
            RecommendedCore("stella_libretro", "Stella", String(localized: "The reference Atari 2600 emulator.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .atari5200, cores: [
            RecommendedCore("a5200_libretro", "a5200", String(localized: "Dedicated 5200 core.", bundle: .module)),
            RecommendedCore("atari800_libretro", "Atari800", String(localized: "Atari 8-bit family including 5200.", bundle: .module))
        ], standalone: [], bios: [BIOSRequirement("5200.rom")], prefersStandalone: false),
        .init(systemID: .atari7800, cores: [
            RecommendedCore("prosystem_libretro", "ProSystem", String(localized: "The Atari 7800 core.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("7800 BIOS (U).rom", required: false)
        ], prefersStandalone: false),
        .init(systemID: .atarilynx, cores: [
            RecommendedCore("handy_libretro", "Handy", String(localized: "The reference Lynx emulator.", bundle: .module)),
            RecommendedCore("mednafen_lynx_libretro", "Beetle Lynx", String(localized: "Mednafen's Lynx core.", bundle: .module))
        ], standalone: [], bios: [BIOSRequirement("lynxboot.img")], prefersStandalone: false),
        .init(systemID: .atarijaguar, cores: [
            RecommendedCore("virtualjaguar_libretro", "Virtual Jaguar", String(localized: "The only Jaguar core.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),

        .init(systemID: .pcengine, cores: [beetlePCE, beetlePCEFast], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .pcenginecd, cores: [beetlePCE, beetlePCEFast], standalone: [], bios: [
            BIOSRequirement("syscard3.pce", note: "System Card 3.0")
        ], prefersStandalone: false),
        .init(systemID: .supergrafx, cores: [
            RecommendedCore("mednafen_supergrafx_libretro", "Beetle SuperGrafx", String(localized: "Dedicated SuperGrafx core.", bundle: .module)),
            beetlePCE
        ], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .pcfx, cores: [
            RecommendedCore("mednafen_pcfx_libretro", "Beetle PC-FX", String(localized: "The only PC-FX core.", bundle: .module))
        ], standalone: [], bios: [BIOSRequirement("pcfx.rom")], prefersStandalone: false),

        .init(systemID: .threedo, cores: [
            RecommendedCore("opera_libretro", "Opera", String(localized: "The 3DO core.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("panafz10.bin", note: "Panasonic FZ-10; other 3DO BIOS revisions also work")
        ], prefersStandalone: false),
        .init(systemID: .virtualboy, cores: [
            RecommendedCore("mednafen_vb_libretro", "Beetle VB", String(localized: "The Virtual Boy core.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),

        // FinalBurn Neo's info file lists only its generic arcade database,
        // so the Neo Geo mapping comes from this table.
        .init(systemID: .neogeo, cores: [
            fbneo,
            RecommendedCore("geolith_libretro", "Geolith", String(localized: "Neo Geo only, highly accurate.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("neogeo.zip")
        ], prefersStandalone: false),
        // FinalBurn Neo's info file names only its generic arcade database,
        // so these mappings also come from this table. Its romsets track
        // current MAME's for these boards, which is what most CPS sets are.
        .init(systemID: .cps1, cores: [fbneo, mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .cps2, cores: [fbneo, mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .cps3, cores: [fbneo, mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .gb, cores: [gambatte, sameBoy, gearboy], standalone: [], bios: [BIOSRequirement("gb_bios.bin", required: false, note: "Shows the boot logo")], prefersStandalone: false),
        .init(systemID: .gbc, cores: [gambatte, sameBoy, gearboy], standalone: [], bios: [BIOSRequirement("gbc_bios.bin", required: false, note: "Shows the boot logo")], prefersStandalone: false),
        .init(systemID: .n64, cores: [RecommendedCore("mupen64plus_next_libretro", "Mupen64Plus-Next", String(localized: "Best compatibility, with upscaling.", bundle: .module)), RecommendedCore("parallel_n64_libretro", "ParaLLEl N64", String(localized: "Alternative N64 core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .n64dd, cores: [
            RecommendedCore("mupen64plus_next_libretro", "Mupen64Plus-Next", String(localized: "Reads 64DD disks with the 64DD IPL.", bundle: .module)),
            RecommendedCore("parallel_n64_libretro", "ParaLLEl N64", String(localized: "Also reads 64DD disks, from its own copy of the IPL.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("Mupen64plus/IPL.n64", note: "64DD IPL, for Mupen64Plus-Next", notNeededBy: ["parallel_n64_libretro"]),
            BIOSRequirement("64DD_IPL.bin", note: "The same IPL, for ParaLLEl N64", notNeededBy: ["mupen64plus_next_libretro"])
        ], prefersStandalone: false),
        .init(systemID: .nds, cores: [RecommendedCore("melondsds_libretro", "melonDS DS", String(localized: "Accurate DS and DSi, no BIOS needed.", bundle: .module)), RecommendedCore("desmume_libretro", "DeSmuME", String(localized: "Older, widely compatible DS core.", bundle: .module))], standalone: [], bios: [BIOSRequirement("bios7.bin", required: false, note: "Optional; melonDS DS has a built-in replacement"), BIOSRequirement("bios9.bin", required: false), BIOSRequirement("firmware.bin", required: false)], prefersStandalone: false),
        .init(systemID: .dsiware, cores: [RecommendedCore("melondsds_libretro", "melonDS DS", String(localized: "Runs DSiWare in DSi mode, installing each game on the NAND for the session.", bundle: .module))], standalone: [], bios: [
            BIOSRequirement("dsi_bios7.bin", note: "DSi ARM7 BIOS"),
            BIOSRequirement("dsi_bios9.bin", note: "DSi ARM9 BIOS"),
            BIOSRequirement("dsi_firmware.bin", note: "DSi firmware; melonDS DS takes any name"),
            BIOSRequirement("dsi_nand.bin", note: "DSi system NAND; melonDS DS takes any name")
        ], prefersStandalone: false),
        .init(systemID: .n3ds, cores: [RecommendedCore("azahar_libretro", "Azahar", String(localized: "Citra's actively developed successor.", bundle: .module)), RecommendedCore("panda3ds_libretro", "Panda3DS", String(localized: "Newer, lighter 3DS core.", bundle: .module)), RecommendedCore("citra_libretro", "Citra", String(localized: "The original 3DS core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .gamecube, cores: [dolphinCore], standalone: [dolphin], bios: [], prefersStandalone: true),
        .init(systemID: .wii, cores: [dolphinCore], standalone: [dolphin], bios: [], prefersStandalone: true),
        // Dolphin boots a .wad as it is, installing it for the session.
        .init(systemID: .wiiware, cores: [dolphinCore], standalone: [dolphin], bios: [], prefersStandalone: true),
        .init(systemID: .wiiu, cores: [RecommendedCore("cemu_libretro", "Cemu", String(localized: "The Wii U emulator, as a RetroArch core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .fds, cores: [RecommendedCore("fceumm_libretro", "FCEUmm", String(localized: "Famicom Disk System support built in.", bundle: .module)), RecommendedCore("mesen_libretro", "Mesen", String(localized: "Most accurate NES core, with disk support.", bundle: .module))], standalone: [], bios: [BIOSRequirement("disksys.rom", note: "Famicom Disk System BIOS")], prefersStandalone: false),
        .init(systemID: .pokemini, cores: [RecommendedCore("pokemini_libretro", "PokeMini", String(localized: "The Pokémon Mini core.", bundle: .module))], standalone: [], bios: [BIOSRequirement("bios.min", required: false, note: "A free replacement is built in")], prefersStandalone: false),
        .init(systemID: .gameandwatch, cores: [RecommendedCore("gw_libretro", "Game & Watch", String(localized: "Plays Game & Watch .mgw files.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .sg1000, cores: [genesisPlusGX, RecommendedCore("gearsystem_libretro", "Gearsystem", String(localized: "Accurate Sega 8-bit core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        // A few NAOMI games came in cabinets with a BIOS of their own.
        .init(systemID: .naomi, cores: [flycast], standalone: [], bios: [
            BIOSRequirement("dc/naomi.zip"),
            BIOSRequirement("dc/hod2bios.zip", required: false, note: "The House of the Dead 2"),
            BIOSRequirement("dc/f355bios.zip", required: false, note: "Ferrari F355 Challenge"),
            BIOSRequirement("dc/f355dlx.zip", required: false, note: "Ferrari F355 Challenge, deluxe cabinet"),
            BIOSRequirement("dc/airlbios.zip", required: false, note: "Airline Pilots, deluxe cabinet")
        ], prefersStandalone: false),
        // GD-ROM games boot from the NAOMI BIOS too, NAOMI 2 ones from
        // NAOMI 2's (Flycast picks the one each game needs).
        .init(systemID: .naomigd, cores: [flycast], standalone: [], bios: [
            BIOSRequirement("dc/naomi.zip"),
            BIOSRequirement("dc/naomi2.zip", required: false, note: "NAOMI 2 GD-ROM games")
        ], prefersStandalone: false),
        .init(systemID: .atomiswave, cores: [flycast], standalone: [], bios: [BIOSRequirement("dc/awbios.zip")], prefersStandalone: false),
        .init(systemID: .naomi2, cores: [flycast], standalone: [], bios: [BIOSRequirement("dc/naomi2.zip")], prefersStandalone: false),
        // Keisho is the better Model 1 and 2 emulator; MAME stays the
        // alternative.
        .init(systemID: .model1, cores: [mameCurrent], standalone: [keisho], bios: model1IOBoards, prefersStandalone: true),
        .init(systemID: .model2, cores: [mameCurrent], standalone: [keisho], bios: model1IOBoards, prefersStandalone: true),
        // MAME finds a board's BIOS set (stvbios.zip) beside the games.
        .init(systemID: .stv, cores: [mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        // Odin runs Gaelco's ATV Track board; MAME the other Gaelco games.
        .init(systemID: .gaelco, cores: [mameCurrent], standalone: [odin], bios: [], prefersStandalone: true),
        // MAME's Hikaru driver doesn't play the games, so Odin alone.
        .init(systemID: .hikaru, cores: [], standalone: [odin], bios: hikaruSharedSets, prefersStandalone: true),
        .init(systemID: .namco22, cores: [mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        // MAME looks for the board's BIOS (hng64.zip) beside the games.
        .init(systemID: .neogeo64, cores: [mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        // Each maker's ZN BIOS (cpzn1.zip, coh1000c.zip…) goes beside the games.
        .init(systemID: .zinc, cores: [mameCurrent], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .namco2x6, cores: [], standalone: [pcsx2x6], bios: [
            BIOSRequirement("mame/bios/sys256.zip", required: false, note: "System 256 BIOS, from MAME; System 246 games run on it too. sys246.zip works when it's the only one.")
        ], prefersStandalone: true),
        .init(systemID: .model3, cores: [RecommendedCore("supermodel_libretro", "Supermodel", String(localized: "The Sega Model 3 emulator.", bundle: .module))], standalone: [keisho], bios: [], prefersStandalone: false),
        .init(systemID: .psp, cores: [RecommendedCore("ppsspp_libretro", "PPSSPP", String(localized: "The PSP emulator, with upscaling.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .pspminis, cores: [RecommendedCore("ppsspp_libretro", "PPSSPP", String(localized: "The PSP emulator, with upscaling.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .ps2, cores: [RecommendedCore("pcsx2_libretro", "PCSX2", String(localized: "The reference PS2 emulator, as a RetroArch core.", bundle: .module))], standalone: [pcsx2], bios: [BIOSRequirement("pcsx2/bios/", note: "Any PS2 BIOS dump, in this folder", supportedDumps: ["scph39001.bin", "scph70012.bin", "scph77001.bin", "scph30004r.bin", "scph70004.bin", "scph50000.bin", "scph77000.bin"])], prefersStandalone: false),
        .init(systemID: .ps3, cores: [RecommendedCore("rpcs3_libretro", "RPCS3", String(localized: "RPCS3 as a RetroArch core; the standalone app is the reference.", bundle: .module))], standalone: [rpcs3], bios: [], prefersStandalone: true),
        .init(systemID: .ps4, cores: [], standalone: [shadPS4], bios: [], prefersStandalone: true),
        .init(systemID: .xbox360, cores: [], standalone: [macXenos], bios: [], prefersStandalone: true),
        .init(systemID: .devilutionx, cores: [], standalone: [devilutionX], bios: [], prefersStandalone: true),
        .init(systemID: .chihiro, cores: [], standalone: [xemuChihiro], bios: [
            BIOSRequirement("mame/bios/chihiro.zip", required: false, note: "MAME's Chihiro BIOS: the Xbox BIOS, the media board's flash and the base board's EEPROMs"),
            BIOSRequirement("mcpx_1.0.bin", required: false, note: "The Xbox boot ROM"),
            BIOSRequirement("ver1305.bin", required: false, note: "The network board's firmware, for linked cabinets and network games")
        ], prefersStandalone: true),
        .init(systemID: .xbla, cores: [], standalone: [macXenos], bios: [], prefersStandalone: true),
        .init(systemID: .psvita, cores: [], standalone: [vita3K], bios: [], prefersStandalone: true),
        .init(systemID: .xbox, cores: [], standalone: [xemu], bios: [], prefersStandalone: true),
        .init(systemID: .scummvm, cores: [RecommendedCore("scummvm_libretro", "ScummVM", String(localized: "LucasArts, Sierra and other classic adventures.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .doom, cores: [
            RecommendedCore("prboom_libretro", "PrBoom", String(localized: "DOOM, DOOM II, Final DOOM and their WADs.", bundle: .module)),
            RecommendedCore("uzdoom_libretro", "UZDoom", String(localized: "Modern DOOM engine with PK3 and mod support.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .cannonball, cores: [RecommendedCore("cannonball_libretro", "Cannonball", String(localized: "OutRun rebuilt, from the arcade ROMs beside it.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .cavestory, cores: [RecommendedCore("nxengine_libretro", "NXEngine", String(localized: "Cave Story's engine, rebuilt.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .dinothawr, cores: [RecommendedCore("dinothawr_libretro", "Dinothawr", String(localized: "The free puzzle game, as a core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .ecwolf, cores: [RecommendedCore("ecwolf_libretro", "ECWolf", String(localized: "Wolfenstein 3D and Spear of Destiny.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .reminiscence, cores: [RecommendedCore("reminiscence_libretro", "REminiscence", String(localized: "Flashback's engine, rebuilt.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .doom3, cores: [RecommendedCore("boom3_libretro", "Boom3", String(localized: "DOOM 3, from its pak files.", bundle: .module)), RecommendedCore("boom3_xp_libretro", "Boom3 XP", String(localized: "DOOM 3: Resurrection of Evil.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .j2me, cores: [RecommendedCore("squirreljme_libretro", "SquirrelJME", String(localized: "Java phone games (.jar); many run, not all.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .quake, cores: [RecommendedCore("tyrquake_libretro", "TyrQuake", String(localized: "Quake and its mission packs.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .easyrpg, cores: [RecommendedCore("easyrpg_libretro", "EasyRPG Player", String(localized: "Games made with RPG Maker 2000 and 2003.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .x68000, cores: [RecommendedCore("px68k_libretro", "PX68k", String(localized: "The Sharp X68000 home computer.", bundle: .module))], standalone: [], bios: [BIOSRequirement("keropi/iplrom.dat"), BIOSRequirement("keropi/cgrom.dat"), BIOSRequirement("keropi/iplrom30.dat", required: false, note: "X68030 model")], prefersStandalone: false),
        .init(systemID: .pc88, cores: [RecommendedCore("quasi88_libretro", "QUASI88", String(localized: "The NEC PC-8801 home computer.", bundle: .module))], standalone: [], bios: [BIOSRequirement("quasi88/n88.rom"), BIOSRequirement("quasi88/n88_0.rom"), BIOSRequirement("quasi88/n88_1.rom", required: false), BIOSRequirement("quasi88/n88_2.rom", required: false), BIOSRequirement("quasi88/n88_3.rom", required: false), BIOSRequirement("quasi88/n88n.rom", required: false), BIOSRequirement("quasi88/disk.rom", required: false), BIOSRequirement("quasi88/n88knj1.rom", required: false, note: "Kanji font")], prefersStandalone: false),
        .init(systemID: .pc98, cores: [RecommendedCore("np2kai_libretro", "Neko Project II kai", String(localized: "The NEC PC-9801 home computer.", bundle: .module))], standalone: [], bios: [BIOSRequirement("np2kai/bios.rom", required: false, note: "Without it a built-in replacement runs fewer games"), BIOSRequirement("np2kai/font.bmp", required: false, note: "Japanese font (or FONT.ROM)"), BIOSRequirement("np2kai/itf.rom", required: false), BIOSRequirement("np2kai/sound.rom", required: false)], prefersStandalone: false),
        .init(systemID: .pico8, cores: [RecommendedCore("retro8_libretro", "Retro8", String(localized: "Plays PICO-8 carts (.p8 and .p8.png).", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .tic80, cores: [RecommendedCore("tic80_libretro", "TIC-80", String(localized: "The TIC-80 fantasy console.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .wasm4, cores: [RecommendedCore("wasm4_libretro", "WASM-4", String(localized: "The WASM-4 fantasy console.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .arduboy, cores: [RecommendedCore("arduous_libretro", "Arduous", String(localized: "The Arduboy handheld.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .vic20, cores: [RecommendedCore("vice_xvic_libretro", "VICE xvic", String(localized: "The Commodore VIC-20.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .plus4, cores: [RecommendedCore("vice_xplus4_libretro", "VICE xplus4", String(localized: "The Commodore Plus/4 and 16.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .c128, cores: [RecommendedCore("vice_x128_libretro", "VICE x128", String(localized: "The Commodore 128.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .zx81, cores: [RecommendedCore("81_libretro", "EightyOne", String(localized: "The Sinclair ZX81.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .macintosh, cores: [RecommendedCore("minivmac_libretro", "Mini vMac", String(localized: "The classic 68k Macintosh, System 6 and 7.", bundle: .module))], standalone: [], bios: [BIOSRequirement("MacII.ROM")], prefersStandalone: false),
        .init(systemID: .msx, cores: [RecommendedCore("bluemsx_libretro", "blueMSX", String(localized: "Accurate MSX, MSX2 and MSX2+.", bundle: .module)), RecommendedCore("fmsx_libretro", "fMSX", String(localized: "Lighter MSX core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .dos, cores: [RecommendedCore("dosbox_pure_libretro", "DOSBox Pure", String(localized: "Plays zipped DOS games directly.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .wonderswan, cores: [beetleWonderSwan], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .wonderswancolor, cores: [beetleWonderSwan], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .ngp, cores: [beetleNGP, race], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .ngpc, cores: [beetleNGP, race], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .neogeocd, cores: [RecommendedCore("neocd_libretro", "NeoCD", String(localized: "The Neo Geo CD core.", bundle: .module))], standalone: [], bios: [BIOSRequirement("neocd/neocd.bin", note: "Neo Geo CD BIOS (front or top loader)")], prefersStandalone: false),
        .init(systemID: .atarist, cores: [RecommendedCore("hatari_libretro", "Hatari", String(localized: "The Atari ST, STE, TT and Falcon emulator.", bundle: .module))], standalone: [], bios: [BIOSRequirement("tos.img", note: "Atari TOS ROM")], prefersStandalone: false),
        .init(systemID: .atari800, cores: [RecommendedCore("atari800_libretro", "Atari800", String(localized: "Atari 400/800, XL and XE.", bundle: .module))], standalone: [], bios: [BIOSRequirement("ATARIXL.ROM", required: false, note: "Optional; needed by some XL/XE games"), BIOSRequirement("ATARIBAS.ROM", required: false, note: "Atari BASIC")], prefersStandalone: false),
        .init(systemID: .colecovision, cores: [RecommendedCore("gearcoleco_libretro", "Gearcoleco", String(localized: "Accurate ColecoVision core.", bundle: .module)), RecommendedCore("bluemsx_libretro", "blueMSX", String(localized: "Also runs ColecoVision.", bundle: .module))], standalone: [], bios: [BIOSRequirement("colecovision.rom")], prefersStandalone: false),
        .init(systemID: .intellivision, cores: [RecommendedCore("freeintv_libretro", "FreeIntv", String(localized: "The Intellivision core.", bundle: .module))], standalone: [], bios: [BIOSRequirement("exec.bin", note: "Executive ROM"), BIOSRequirement("grom.bin", note: "Graphics ROM")], prefersStandalone: false),
        .init(systemID: .vectrex, cores: [RecommendedCore("vecx_libretro", "vecx", String(localized: "The Vectrex core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .odyssey2, cores: [RecommendedCore("o2em_libretro", "O2EM", String(localized: "Odyssey² and Videopac.", bundle: .module))], standalone: [], bios: [BIOSRequirement("o2rom.bin")], prefersStandalone: false),
        .init(systemID: .channelf, cores: [RecommendedCore("freechaf_libretro", "FreeChaF", String(localized: "The Channel F core.", bundle: .module))], standalone: [], bios: [BIOSRequirement("sl31253.bin"), BIOSRequirement("sl31254.bin")], prefersStandalone: false),
        .init(systemID: .c64, cores: [RecommendedCore("vice_x64sc_libretro", "VICE x64sc", String(localized: "Accurate Commodore 64.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .amiga, cores: [RecommendedCore("puae_libretro", "PUAE", String(localized: "Amiga 500 to 1200, CD32 and CDTV.", bundle: .module)), amiberryCore], standalone: [], bios: [BIOSRequirement("kick34005.A500", required: false, note: "Kickstart 1.3; without it a free replacement runs fewer games")], prefersStandalone: false),
        .init(systemID: .zxspectrum, cores: [RecommendedCore("fuse_libretro", "Fuse", String(localized: "The ZX Spectrum emulator.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .amstradcpc, cores: [RecommendedCore("cap32_libretro", "Caprice32", String(localized: "The Amstrad CPC core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .mame, cores: [mameCurrent, RecommendedCore("mame2003_plus_libretro", "MAME 2003-Plus", String(localized: "Older, lighter MAME; needs 0.78 romsets.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .fbneo, cores: [fbneo], standalone: [], bios: [], prefersStandalone: false),
        // No libretro core runs Triforce games; Dolphin's own app does.
        .init(systemID: .triforce, cores: [], standalone: [dolphin], bios: [], prefersStandalone: true),

        .init(systemID: .amigacd32, cores: [puaeCD, amiberryCore], standalone: [], bios: [
            BIOSRequirement("kick40060.CD32", note: "CD32 Kickstart 3.1"),
            BIOSRequirement("kick40060.CD32.ext", note: "CD32 extended ROM")
        ], prefersStandalone: false),
        .init(systemID: .cdtv, cores: [puaeCD, amiberryCore], standalone: [], bios: [
            BIOSRequirement("kick34005.A500", note: "Kickstart 1.3"),
            BIOSRequirement("kick34005.CDTV", note: "CDTV extended ROM")
        ], prefersStandalone: false),
        .init(systemID: .gx4000, cores: [RecommendedCore("cap32_libretro", "Caprice32", String(localized: "The Amstrad CPC core, which also runs GX4000 cartridges.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .megaduck, cores: [RecommendedCore("sameduck_libretro", "SameDuck", String(localized: "The Mega Duck core, from SameBoy's authors.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .moto, cores: [RecommendedCore("theodore_libretro", "Theodore", String(localized: "The Thomson MO5, TO7, TO8 and TO9 computers.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .spectravideo, cores: [RecommendedCore("bluemsx_libretro", "blueMSX", String(localized: "Runs the Spectravideo SV-318 and SV-328.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .supervision, cores: [RecommendedCore("potator_libretro", "Potator", String(localized: "The Watara Supervision core.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .x1, cores: [RecommendedCore("x1_libretro", "X Millennium", String(localized: "The Sharp X1 computer.", bundle: .module))], standalone: [], bios: [
            BIOSRequirement("xmil/IPLROM.X1", required: false, note: "IPL ROM; without it a built-in replacement runs fewer games"),
            BIOSRequirement("xmil/IPLROM.X1T", required: false, note: "Font ROM")
        ], prefersStandalone: false),
        .init(systemID: .segapico, cores: [RecommendedCore("picodrive_libretro", "PicoDrive", String(localized: "Runs Sega Pico storyware.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .pet, cores: [RecommendedCore("vice_xpet_libretro", "VICE xpet", String(localized: "The Commodore PET.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .cdi, cores: [
            RecommendedCore("same_cdi_libretro", "SAME CDi", String(localized: "The CD-i core.", bundle: .module))
        ], standalone: [], bios: [
            BIOSRequirement("same_cdi/bios/cdimono1.zip")
        ], prefersStandalone: false),
        .init(systemID: .sgb, cores: [sameBoy, gearboy], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .advision, cores: [mameMachine], standalone: [], bios: [mameSet(.advision)], prefersStandalone: false),
        .init(systemID: .arcadia, cores: [amiarcadiaCore, mameMachine], standalone: [], bios: [mameSet(.arcadia)], prefersStandalone: false),
        .init(systemID: .astrocade, cores: [mameMachine], standalone: [], bios: [mameSet(.astrocade)], prefersStandalone: false),
        .init(systemID: .crvision, cores: [jollycvCore, mameMachine], standalone: [], bios: [mameSet(.crvision)], prefersStandalone: false),
        .init(systemID: .cassettevision, cores: [pd777Core], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .scv, cores: [emuscvCore, mameMachine], standalone: [], bios: [BIOSRequirement("upd7801g.s01", required: false, note: "Optional for EmuSCV"), mameSet(.scv)], prefersStandalone: false),
        .init(systemID: .vc4000, cores: [amiarcadiaCore, mameMachine], standalone: [], bios: [mameSet(.vc4000)], prefersStandalone: false),
        .init(systemID: .pv1000, cores: [mameMachine], standalone: [], bios: [mameSet(.pv1000)], prefersStandalone: false),
        .init(systemID: .supracan, cores: [mameMachine], standalone: [], bios: [mameSet(.supracan)], prefersStandalone: false),
        .init(systemID: .vsmile, cores: [mameMachine], standalone: [], bios: [mameSet(.vsmile)], prefersStandalone: false),
        .init(systemID: .apfm1000, cores: [mameMachine], standalone: [], bios: [mameSet(.apfm1000)], prefersStandalone: false),
        .init(systemID: .socrates, cores: [mameMachine], standalone: [], bios: [mameSet(.socrates)], prefersStandalone: false),
        .init(systemID: .pv2000, cores: [mameMachine], standalone: [], bios: [mameSet(.pv2000)], prefersStandalone: false),
        .init(systemID: .tutor, cores: [mameMachine], standalone: [], bios: [mameSet(.tutor)], prefersStandalone: false),
        .init(systemID: .aquarius, cores: [mameMachine], standalone: [], bios: [mameSet(.aquarius)], prefersStandalone: false),
        .init(systemID: .vg5k, cores: [mameMachine], standalone: [], bios: [mameSet(.vg5k)], prefersStandalone: false),
        .init(systemID: .p2000t, cores: [RecommendedCore("m2000_libretro", "M2000", String(localized: "The Philips P2000T, with its tapes.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .loopy, cores: [mameMachine], standalone: [], bios: [mameSet(.loopy)], prefersStandalone: false),
        .init(systemID: .uzebox, cores: [uzemCore], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .lowresnx, cores: [lowresnxCore], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .lutro, cores: [lutroCore], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .vircon32, cores: [vircon32Core], standalone: [], bios: [BIOSRequirement("StandardBios.v32", required: true, note: "From the Vircon32 release")], prefersStandalone: false),
        .init(systemID: .gamate, cores: [mameMachine], standalone: [], bios: [mameSet(.gamate)], prefersStandalone: false),
        .init(systemID: .gamecom, cores: [mameMachine], standalone: [], bios: [mameSet(.gamecom)], prefersStandalone: false),
        .init(systemID: .gmaster, cores: [mameMachine], standalone: [], bios: [mameSet(.gmaster)], prefersStandalone: false),
        .init(systemID: .gamepock, cores: [mameMachine], standalone: [], bios: [mameSet(.gamepock)], prefersStandalone: false),
        .init(systemID: .lcdgames, cores: [mameRomsets], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .apple2, cores: [applewinCore, mameMachine], standalone: [], bios: [mameSet(.apple2)], prefersStandalone: false),
        .init(systemID: .apple2gs, cores: [mameMachine], standalone: [], bios: [mameSet(.apple2gs)], prefersStandalone: false),
        .init(systemID: .bbcmicro, cores: [b2Core, mameMachine], standalone: [], bios: [mameSet(.bbcmicro)], prefersStandalone: false),
        .init(systemID: .electron, cores: [mameMachine], standalone: [], bios: [mameSet(.electron)], prefersStandalone: false),
        .init(systemID: .atom, cores: [mameMachine], standalone: [], bios: [mameSet(.atom)], prefersStandalone: false),
        .init(systemID: .archimedes, cores: [mameMachine], standalone: [], bios: [mameSet(.archimedes)], prefersStandalone: false),
        .init(systemID: .coco, cores: [mameMachine], standalone: [], bios: [mameSet(.coco)], prefersStandalone: false),
        .init(systemID: .dragon32, cores: [mameMachine], standalone: [], bios: [mameSet(.dragon32)], prefersStandalone: false),
        .init(systemID: .ti99, cores: [mameMachine], standalone: [], bios: [mameSet(.ti99)], prefersStandalone: false),
        .init(systemID: .oricatmos, cores: [mameMachine], standalone: [], bios: [mameSet(.oricatmos)], prefersStandalone: false),
        .init(systemID: .samcoupe, cores: [mameMachine], standalone: [], bios: [mameSet(.samcoupe)], prefersStandalone: false),
        .init(systemID: .fm7, cores: [mameMachine], standalone: [], bios: [mameSet(.fm7)], prefersStandalone: false),
        .init(systemID: .fmtowns, cores: [geartownsCore, mameMachine], standalone: [], bios: [mameSet(.fmtowns)], prefersStandalone: false),
        .init(systemID: .camplynx, cores: [mameMachine], standalone: [], bios: [mameSet(.camplynx)], prefersStandalone: false),
        .init(systemID: .adam, cores: [mameMachine], standalone: [], bios: [mameSet(.adam)], prefersStandalone: false),
        .init(systemID: .bk, cores: [bkCore, mameMachine], standalone: [], bios: [mameSet(.bk)], prefersStandalone: false),
        .init(systemID: .switch, cores: [], standalone: [ryujinx], bios: [
            BIOSRequirement("switch/prod.keys", note: "Dumped from your own Switch"),
            BIOSRequirement("switch/title.keys", required: false, note: "Dumped from your own Switch")
        ], prefersStandalone: true),
        .init(systemID: .gametank, cores: [RecommendedCore("gametank_libretro", "GameTank", String(localized: "The GameTank open-source 8-bit console.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .playdia, cores: [RecommendedCore("playdiaemu_libretro", "PlaydiaEmu", String(localized: "The Bandai Playdia interactive CD console.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .enterprise, cores: [ep128Core], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .tvc, cores: [ep128Core], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .commanderx16, cores: [RecommendedCore("x16emu_libretro", "X16emu", String(localized: "The Commander X16 retro computer.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .dice, cores: [RecommendedCore("dice_libretro", "DICE", String(localized: "Discrete-logic 1970s arcade games.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .vemulator, cores: [RecommendedCore("vemulator_libretro", "VeMUlator", String(localized: "Sega Dreamcast VMU minigames.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .gong, cores: [RecommendedCore("gong_libretro", "Gong", String(localized: "Classic Pong.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .studio2, cores: [mameMachine], standalone: [], bios: [mameSet(.studio2)], prefersStandalone: false),
        .init(systemID: .pcw, cores: [mameMachine], standalone: [], bios: [mameSet(.pcw)], prefersStandalone: false),
        .init(systemID: .gp32, cores: [mameMachine], standalone: [], bios: [mameSet(.gp32)], prefersStandalone: false),
        .init(systemID: .tvgames, cores: [mameRomsets], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .laseractive, cores: [], standalone: [ares], bios: [], prefersStandalone: true),
        .init(systemID: .ngage, cores: [], standalone: [eka2l1], bios: [], prefersStandalone: true),
        .init(systemID: .zc210, cores: [], standalone: [zquestClassic], bios: [], prefersStandalone: true),
        .init(systemID: .vpinball, cores: [], standalone: [vpinball], bios: [], prefersStandalone: true),
        .init(systemID: .daphne, cores: [RecommendedCore("dirksimple_libretro", "DirkSimple", String(localized: "Laserdisc arcade games such as Dragon's Lair.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .quake2, cores: [
            RecommendedCore("vitaquake2_libretro", "vitaQuake 2", String(localized: "Quake II.", bundle: .module)),
            RecommendedCore("vitaquake2-rogue_libretro", "vitaQuake 2: Ground Zero", String(localized: "Quake II: Ground Zero.", bundle: .module)),
            RecommendedCore("vitaquake2-xatrix_libretro", "vitaQuake 2: The Reckoning", String(localized: "Quake II: The Reckoning.", bundle: .module)),
            RecommendedCore("vitaquake2-zaero_libretro", "vitaQuake 2: Zaero", String(localized: "Quake II: Zaero.", bundle: .module))
        ], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .quake3, cores: [RecommendedCore("vitaquake3_libretro", "vitaQuake 3", String(localized: "Quake III Arena.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .eduke32, cores: [RecommendedCore("eduke32_libretro", "EDuke32", String(localized: "Duke Nukem 3D and Build engine games.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .mrboom, cores: [RecommendedCore("mrboom_libretro", "MrBoom", String(localized: "8-player Bomberman clone.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .superbroswar, cores: [RecommendedCore("superbroswar_libretro", "Super Mario War", String(localized: "Multiplayer Mario-themed arena game.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .xrick, cores: [RecommendedCore("xrick_libretro", "XRick", String(localized: "Rick Dangerous engine.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .bennugd, cores: [RecommendedCore("bennugd_libretro", "BennuGD", String(localized: "Games made with BennuGD.", bundle: .module))], standalone: [], bios: [], prefersStandalone: false),
        .init(systemID: .flash, cores: [], standalone: [ruffle], bios: [], prefersStandalone: true),
        .init(systemID: .love, cores: [], standalone: [love], bios: [], prefersStandalone: true)
    ]

    public static func recommendation(for systemID: CanonicalSystemID) -> SystemEmulatorRecommendation? {
        recommendations.first { $0.systemID == systemID.baseSystem }
    }

    /// Every system whose catalog entry lists `coreIdentifier` — used so a
    /// multi-system core (Genesis Plus GX runs Genesis, Master System, Game
    /// Gear and Sega CD) shows up under all of them, not just the one
    /// system its `.info` file names.
    public static func systems(forCore coreIdentifier: String) -> [CanonicalSystemID] {
        recommendations.filter { $0.cores.contains { $0.coreIdentifier == coreIdentifier } }.map(\.systemID)
    }
}
