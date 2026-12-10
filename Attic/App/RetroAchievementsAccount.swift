import AchievementsKitUI
import Foundation

/// The RetroAchievements account emulators are given, through AchievementsKit. The user name and
/// hardcore choice stay in the settings and the token in the Keychain, under the keys Attic always used,
/// so people stay signed in.
enum RetroAchievementsAccount {
    nonisolated private static let keychainService = "com.attic.app.retroachievements"
    nonisolated static let storage = AchievementsAccountStore.Storage(keychainService: keychainService)

    /// What launches use: nil until signed in.
    nonisolated static var current: AchievementsAccount? {
        if let account = storage.account { return account }
        // A token saved under the app's old name (RomsBox) moves to Attic's own item once.
        guard let username = UserDefaults.standard.string(forKey: storage.usernameKey),
              (try? KeychainStore(service: keychainService).read(account: username)) != nil else { return nil }
        return storage.account
    }

    /// The one store the app and Settings share.
    @MainActor static let shared = makeStore()

    /// At launch: a token retroachievements.org no longer accepts (a
    /// changed password, a revoked token) signs out, so emulators aren't
    /// handed it and Settings asks to sign in again. Offline keeps it.
    @MainActor static func checkSignIn() async {
        if case .rejected? = await shared.checkSignIn() {
            AppLog.post(.info, "RetroAchievements no longer accepts the saved sign-in: signed out.")
        }
    }

    @MainActor private static func makeStore() -> AchievementsAccountStore {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1"
        _ = current
        return AchievementsAccountStore(
            storage: storage,
            client: RetroAchievementsClient(userAgent: RetroAchievementsClient.userAgent(app: "Attic", version: version)))
    }
}
