import Foundation
import Testing
@testable import AtticEmulation
@testable import AtticModels

struct SystemSettingsSupportTests {
    @Test func offersWhatTheEmulatorCanDo() {
        let snes = SystemSettingsSupport.settings(for: .snes, backend: .retroArch(coreIdentifier: "snes9x_libretro"))
        #expect(snes == [.look, .integerScaling, .bezels, .runAhead, .rewind, .resume])

        let psxCore = SystemSettingsSupport.settings(for: .psx, backend: .retroArch(coreIdentifier: "swanstation_libretro"))
        #expect(psxCore == [.look, .integerScaling, .bezels, .internalResolution, .widescreen, .geometryCorrection, .resume])

        #expect(SystemSettingsSupport.settings(for: .psx, backend: .duckStation) == [.internalResolution, .widescreen, .geometryCorrection, .rewind])
        #expect(SystemSettingsSupport.settings(for: .gamecube, backend: .dolphin) == [.internalResolution, .widescreen])
        #expect(SystemSettingsSupport.settings(for: .psx, backend: .other).isEmpty)
    }

    @Test func handheldsGetTheLCDLook() {
        #expect(SystemSettingsSupport.looks(for: .gba).contains(.lcd))
        #expect(!SystemSettingsSupport.looks(for: .snes).contains(.lcd))
    }

    @Test func defaultSettingsChangeNothing() {
        let settings = SystemSettings()
        #expect(SystemSettingsSupport.retroArchConfig(settings, system: .snes).isEmpty)
        #expect(SystemSettingsSupport.coreOptions(settings, core: "swanstation_libretro").isEmpty)
        #expect(SystemSettingsSupport.dolphinArguments(settings).isEmpty)
        #expect(SystemSettingsSupport.duckStationSettings(settings).allSatisfy { $0.value == nil })
    }

    @Test func retroArchConfigCoversPictureAndGameplay() {
        var settings = SystemSettings()
        settings.look = .crt
        settings.integerScaling = true
        settings.runAheadFrames = 1
        settings.rewind = true
        settings.resume = true
        let config = Dictionary(uniqueKeysWithValues: SystemSettingsSupport.retroArchConfig(settings, system: .snes).map { ($0.key, $0.value) })
        #expect(config == [
            "video_shader_enable": "true",
            "video_scale_integer": "true",
            "run_ahead_enabled": "true",
            "run_ahead_frames": "1",
            "run_ahead_secondary_instance": "true",
            "rewind_enable": "true",
            "savestate_auto_save": "true",
            "savestate_auto_load": "true"
        ])
    }

    @Test func threeDSystemsNeverGetRewindOrRunAhead() {
        var settings = SystemSettings()
        settings.runAheadFrames = 2
        settings.rewind = true
        #expect(SystemSettingsSupport.retroArchConfig(settings, system: .n64).isEmpty)
    }

    @Test func coreOptionsUseEachCoresOwnValues() {
        var settings = SystemSettings()
        settings.internalResolution = 4
        settings.widescreen = true
        settings.geometryCorrection = true
        #expect(SystemSettingsSupport.coreOptions(settings, core: "mednafen_psx_hw_libretro") == [
            "beetle_psx_hw_internal_resolution": "4x",
            "beetle_psx_hw_widescreen_hack": "enabled",
            "beetle_psx_hw_pgxp_mode": "memory only"
        ])
        #expect(SystemSettingsSupport.coreOptions(settings, core: "flycast_libretro") == [
            "reicast_internal_resolution": "2560x1920",
            "reicast_widescreen_hack": "enabled"
        ])
        settings.internalResolution = 1
        #expect(SystemSettingsSupport.coreOptions(settings, core: "pcsx2_libretro")["pcsx2_upscale_multiplier"] == "1x (Native)")
    }

    @Test func everyCoreOptionHasADefault() {
        var settings = SystemSettings()
        settings.internalResolution = 2
        settings.widescreen = true
        settings.geometryCorrection = true
        settings.unlimitedSprites = true
        settings.lcdColors = true
        for core in SystemSettingsSupport.coreOptions.keys {
            for key in SystemSettingsSupport.coreOptions(settings, core: core).keys {
                #expect(SystemSettingsSupport.coreOptionDefault(key) != nil, "\(key) has no default")
            }
        }
    }

    @Test func dolphinOverridesAreForThisRunOnly() {
        var settings = SystemSettings()
        settings.internalResolution = 3
        settings.widescreen = false
        #expect(SystemSettingsSupport.dolphinArguments(settings) == [
            "-C", "GFX.Settings.InternalResolution=3", "-C", "GFX.Settings.wideScreenHack=False"
        ])
    }
}

struct RetroLookTests {
    @Test func retroLookFillsOnlySystemsLeftOnDefault() {
        let empty = SystemSettings()
        #expect(SystemSettingsSupport.effective(empty, system: .snes, retroLookByDefault: true).look == .crt)
        #expect(SystemSettingsSupport.effective(empty, system: .neogeo, retroLookByDefault: true).look == .crt)
        #expect(SystemSettingsSupport.effective(empty, system: .gba, retroLookByDefault: true).look == .lcd)
        #expect(SystemSettingsSupport.effective(empty, system: .psx, retroLookByDefault: true).look == nil)
        #expect(SystemSettingsSupport.effective(empty, system: .snes, retroLookByDefault: false).look == nil)

        var chosen = SystemSettings()
        chosen.look = .sharp
        #expect(SystemSettingsSupport.effective(chosen, system: .snes, retroLookByDefault: true).look == .sharp)
        chosen = SystemSettings()
        chosen.shaderPreset = "crt/crt-royale.slangp"
        #expect(SystemSettingsSupport.effective(chosen, system: .snes, retroLookByDefault: true).look == nil)
    }

    @Test func aPresetTurnsShadersOn() {
        var settings = SystemSettings()
        settings.shaderPreset = "crt/crt-royale.slangp"
        #expect(SystemSettingsSupport.retroArchConfig(settings, system: .snes).contains { $0 == ("video_shader_enable", "true") })
    }
}

struct ShaderLibraryTests {
    @Test func listsPresetsByFolderWithoutBuildingBlocks() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "ShaderLibraryTests-\(UUID().uuidString)")
        for path in ["crt/crt-geom.slangp", "crt/crt-easymode.slangp", "crt/shaders/crt-geom.slang", "handheld/lcd-grid-v2.slangp",
                     "presets/crt-plus-signal/my-preset.slangp", "test/format.slangp", "include/x.slangp", "bilinear.slangp"] {
            let file = root.appending(path: path)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try "".write(to: file, atomically: true, encoding: .utf8)
        }
        let groups = ShaderLibrary.presets(in: root)
        #expect(groups.map(\.folder) == ["", "crt", "handheld", "presets"])
        #expect(groups[1].presets.map(\.relativePath) == ["crt/crt-easymode.slangp", "crt/crt-geom.slangp"])
        #expect(groups[3].presets.first?.name == "crt-plus-signal/my-preset")
    }

    @Test func recommendedShadersAreThoseInThePackAHandheldsFirst() {
        let all = RecommendedShader.suggestions(in: [], forHandheld: false)
        #expect(all.flatMap(\.shaders).count == RecommendedShader.allCases.count)
        #expect(all.first?.kind == .tv)
        #expect(RecommendedShader.suggestions(in: [], forHandheld: true).first?.kind == .handheld)
        // An older pack without the others.
        let pack = [ShaderPresetGroup(folder: "crt", presets: [ShaderPreset(relativePath: "crt/crt-geom.slangp")])]
        #expect(RecommendedShader.suggestions(in: pack, forHandheld: true).flatMap(\.shaders) == [.curvedCRT])
    }

    @Test func everyRecommendedShaderHasAnExamplePicture() {
        let examples = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Attic/Resources/ShaderExamples")
        for shader in RecommendedShader.allCases {
            #expect(FileManager.default.fileExists(atPath: examples.appending(path: "\(shader.exampleName).heic").path), "\(shader): run tools/shader-examples.sh")
        }
    }

    @Test func anUpdateNeedsANewerCommitThatsBeenBuilt() {
        let installed = Date(timeIntervalSince1970: 1000)
        #expect(ShaderPackUpdateChecker.isUpdateAvailable(installedBuild: installed, latestCommit: Date(timeIntervalSince1970: 2000), latestBuild: Date(timeIntervalSince1970: 3000)))
        // Rebuilt nightly, but nothing new.
        #expect(!ShaderPackUpdateChecker.isUpdateAvailable(installedBuild: installed, latestCommit: Date(timeIntervalSince1970: 500), latestBuild: Date(timeIntervalSince1970: 3000)))
        // Committed, not built yet.
        #expect(!ShaderPackUpdateChecker.isUpdateAvailable(installedBuild: installed, latestCommit: Date(timeIntervalSince1970: 2000), latestBuild: Date(timeIntervalSince1970: 1500)))
    }

    @Test func readsDatesFromGitHubAndTheBuildbot() {
        let json = #"[{"sha":"abc","commit":{"committer":{"name":"x","date":"2026-10-08T18:05:19Z"}}}]"#
        #expect(ShaderPackUpdateChecker.latestCommitDate(inCommitsResponse: Data(json.utf8)) == ISO8601DateFormatter().date(from: "2026-10-08T18:05:19Z"))
        #expect(ShaderPackUpdateChecker.buildDate(lastModified: "Sun, 11 Oct 2026 23:42:15 GMT") == ISO8601DateFormatter().date(from: "2026-10-11T23:42:15Z"))
    }
}

struct SystemSettingsLaunchTests {
    private let folder: EmulationFolder

    init() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "SystemSettingsTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        folder = EmulationFolder(root: root.appending(path: "Emulation"))
    }

    private func retroArchConfig() throws -> [String: String] {
        EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchConfigFile, encoding: .utf8))
    }

    /// What RetroArch does on exit: saves the appended settings into its
    /// main config.
    private func simulateRetroArchSavingOnExit() throws {
        var config = (try? retroArchConfig()) ?? [:]
        config.merge(EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchPathsConfigFile, encoding: .utf8))) { $1 }
        try config.map { "\($0.key) = \"\($0.value)\"" }.joined(separator: "\n").write(to: folder.retroArchConfigFile, atomically: true, encoding: .utf8)
    }

    @Test func aSettingGoesBackToTheUsersOwnValueOnAnotherSystem() throws {
        try folder.createStructure()
        try "video_scale_integer = \"true\"\n".write(to: folder.retroArchConfigFile, atomically: true, encoding: .utf8)

        var gba = SystemSettings()
        gba.integerScaling = false
        _ = try folder.prepareRetroArchLaunch(for: .gba, systemSettings: gba)
        try simulateRetroArchSavingOnExit()
        #expect(try retroArchConfig()["video_scale_integer"] == "false")

        // A system with no setting of its own gets the user's value back.
        _ = try folder.prepareRetroArchLaunch(for: .snes)
        let appended = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchPathsConfigFile, encoding: .utf8))
        #expect(appended["video_scale_integer"] == "true")
    }

    /// The game's bezel for its launch only: the next game without one
    /// gets the user's own overlay settings back.
    @Test func aBezelIsShownForItsGameOnly() throws {
        try folder.createStructure()
        try "video_fullscreen = \"true\"\nvideo_scale_integer = \"true\"\n".write(to: folder.retroArchConfigFile, atomically: true, encoding: .utf8)
        let bezel = folder.root.appending(path: "Media/snes/bezels/Game.png")
        _ = try folder.prepareRetroArchLaunch(for: .snes, bezel: bezel)
        var appended = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchPathsConfigFile, encoding: .utf8))
        #expect(appended["input_overlay_enable"] == "true")
        let overlay = try #require(appended["input_overlay"])
        #expect(try String(contentsOfFile: overlay, encoding: .utf8).contains("overlay0_overlay = \"\(bezel.path)\""))
        #expect(appended["video_scale_integer"] == "false")
        try simulateRetroArchSavingOnExit()

        _ = try folder.prepareRetroArchLaunch(for: .snes)
        appended = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchPathsConfigFile, encoding: .utf8))
        #expect(appended["input_overlay_enable"] == "false")
        #expect(appended["video_scale_integer"] == "true")

        // Turned off for the system: no bezel even when there's one.
        var off = SystemSettings()
        off.bezels = false
        _ = try folder.prepareRetroArchLaunch(for: .snes, systemSettings: off, bezel: bezel)
        appended = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchPathsConfigFile, encoding: .utf8))
        #expect(appended["input_overlay_enable"] != "true")

        // In a window, the bezel wouldn't line up.
        try "video_fullscreen = \"false\"\n".write(to: folder.retroArchConfigFile, atomically: true, encoding: .utf8)
        _ = try folder.prepareRetroArchLaunch(for: .snes, bezel: bezel)
        appended = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchPathsConfigFile, encoding: .utf8))
        #expect(appended["input_overlay_enable"] != "true")
    }

    @Test func aBezelFitsWhenItsWindowIsWhereTheGameIsDrawn() {
        let sixteenByNine = 16.0 / 9
        // The Bezel Project's: a 4:3 window, full height, in the middle.
        #expect(SystemSettingsSupport.bezelFits(window: CGRect(x: 0.125, y: 0, width: 0.75, height: 1), screenAspect: sixteenByNine))
        // The NES's, a little inside the picture: it hides the overscan.
        #expect(SystemSettingsSupport.bezelFits(window: CGRect(x: 0.141, y: 0.017, width: 0.719, height: 0.967), screenAspect: sixteenByNine))
        // A vertical arcade game's.
        #expect(SystemSettingsSupport.bezelFits(window: CGRect(x: 0.289, y: 0, width: 0.422, height: 1), screenAspect: sixteenByNine))
        // A handheld's small screen.
        #expect(!SystemSettingsSupport.bezelFits(window: CGRect(x: 0.3, y: 0.25, width: 0.4, height: 0.5), screenAspect: sixteenByNine))
        // A 4:3 window on a 16:10 display, where the game is drawn wider.
        #expect(!SystemSettingsSupport.bezelFits(window: CGRect(x: 0.125, y: 0, width: 0.75, height: 1), screenAspect: 16.0 / 10))
    }

    @Test func aValueTheUserChangedInRetroArchIsLeftAlone() {
        let owned = ["rewind_enable": EmulationFolder.OwnedValue(written: "true", original: "false")]
        let result = EmulationFolder.reconcileKeepingOriginals(
            desired: [], owned: owned, current: ["rewind_enable": "false"], fallback: { _ in nil }
        )
        #expect(result.write.isEmpty)
        #expect(result.owned.isEmpty)
    }

    /// RetroArch saves the overlay Attic set as "~/…": still Attic's, so the
    /// user's own overlay comes back.
    @Test func aPathRetroArchSavedUnderTheHomeFolderIsStillAttics() {
        let written = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Emulation/attic-bezel.cfg").path
        let owned = ["input_overlay": EmulationFolder.OwnedValue(written: written, original: "")]
        let current = ["input_overlay": "~/Emulation/attic-bezel.cfg"]
        let restored = EmulationFolder.reconcileKeepingOriginals(desired: [], owned: owned, current: current, fallback: { _ in nil })
        #expect(restored.write.map(\.value) == [""])
        let again = EmulationFolder.reconcileKeepingOriginals(desired: [("input_overlay", written)], owned: owned, current: current, fallback: { _ in nil })
        #expect(again.owned["input_overlay"]?.original == "")
    }

    @Test func coreOptionsAreSetAndPutBack() throws {
        try folder.createStructure()
        var psx = SystemSettings()
        psx.internalResolution = 4
        try folder.setSystemCoreOptions(psx, core: "swanstation_libretro")
        var options = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchCoreOptionsFile, encoding: .utf8))
        #expect(options["swanstation_GPU_ResolutionScale"] == "4")

        try folder.setSystemCoreOptions(SystemSettings(), core: "snes9x_libretro")
        options = EmulationFolder.parseRetroArchConfig(try String(contentsOf: folder.retroArchCoreOptionsFile, encoding: .utf8))
        #expect(options["swanstation_GPU_ResolutionScale"] == "1")
    }

    @Test func duckStationGetsSystemSettingsAndLosesThemAgain() throws {
        var psx = SystemSettings()
        psx.internalResolution = 4
        psx.widescreen = true
        _ = try folder.prepareStandaloneLaunch(of: EmulatorCatalog.duckStation, for: .psx, systemSettings: psx)
        let file = folder.configHome(for: EmulatorCatalog.duckStation).appending(path: "Library/Application Support/DuckStation/settings.ini")
        var ini = IniFile(contents: try String(contentsOf: file, encoding: .utf8))
        #expect(ini.value(section: "GPU", key: "ResolutionScale") == "4")
        #expect(ini.value(section: "GPU", key: "WidescreenHack") == "true")
        #expect(ini.value(section: "Display", key: "AspectRatio") == "16:9")

        _ = try folder.prepareStandaloneLaunch(of: EmulatorCatalog.duckStation, for: .psx)
        ini = IniFile(contents: try String(contentsOf: file, encoding: .utf8))
        #expect(ini.value(section: "GPU", key: "ResolutionScale") == nil)
        #expect(ini.value(section: "Display", key: "AspectRatio") == nil)
    }

    @Test func shaderArgumentsNeedAPresetExceptToTurnShadersOff() throws {
        func arguments(_ look: SystemSettings.Look?) -> [String] {
            var settings = SystemSettings()
            settings.look = look
            return folder.retroArchShaderArguments(for: settings)
        }
        #expect(arguments(nil).isEmpty)
        #expect(arguments(SystemSettings.Look.none) == ["--set-shader", ""])
        #expect(arguments(.crt).isEmpty)

        let preset = folder.retroArchShadersDirectory.appending(path: "crt/crt-easymode.slangp")
        try FileManager.default.createDirectory(at: preset.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "".write(to: preset, atomically: true, encoding: .utf8)
        #expect(arguments(.crt) == ["--set-shader", preset.path])
    }

    @Test func aChosenPresetWinsOverTheLook() throws {
        let preset = folder.retroArchShadersDirectory.appending(path: "crt/crt-royale.slangp")
        try FileManager.default.createDirectory(at: preset.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "".write(to: preset, atomically: true, encoding: .utf8)
        var settings = SystemSettings()
        settings.look = SystemSettings.Look.none
        settings.shaderPreset = "crt/crt-royale.slangp"
        #expect(folder.retroArchShaderArguments(for: settings) == ["--set-shader", preset.path])

        // The user's own file, anywhere.
        settings.shaderPreset = preset.path
        #expect(folder.retroArchShaderArguments(for: settings) == ["--set-shader", preset.path])
        settings.shaderPreset = "/nowhere/missing.slangp"
        #expect(folder.retroArchShaderArguments(for: settings).isEmpty)
    }

    @Test func shaderPackInfoRoundTrips() throws {
        try FileManager.default.createDirectory(at: folder.retroArchShadersDirectory, withIntermediateDirectories: true)
        let build = Date(timeIntervalSince1970: 1_800_000_000)
        try folder.setShaderPackInfo(.init(build: build))
        #expect(folder.shaderPackInfo?.build == build)
    }

    @Test func defaultsAreTheUsersOwnValuesNotAttics() throws {
        try folder.createStructure()
        try "video_scale_integer = \"true\"\nrewind_enable = \"false\"\n".write(to: folder.retroArchConfigFile, atomically: true, encoding: .utf8)
        try "swanstation_GPU_ResolutionScale = \"3\"\n".write(to: folder.retroArchCoreOptionsFile, atomically: true, encoding: .utf8)

        let backend = SystemSettingsBackend.retroArch(coreIdentifier: "swanstation_libretro")
        var defaults = folder.currentDefaults(for: backend)
        #expect(defaults.integerScaling == true)
        #expect(defaults.rewind == false)
        #expect(defaults.runAheadFrames == 0)
        #expect(defaults.internalResolution == 3)
        #expect(defaults.widescreen == false)

        // While Attic's own value is in RetroArch's config, Default still
        // means the user's.
        var gba = SystemSettings()
        gba.integerScaling = false
        _ = try folder.prepareRetroArchLaunch(for: .gba, systemSettings: gba)
        try "video_scale_integer = \"false\"\n".write(to: folder.retroArchConfigFile, atomically: true, encoding: .utf8)
        defaults = folder.currentDefaults(for: backend)
        #expect(defaults.integerScaling == true)
    }

    @Test func duckStationAndDolphinDefaultsComeFromTheirFiles() throws {
        let duckStation = folder.configHome(for: EmulatorCatalog.duckStation).appending(path: "Library/Application Support/DuckStation/settings.ini")
        try FileManager.default.createDirectory(at: duckStation.deletingLastPathComponent(), withIntermediateDirectories: true)
        try "[GPU]\nResolutionScale = 4\n".write(to: duckStation, atomically: true, encoding: .utf8)
        let duck = folder.currentDefaults(for: .duckStation)
        #expect(duck.internalResolution == 4)
        #expect(duck.widescreen == false)

        let gfx = folder.root.appending(path: "GFX.ini")
        try "[Settings]\nwideScreenHack = True\n".write(to: gfx, atomically: true, encoding: .utf8)
        let dolphin = folder.currentDefaults(for: .dolphin, dolphinGFXFile: gfx)
        #expect(dolphin.internalResolution == 1)
        #expect(dolphin.widescreen == true)
    }

    @Test func extraArgumentsGoBeforeTheCore() {
        let core = URL(fileURLWithPath: "/cores/snes9x_libretro.dylib")
        let rom = URL(fileURLWithPath: "/roms/game.sfc")
        #expect(RetroArchLauncher.buildArguments(coreDylibURL: core, romURL: rom, extraArguments: ["--set-shader", ""])
            == ["--set-shader", "", "-L", core.path, rom.path])
    }
}

@Suite struct BIOSRequirementTests {
    @Test func coreWithItsOwnBIOSMakesRequiredFilesOptional() throws {
        let psx = try #require(EmulatorCatalog.recommendation(for: .psx))
        #expect(psx.bios(forCore: "swanstation_libretro").first { $0.fileName == "scph5501.bin" }?.required == true)
        let rearmed = try #require(psx.bios(forCore: "pcsx_rearmed_libretro").first { $0.fileName == "scph5501.bin" })
        #expect(!rearmed.required)
        #expect(rearmed.note?.contains("US") == true)
    }

    @Test func noCoreKeepsTheCatalogList() throws {
        let saturn = try #require(EmulatorCatalog.recommendation(for: .saturn))
        #expect(saturn.bios(forCore: nil) == saturn.bios)
        #expect(saturn.bios(forCore: "yabasanshiro_libretro").allSatisfy { !$0.required })
    }
}

@Suite struct BIOSFolderRequirementTests {
    @Test func folderRequirementNeedsAFileInside() throws {
        let bios = FileManager.default.temporaryDirectory.appending(path: "bios-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: bios) }
        let requirement = BIOSRequirement("pcsx2/bios/")
        #expect(requirement.isFolder)
        #expect(!requirement.isPresent(in: bios))
        let folder = bios.appending(path: "pcsx2/bios")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: ".DS_Store"))
        #expect(!requirement.isPresent(in: bios))
        try Data([1]).write(to: folder.appending(path: "SCPH-39001.bin"))
        #expect(requirement.isPresent(in: bios))
    }

    @Test func ps2NeedsABIOSAndOffersPCSX2() throws {
        let ps2 = try #require(EmulatorCatalog.recommendation(for: .ps2))
        #expect(ps2.cores.map(\.coreIdentifier) == ["pcsx2_libretro"])
        #expect(ps2.standalone.map(\.id) == ["pcsx2"])
        #expect(ps2.bios(forCore: "pcsx2_libretro").allSatisfy { $0.required })
    }
}

@Suite struct PS2BIOSPlacementTests {
    @Test func movesPS2DumpsAndTheirCompanionsButNotPlayStationOnes() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "ps2bios-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = EmulationFolder(root: root)
        try FileManager.default.createDirectory(at: folder.bios, withIntermediateDirectories: true)
        try Data(count: 4 * 1024 * 1024).write(to: folder.bios.appending(path: "SCPH39001.bin"))
        try Data(count: 4).write(to: folder.bios.appending(path: "SCPH39001.MEC"))
        try Data(count: 1024).write(to: folder.bios.appending(path: "scph39001.nvm"))
        try Data(count: 512 * 1024).write(to: folder.bios.appending(path: "scph5501.bin"))

        #expect(folder.movePS2BIOSIntoPlace() == ["SCPH39001.bin"])
        let moved = try FileManager.default.contentsOfDirectory(atPath: folder.ps2BIOS.path).sorted()
        #expect(moved == ["SCPH39001.MEC", "SCPH39001.bin", "scph39001.nvm"])
        #expect(FileManager.default.fileExists(atPath: folder.bios.appending(path: "scph5501.bin").path))
        #expect(BIOSRequirement("pcsx2/bios/").isPresent(in: folder.bios))
        #expect(folder.movePS2BIOSIntoPlace().isEmpty)
    }
}

@Suite struct BIOSFileStatusTests {
    @Test func folderRequirementListsFoundThenMissingDumps() throws {
        let bios = FileManager.default.temporaryDirectory.appending(path: "biosrows-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: bios) }
        let requirement = BIOSRequirement("pcsx2/bios/", supportedDumps: ["scph39001.bin", "scph30004r.bin"])

        let none = [requirement].statuses(in: bios)
        #expect(none.map(\.fileName) == ["scph39001.bin", "scph30004r.bin"])
        #expect(none.allSatisfy { !$0.isPresent && $0.required })

        let folder = bios.appending(path: "pcsx2/bios")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in ["SCPH30004R.bin", "SCPH30004R.MEC", "ps2-0230a-20080220.bin"] {
            try Data([1]).write(to: folder.appending(path: name))
        }
        let some = [requirement].statuses(in: bios)
        #expect(some.map(\.fileName) == ["ps2-0230a-20080220.bin", "SCPH30004R.bin", "scph39001.bin"])
        #expect(some.map(\.isPresent) == [true, true, false])
        #expect(!some[2].required)
    }

    @Test func fileRequirementIsOneRow() {
        let rows = [BIOSRequirement("scph5501.bin", note: "US")].statuses(in: URL(fileURLWithPath: "/nonexistent"))
        #expect(rows.map(\.fileName) == ["scph5501.bin"])
        #expect(rows.first?.isPresent == false && rows.first?.required == true && rows.first?.note == "US")
        #expect(rows.first?.expectedURL?.path == "/nonexistent/scph5501.bin")
    }
}
