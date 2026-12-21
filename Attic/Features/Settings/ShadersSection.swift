import SwiftUI
import AtticEmulation

/// Settings › Emulators › Shaders: the retro look by default, and the
/// shader pack it and System Settings' looks come from.
struct ShadersSection: View {
    @Environment(ShaderPackStore.self) private var shaderPack
    @AppStorage(ShaderPackStore.retroLookByDefaultKey) private var retroLookByDefault = false

    var body: some View {
        Section {
            Toggle("Retro look by default", isOn: $retroLookByDefault)

            LabeledContent {
                HStack {
                    if shaderPack.isDownloading || shaderPack.isCheckingForUpdate {
                        ProgressView().controlSize(.small)
                    }
                    switch shaderPack.source {
                    case .missing:
                        Button("Download (54 MB)") { Task { await shaderPack.download() } }
                            .disabled(shaderPack.isDownloading)
                    case .retroArch:
                        Button("Download Attic’s Own") { Task { await shaderPack.download() } }
                            .disabled(shaderPack.isDownloading)
                    case .attic:
                        Button(shaderPack.updateAvailable ? String(localized: "Update") : String(localized: "Download Again")) {
                            Task { await shaderPack.download() }
                        }
                        .disabled(shaderPack.isDownloading)
                    }
                }
            } label: {
                Text("Shader pack")
                Text(sourceDescription)
            }
            if let error = shaderPack.lastError {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        } header: {
            Text("Shaders")
        } footer: {
            Text("With the retro look, systems left on Default get CRT scanlines (2D consoles and arcade) or an LCD grid (handhelds). Choose a different look per system with right-click › System Settings…")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .task { await shaderPack.checkForUpdate() }
    }

    private var sourceDescription: String {
        switch shaderPack.source {
        case .missing:
            String(localized: "Not installed. Looks and the shader library need libretro’s slang shaders.")
        case .retroArch(let url):
            String(localized: "Using RetroArch’s, in \((url.path as NSString).abbreviatingWithTildeInPath). RetroArch’s Online Updater keeps it current.")
        case .attic(let build?):
            shaderPack.updateAvailable
                ? String(localized: "Update available. Installed version built \(build.formatted(date: .abbreviated, time: .omitted)).")
                : String(localized: "Up to date, built \(build.formatted(date: .abbreviated, time: .omitted)).")
        case .attic(nil):
            String(localized: "Installed in the Emulation folder.")
        }
    }
}
