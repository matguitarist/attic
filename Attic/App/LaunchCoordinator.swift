import AppKit
import Foundation
import Observation
import SwiftData
import AtticModels
import AtticPersistence
import AtticEmulation
import AtticLibraryScanning
import ArchiveKit
import ProcessKit
import SteamKit

/// Resolves a game's launch target (per-game override, else per-system
/// default, via `LaunchTargetResolution`) and runs it through whichever
/// launcher applies, then records the session.
@Observable
@MainActor
final class LaunchCoordinator {
    enum State: Equatable {
        case idle
        case launching
        case running(gameID: PersistentIdentifier)
        case failed(String)
    }

    private(set) var state: State = .idle
    /// What's being done before a game can start, when it takes a while
    /// (a System 246 disc converted for PCSX2x6).
    private(set) var preparation: String?

    /// A game held back because its emulator's BIOS isn't there: launching
    /// would only crash or hang the emulator. Shown as an alert.
    struct MissingBIOS: Identifiable {
        let id = UUID()
        let game: Game
        let systemName: String
        let fileNames: [String]
        /// "Any model works, for example scph39001.bin, …", when Attic knows which dumps do.
        let supportedDumps: String?
        /// Where the files go: the first missing one's folder.
        let folder: URL
    }
    var missingBIOS: MissingBIOS?

    /// A game the emulator couldn't run, by what it printed (MAME's missing
    /// chips). Shown as an alert once the emulator has closed.
    struct FailedLaunch: Identifiable {
        let id = UUID()
        let game: Game
        let problem: LaunchProblem
    }
    var failedLaunch: FailedLaunch?
    private var currentSession: RunningGameSession?
    private let zippedROMExtractor = ZippedROMExtractor()

    /// Settings › Controller. Applied by configuring each emulator at
    /// launch — RetroArch's binds and quit combo, DuckStation's PowerOff
    /// hotkey — since emulators own the controller while a game runs.
    private let controllerSettingsStore: ControllerSettingsStore

    init(controllerSettingsStore: ControllerSettingsStore) {
        self.controllerSettingsStore = controllerSettingsStore
    }

    /// `checkingBIOS: false` is "Play Anyway" from the missing-BIOS alert,
    /// for dumps named differently from what Attic looks for.
    /// `saveState` starts the game from that save state (RetroArch only).
    func play(game: Game, retroArchStore: RetroArchSettingsStore, checkingBIOS: Bool = true, from saveState: SaveState? = nil) {
        guard state == .idle || isFailed else { return }

        if CanonicalSystemID(game.systemCanonicalID) == .steam {
            playThroughSteam(game)
            return
        }
        if CanonicalSystemID(game.systemCanonicalID) == .ports {
            playPort(game)
            return
        }

        guard let target = LaunchTargetResolution.resolve(
            gameOverride: game.launchOverride,
            systemDefault: game.system?.defaultLaunchTarget
        ) else {
            state = .failed(String(localized: "No emulator configured for this game or its system."))
            AppLog.post(.error, "Couldn't launch “\(game.title)”: no emulator is set for it or for \(game.systemCanonicalID).")
            return
        }

        let folder = retroArchStore.emulationFolderStore.folder
        if checkingBIOS {
            folder.movePS2BIOSIntoPlace()
        }
        if checkingBIOS, let missing = missingBIOS(for: game, target: target, biosFolder: folder.bios) {
            missingBIOS = missing
            AppLog.post(.warning, "“\(game.title)” needs BIOS files that aren't in \(missing.folder.path): \(missing.fileNames.joined(separator: ", ")).")
            return
        }

        state = .launching
        let emulator = emulatorName(for: target, game: game)
        AppLog.post(.info, "Launching “\(game.title)” (\(game.systemCanonicalID)) with \(emulator.description): \(game.romAbsoluteURL.path)")

        // PCSX2x6 boots a .acgame made from the MAME set, which may need
        // its disc converted first: done off the main thread.
        if isCatalogEmulator(EmulatorCatalog.pcsx2x6, target: target, game: game) {
            let romURL = game.romAbsoluteURL
            if folder.pcsx2x6NeedsConversion(romURL: romURL) {
                preparation = String(localized: "Converting the disc for PCSX2x6. This takes a few minutes, the first time only.")
                AppLog.post(.info, "Converting “\(game.title)”'s disc for PCSX2x6.")
            }
            Task {
                let chdman = CHD.findCHDMan()
                let result = await Task.detached(priority: .userInitiated) {
                    Result { try folder.preparePCSX2x6Game(romURL: romURL, chdman: chdman) }
                }.value
                preparation = nil
                switch result {
                case .success(let acgame):
                    start(target, game: game, retroArchStore: retroArchStore, saveState: saveState, emulator: emulator, romURL: acgame)
                case .failure(let error):
                    state = .failed(String(localized: "Couldn't launch: \(error.localizedDescription)"))
                    AppLog.post(.error, "Couldn't launch “\(game.title)”: \(error.localizedDescription)")
                }
            }
            return
        }
        start(target, game: game, retroArchStore: retroArchStore, saveState: saveState, emulator: emulator)
    }

    /// Whether `target` is the copy of `emulator` Attic installed.
    private func isCatalogEmulator(_ emulator: StandaloneEmulator, target: LaunchTargetReference, game: Game) -> Bool {
        guard case .emulatorProfile(let id) = target else { return false }
        return fetchEmulatorProfile(id: id, context: game.modelContext)?.catalogEmulatorID == emulator.id
    }

    /// Runs the game and follows it until it quits. `romURL` stands in for
    /// the game's file (PCSX2x6's .acgame).
    private func start(_ target: LaunchTargetReference, game: Game, retroArchStore: RetroArchSettingsStore, saveState: SaveState?,
                       emulator: (description: String, source: String), romURL: URL? = nil) {
        let diagnosis = LaunchDiagnosis()
        // Filled in once launched, for the output handler to close it.
        let sessionBox = SessionBox()
        let session: RunningGameSession
        do {
            session = try launch(
                target, game: game, retroArchStore: retroArchStore, saveState: saveState, romURL: romURL,
                onOutput: Self.outputHandler(source: emulator.source, diagnosis: diagnosis, session: sessionBox)
            )
        } catch {
            state = .failed(String(localized: "Couldn't launch: \(error.localizedDescription)"))
            AppLog.post(.error, "Couldn't launch “\(game.title)”: \(error.localizedDescription)")
            return
        }
        sessionBox.session = session
        AppLog.post(.debug, "Command: \(session.commandLine.map(Self.shellQuoted).joined(separator: " "))")

        currentSession = session
        state = .running(gameID: game.persistentModelID)
        let playSession = recordSessionStarted(game: game, launchMethod: target)

        Task {
            let status = await session.waitUntilExit()
            if let problem = diagnosis.problem {
                logProblem(problem, game: game)
                failedLaunch = FailedLaunch(game: game, problem: problem)
            } else {
                logExit(of: game, emulator: emulator.source, status: status, startedAt: playSession?.startedAt)
            }
            recordSessionEnded(game: game, playSession: playSession)
        }
        Task { await handFocus(to: session) }
    }

    // MARK: - Steam

    /// Steam games run through Steam, which keeps them updated and signed
    /// in. Steam starts the game itself, so Attic finds it by its app
    /// living in the game's install folder, and times it from there.
    private func playThroughSteam(_ game: Game) {
        guard let installed = SteamLibrary.installedGame(shortcut: game.romAbsoluteURL) else {
            state = .failed(String(localized: "“\(game.title)” isn't installed in Steam anymore."))
            AppLog.post(.error, "Couldn't launch “\(game.title)”: it isn't installed in Steam anymore.")
            return
        }
        state = .launching
        AppLog.post(.info, "Launching “\(game.title)” through Steam (app \(installed.appID)).")
        NSWorkspace.shared.open(SteamLink.run(appID: installed.appID))
        Task { await follow(game, installedIn: installed.folder) }
    }

    // MARK: - Ports

    /// A Mac app or a script from the Ports folder, run with no emulator.
    private func playPort(_ game: Game) {
        guard let port = PortLaunch(game.romAbsoluteURL) else {
            state = .failed(String(localized: "“\(game.title)” isn't a Mac app or a script."))
            return
        }
        state = .launching
        AppLog.post(.info, "Launching “\(game.title)” from Ports: \(game.romAbsoluteURL.path)")
        switch port {
        case .app(let url):
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            Task {
                do {
                    let app = try await NSWorkspace.shared.openApplication(at: url, configuration: configuration)
                    await timePort(game) { !app.isTerminated }
                } catch {
                    state = .failed(String(localized: "Couldn't open “\(game.title)”: \(error.localizedDescription)"))
                    AppLog.post(.error, "Couldn't open “\(game.title)”: \(error.localizedDescription).")
                }
            }
        case .script(let url):
            let script: Shell.RunningCommand
            do {
                script = try PortLaunch.startScript(url)
            } catch {
                state = .failed(String(localized: "Couldn't launch: \(error.localizedDescription)"))
                AppLog.post(.error, "Couldn't run “\(url.lastPathComponent)”: \(error.localizedDescription)")
                return
            }
            Task { await timePort(game) { script.isRunning } }
        }
    }

    /// Records a play session for as long as `isRunning` says the port runs.
    private func timePort(_ game: Game, isRunning: @escaping () -> Bool) async {
        state = .running(gameID: game.persistentModelID)
        var playSession: PlaySession?
        if let context = game.modelContext {
            let session = PlaySession(game: game, launchMethodRaw: "ports")
            context.insert(session)
            try? context.save()
            playSession = session
        }
        while isRunning() {
            try? await Task.sleep(for: .seconds(2))
        }
        AppLog.post(.info, "Ports: “\(game.title)” quit.")
        recordSessionEnded(game: game, playSession: playSession)
    }

    private func follow(_ game: Game, installedIn folder: URL) async {
        let path = folder.standardizedFileURL.path
        // Inside the folder, or the folder itself (Stardew Valley's is its app).
        func gameApp() -> NSRunningApplication? {
            NSWorkspace.shared.runningApplications.first {
                guard let bundle = $0.bundleURL?.standardizedFileURL.path else { return false }
                return bundle == path || bundle.hasPrefix(path + "/")
            }
        }
        // Steam may update the game, or ask something, first.
        var app: NSRunningApplication?
        for _ in 0..<90 {
            app = gameApp()
            if app != nil { break }
            try? await Task.sleep(for: .seconds(1))
        }
        guard let app else {
            state = .idle
            AppLog.post(.warning, "“\(game.title)” didn't start within 90 s. Steam may be updating it or waiting for an answer.")
            return
        }
        state = .running(gameID: game.persistentModelID)
        var playSession: PlaySession?
        if let context = game.modelContext {
            let session = PlaySession(game: game, launchMethodRaw: "steam")
            context.insert(session)
            try? context.save()
            playSession = session
        }
        let startedAt = Date.now
        while !app.isTerminated {
            try? await Task.sleep(for: .seconds(2))
        }
        let duration = Duration.seconds(Date.now.timeIntervalSince(startedAt))
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated))
        AppLog.post(.info, "Steam: quit after \(duration) playing “\(game.title)”.")
        recordSessionEnded(game: game, playSession: playSession)
    }

    /// Brings the emulator to the front once it's up. Emulators activate
    /// themselves when their window opens, but macOS only allows that while
    /// Attic is still the app the user last touched: on a slow start
    /// (FinalBurn Neo spends seconds loading the Neo Geo BIOS) a click or
    /// controller press in Attic meanwhile keeps Attic in front, and
    /// RetroArch then sits paused in the background ("pause when not
    /// focused") with no controller input. Attic yields activation
    /// explicitly instead. Stops after the first success, so switching away
    /// mid-game is never undone.
    private func handFocus(to session: RunningGameSession) async {
        for attempt in 0..<60 {
            try? await Task.sleep(for: .milliseconds(500))
            guard session.isRunning else { return }
            guard let app = NSRunningApplication(processIdentifier: session.processIdentifier) else { continue }
            if app.isActive {
                if attempt > 0 { AppLog.post(.debug, "The emulator came to the front after \(Double(attempt + 1) / 2) s.") }
                return
            }
            NSApp.yieldActivation(to: app)
            app.activate()
        }
        AppLog.post(.warning, "The emulator never came to the front, so it may sit paused in the background without controller input. Click its window to play.")
    }

    /// Who's launching, for the log: "RetroArch (MAME)", source "RetroArch".
    private func emulatorName(for target: LaunchTargetReference, game: Game) -> (description: String, source: String) {
        switch target {
        case .retroArchCore(let identifier):
            ("RetroArch (\(identifier))", "RetroArch")
        case .emulatorProfile(let id):
            fetchEmulatorProfile(id: id, context: game.modelContext).map { ($0.name, $0.name) } ?? ("an emulator", "Emulator")
        }
    }

    /// The session a launch's output handler belongs to, which only exists
    /// once the emulator is running.
    private final class SessionBox: @unchecked Sendable {
        private let lock = NSLock()
        private var _session: RunningGameSession?
        var session: RunningGameSession? {
            get { lock.withLock { _session } }
            set { lock.withLock { _session = newValue } }
        }
    }

    /// Turns each line an emulator prints into a log entry. When one says
    /// the game can't run, the emulator is closed if it stays open (RetroArch
    /// can sit on a black, paused screen), and Attic says why.
    private nonisolated static func outputHandler(source: String, diagnosis: LaunchDiagnosis, session: SessionBox) -> @Sendable (String) -> Void {
        { line in
            let (level, message) = EmulatorOutput.parse(line)
            AppLog.post(level, message, source: source)
            guard diagnosis.read(line) else { return }
            Task {
                try? await Task.sleep(for: .seconds(3))
                guard let running = session.session, running.isRunning else { return }
                AppLog.post(.info, "Closing \(source): the game can't run.")
                running.terminate()
            }
        }
    }

    private func logProblem(_ problem: LaunchProblem, game: Game) {
        var parts = ["“\(game.title)” couldn't start: \(problem.fatalMessage ?? "")"]
        if !problem.missingFiles.isEmpty { parts.append("Missing: \(problem.missingFiles.joined(separator: ", ")).") }
        if !problem.wrongFiles.isEmpty { parts.append("Wrong version or bad dump: \(problem.wrongFiles.joined(separator: ", ")).") }
        AppLog.post(.error, parts.joined(separator: " "))
    }

    private func logExit(of game: Game, emulator: String, status: Int32, startedAt: Date?) {
        let seconds = startedAt.map { Date.now.timeIntervalSince($0) } ?? 0
        let duration = Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated))
        if status != 0 {
            AppLog.post(.error, "\(emulator) quit with error code \(status) after \(duration) playing “\(game.title)”. The messages above usually say why.")
        } else if seconds < 5 {
            AppLog.post(.warning, "\(emulator) closed \(duration) after starting “\(game.title)”: the game probably didn't load. The messages above usually say why.")
        } else {
            AppLog.post(.info, "\(emulator) quit after \(duration) playing “\(game.title)”.")
        }
    }

    private nonisolated static func shellQuoted(_ argument: String) -> String {
        argument.contains(where: { " '\"$\\()&;".contains($0) }) ? "'" + argument.replacingOccurrences(of: "'", with: "'\\''") + "'" : argument
    }

    private func launch(
        _ target: LaunchTargetReference,
        game: Game,
        retroArchStore: RetroArchSettingsStore,
        saveState: SaveState? = nil,
        romURL romOverride: URL? = nil,
        onOutput: @escaping @Sendable (String) -> Void
    ) throws -> RunningGameSession {
        switch target {
        case .retroArchCore(let systemCore):
            // A port's game may need another core (DOOM 3's expansion),
            // when that one is installed.
            let identifier = GamePorts.coreIdentifier(for: game.romAbsoluteURL, system: CanonicalSystemID(game.systemCanonicalID))
                .flatMap { retroArchStore.core(withIdentifier: $0) == nil ? nil : $0 } ?? systemCore
            guard let core = retroArchStore.core(withIdentifier: identifier) else {
                throw LaunchError.coreNotInstalled(identifier)
            }
            // Zipped ROMs need resolving to a real extracted file first —
            // see ZippedROMExtractor for why passing the zip straight to
            // RetroArch's command line is unreliable.
            // Arcade ROMs are multi-file sets the core must receive as the
            // archive itself (FinalBurn Neo reads the zip) — never extract.
            let systemID = CanonicalSystemID(game.systemCanonicalID)
            // DOSBox Pure likewise runs zipped DOS games as they are.
            // So do EasyRPG (zipped RPG Maker games) and game folders
            // (ScummVM, Quake), which get the file inside that the core reads.
            let isFolder = (try? game.romAbsoluteURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            // LCD games are MAME romsets, read zipped like arcade games.
            let runsRomsets = MAMEMachine.machine(for: systemID)?.runsRomsets == true
            var romURL = isFolder
                ? SystemROMExtensions.launchFile(forGameFolder: game.romAbsoluteURL)
                : SystemTaxonomy.definition(for: systemID)?.category == .arcade || systemID == .dos || systemID == .easyrpg || runsRomsets
                ? game.romAbsoluteURL
                : GamePorts.contentFile(for: zippedROMExtractor.resolvedROMURL(for: game.romAbsoluteURL), system: systemID)
            // Config, BIOS, saves and states all come from the Emulation
            // folder; the user's global retroarch.cfg is never touched.
            let folder = retroArchStore.emulationFolderStore.folder
            // MAME runs computers and lesser-known consoles as a machine
            // with the game in a slot, from a .cmd file it reads.
            if MAMEMachine.coreIdentifiers.contains(identifier),
               let commandFile = try folder.mameCommandFile(
                   for: systemID, romURL: romURL, gameFolder: game.romAbsoluteURL.deletingLastPathComponent()
               ) {
                romURL = commandFile
            }
            let systemSettings = SystemSettingsSupport.effective(
                game.system?.settings ?? SystemSettings(),
                system: systemID,
                retroLookByDefault: UserDefaults.standard.bool(forKey: ShaderPackStore.retroLookByDefaultKey)
            )
            let (configURL, appendConfigURL) = try folder.prepareRetroArchLaunch(
                for: systemID, controller: controllerSettingsStore.settings, systemSettings: systemSettings,
                achievements: RetroAchievementsAccount.current,
                bezel: systemSettings.bezels == false ? nil : Self.fittingBezel(for: game),
                monitor: CabinetDisplay.retroArchMonitorIndex
            )
            try folder.setSystemCoreOptions(systemSettings, core: identifier)
            try folder.setRetroArchCoreOptions(CoreLaunchOptions.options(
                system: systemID, coreIdentifier: identifier, romURL: game.romAbsoluteURL
            ))
            return try RetroArchLauncher(retroArchBinaryURL: retroArchStore.binaryURL).launch(
                coreDylibURL: core.dylibURL, romURL: romURL, configURL: configURL, appendConfigURL: appendConfigURL,
                extraArguments: folder.retroArchShaderArguments(for: systemSettings) + (saveState?.launchArguments ?? []),
                onOutput: onOutput
            )

        case .emulatorProfile(let id):
            guard let profile = fetchEmulatorProfile(id: id, context: game.modelContext) else {
                throw LaunchError.profileNotFound
            }
            // Emulators Attic installed get their portable setup applied
            // (data in Emulation/Config, BIOS/saves/states shared); profiles
            // the user made by hand launch exactly as configured.
            var environment: [String: String] = [:]
            var extraArguments: [String] = []
            let systemSettings = game.system?.settings ?? SystemSettings()
            if let catalogID = profile.catalogEmulatorID,
               let emulator = EmulatorCatalog.standaloneEmulators.first(where: { $0.id == catalogID }) {
                environment = try retroArchStore.emulationFolderStore.folder.prepareStandaloneLaunch(
                    of: emulator, for: CanonicalSystemID(game.systemCanonicalID),
                    quitCombo: controllerSettingsStore.settings.quitWithSelectStart,
                    stateHotkeys: controllerSettingsStore.settings.stateHotkeys,
                    buttonMapping: controllerSettingsStore.settings.buttonMapping,
                    systemSettings: systemSettings,
                    achievements: RetroAchievementsAccount.current
                )
                if emulator.id == EmulatorCatalog.dolphin.id {
                    extraArguments = SystemSettingsSupport.dolphinArguments(systemSettings)
                    try retroArchStore.emulationFolderStore.folder.prepareDolphinControllers(
                        players: GamePlayers.sdlNames(),
                        quitCombo: controllerSettingsStore.settings.quitWithSelectStart,
                        stateHotkeys: controllerSettingsStore.settings.stateHotkeys
                    )
                } else if emulator.id == EmulatorCatalog.keisho.id {
                    extraArguments = try retroArchStore.emulationFolderStore.folder.keishoArguments(for: CanonicalSystemID(game.systemCanonicalID), romURL: game.romAbsoluteURL)
                } else if emulator.id == EmulatorCatalog.ryujinx.id {
                    extraArguments = try retroArchStore.emulationFolderStore.folder.ryujinxArguments()
                } else if emulator.id == EmulatorCatalog.xemuChihiro.id {
                    (environment, extraArguments) = try retroArchStore.emulationFolderStore.folder.xemuChihiroLaunch()
                } else if emulator.id == EmulatorCatalog.odin.id {
                    extraArguments = try retroArchStore.emulationFolderStore.folder.odinLaunchArguments(for: CanonicalSystemID(game.systemCanonicalID), romURL: game.romAbsoluteURL)
                }
                // These bind SDL's first controller, and SDL numbers them in
                // no set order: showing it only the one in use makes that
                // one player 1.
                if emulator.portableHome?.padBindings != nil, controllerSettingsStore.settings.onlyControllerInUse {
                    environment.merge(GamePlayers.sdlEnvironmentForControllerInUse()) { _, new in new }
                }
            }
            return try CustomEmulatorLauncher().launch(
                executableURL: profile.executableURL,
                argumentTemplate: profile.argumentTemplate,
                romURL: romOverride ?? game.romAbsoluteURL,
                workingDirectoryURL: profile.workingDirectoryURL,
                environmentOverrides: environment,
                extraArguments: extraArguments,
                onOutput: onOutput
            )
        }
    }

    /// Required BIOS files `target` lacks. Emulator profiles the user made
    /// by hand are theirs to set up, so only Attic's own installs count.
    private func missingBIOS(for game: Game, target: LaunchTargetReference, biosFolder: URL) -> MissingBIOS? {
        if case .emulatorProfile(let id) = target,
           fetchEmulatorProfile(id: id, context: game.modelContext)?.catalogEmulatorID == nil {
            return nil
        }
        let systemID = CanonicalSystemID(game.systemCanonicalID)
        let missing = EmulatorSetupCoordinator.biosRequirements(for: systemID, target: target)
            .filter { $0.required && !$0.isPresent(in: biosFolder) }
        guard let first = missing.first else { return nil }
        return MissingBIOS(
            game: game,
            systemName: game.system?.displayName ?? game.systemCanonicalID,
            fileNames: missing.map(\.fileName),
            supportedDumps: missing.lazy.compactMap(SystemFacts.supportedDumps).first,
            folder: first.folder(in: biosFolder)
        )
    }

    private enum LaunchError: LocalizedError {
        case coreNotInstalled(String)
        case profileNotFound

        var errorDescription: String? {
            switch self {
            case .coreNotInstalled(let identifier):
                String(localized: "The core “\(identifier)” is no longer installed.")
            case .profileNotFound:
                String(localized: "The assigned custom emulator profile no longer exists.")
            }
        }
    }

    private func fetchEmulatorProfile(id: UUID, context: ModelContext?) -> EmulatorProfile? {
        guard let context else { return nil }
        let descriptor = FetchDescriptor<EmulatorProfile>(predicate: #Predicate { $0.id == id })
        return try? context.fetch(descriptor).first
    }

    private var isFailed: Bool {
        if case .failed = state { return true }
        return false
    }

    /// Inserts the append-only `PlaySession` audit row for this launch.
    /// Aggregates (`playCount`/`lastPlayedDate`/`totalPlaytimeSeconds`) are
    /// only finalized in `recordSessionEnded`, once the actual duration is
    /// known.
    private func recordSessionStarted(game: Game, launchMethod: LaunchTargetReference) -> PlaySession? {
        guard let context = game.modelContext else { return nil }
        let session = PlaySession(game: game, launchMethod: launchMethod)
        context.insert(session)
        try? context.save()
        return session
    }

    private func recordSessionEnded(game: Game, playSession: PlaySession?) {
        let now = Date.now
        game.playCount += 1
        game.lastPlayedDate = now
        if let playSession {
            playSession.endedAt = now
            game.totalPlaytimeSeconds += max(0, now.timeIntervalSince(playSession.startedAt))
        }
        try? game.modelContext?.save()
        currentSession = nil
        state = .idle
        // Back to the library (or Cabinet Mode) instead of leaving the user on
        // whatever app happens to be behind the emulator.
        NSApp.activate()
    }

    /// The game's bezel, when it's a picture RetroArch reads (PNG or
    /// JPEG) and its window is where the game is drawn on this display.
    private static func fittingBezel(for game: Game) -> URL? {
        guard let bezel = game.bezelURL, ["png", "jpg", "jpeg"].contains(bezel.pathExtension.lowercased()),
              let window = BezelWindow.measure(bezel),
              let screen = NSScreen.main?.frame, screen.height > 0 else { return nil }
        return SystemSettingsSupport.bezelFits(window: window.rect, screenAspect: screen.width / screen.height) ? bezel : nil
    }
}
