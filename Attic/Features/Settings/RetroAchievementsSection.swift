import AchievementsKitUI
import SwiftUI

/// Settings › Emulators › RetroAchievements: signing in once, for every
/// game Attic launches in RetroArch, DuckStation or PCSX2.
struct RetroAchievementsSection: View {
    @State private var store = RetroAchievementsAccount.makeStore()

    var body: some View {
        AchievementsSignInSection(store: store, showsHardcore: true) {
            Text("Earn achievements in classic games, in RetroArch, DuckStation and PCSX2. Your password is only sent to retroachievements.org to sign in; Attic keeps the sign-in token it gets back, in the Keychain.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
