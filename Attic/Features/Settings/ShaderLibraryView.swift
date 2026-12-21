import SwiftUI
import AtticEmulation

/// Picks a shader for a system: a short recommended list with example
/// pictures, then every preset in the shader pack, by folder.
struct ShaderLibraryView: View {
    /// Puts the handheld looks first.
    let isHandheld: Bool
    let onChoose: (ShaderPreset) -> Void

    private enum Page: Hashable {
        case recommended
        case folder(String)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(ShaderPackStore.self) private var shaderPack
    @State private var page: Page? = .recommended
    @State private var selection: ShaderPreset.ID?
    @State private var searchText = ""
    /// Read once per pack: listing it walks thousands of files.
    @State private var groups: [ShaderPresetGroup] = []

    init(isHandheld: Bool = false, onChoose: @escaping (ShaderPreset) -> Void) {
        self.isHandheld = isHandheld
        self.onChoose = onChoose
        _selection = State(initialValue: Self.firstSuggestion(forHandheld: isHandheld))
    }

    private static func firstSuggestion(forHandheld isHandheld: Bool) -> ShaderPreset.ID? {
        RecommendedShader.suggestions(in: [], forHandheld: isHandheld).first?.shaders.first?.id
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                List(selection: $page) {
                    Label("Recommended", systemImage: "star")
                        .tag(Page.recommended)
                    if !groups.isEmpty {
                        Section("All Shaders") {
                            ForEach(groups) { group in
                                Text(group.folder.isEmpty ? String(localized: "Other") : group.folder)
                                    .badge(group.presets.count)
                                    .tag(Page.folder(group.folder))
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
                .frame(width: 200)

                if showsRecommended {
                    recommended
                } else {
                    presetList
                }
            }
            .searchable(text: $searchText, placement: .toolbar, prompt: "Search Shaders")

            Divider()
            footer
        }
        .frame(width: 680, height: 660)
        .task(id: shaderPack.revision) { groups = shaderPack.presetGroups }
        .onChange(of: page) { selection = page == .recommended ? Self.firstSuggestion(forHandheld: isHandheld) : nil }
    }

    private var showsRecommended: Bool { page == .recommended && searchText.isEmpty }

    // MARK: - Recommended

    private var recommended: some View {
        VStack(spacing: 0) {
            ShaderExample(shader: selection.flatMap(RecommendedShader.init(rawValue:)))
            List(selection: $selection) {
                ForEach(RecommendedShader.suggestions(in: groups, forHandheld: isHandheld), id: \.kind) { kind, shaders in
                    Section(kind.title) {
                        ForEach(shaders) { shader in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(shader.title)
                                Text(shader.summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .help(shader.rawValue)
                            .tag(shader.id)
                        }
                    }
                }
            }
            .contextMenu(forSelectionType: ShaderPreset.ID.self) { _ in } primaryAction: { ids in
                if let id = ids.first { choose(id) }
            }
        }
        .frame(width: 480)
    }

    // MARK: - All shaders

    private var presetList: some View {
        List(presets, selection: $selection) { preset in
            VStack(alignment: .leading, spacing: 2) {
                Text(preset.name)
                Text(preset.relativePath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .tag(preset.id)
        }
        .contextMenu(forSelectionType: ShaderPreset.ID.self) { _ in } primaryAction: { ids in
            if let id = ids.first { choose(id) }
        }
        .overlay {
            if groups.isEmpty {
                ContentUnavailableView {
                    Label("No Shaders", systemImage: "camera.filters")
                } description: {
                    Text("Download libretro’s slang shaders to choose from them.")
                }
            } else if presets.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    /// The selected folder's presets, or every match when searching.
    private var presets: [ShaderPreset] {
        if !searchText.isEmpty {
            return groups.flatMap(\.presets).filter { $0.relativePath.localizedCaseInsensitiveContains(searchText) }
        }
        guard case .folder(let folder) = page else { return [] }
        return groups.first { $0.folder == folder }?.presets ?? []
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            if groups.isEmpty {
                if shaderPack.isDownloading {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Download (54 MB)") { Task { await shaderPack.download() } }
                }
                Group {
                    if let error = shaderPack.lastError {
                        Text(error).foregroundStyle(.red)
                    } else {
                        Text("Shaders need RetroArch’s shader pack.").foregroundStyle(.secondary)
                    }
                }
                .font(.caption)
            } else {
                Text("RetroArch’s slang shaders: \(groups.reduce(0) { $0 + $1.presets.count }) presets")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Cancel") { dismiss() }
                .keyboardShortcut(.cancelAction)
            Button("Use Shader") { selection.map(choose) }
                .keyboardShortcut(.defaultAction)
                .disabled(selection == nil || groups.isEmpty)
        }
        .padding()
    }

    private func choose(_ id: ShaderPreset.ID) {
        guard !groups.isEmpty else { return }
        onChoose(ShaderPreset(relativePath: id))
        dismiss()
    }
}

/// What a recommended shader does to a made-up scene, drawn by RetroArch
/// at 4×. Shown one picture pixel per screen pixel on a Retina display:
/// any other size makes false patterns out of the scanlines.
private struct ShaderExample: View {
    let shader: RecommendedShader?

    var body: some View {
        ZStack {
            Color.black
            if let shader, let image = Self.image(for: shader) {
                Image(nsImage: image)
                    .resizable()
                    .accessibilityLabel(Text("Example of \(String(localized: shader.title))"))
            } else {
                Text("Select a shader to see an example.")
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: 480, height: 320)
    }

    private static func image(for shader: RecommendedShader) -> NSImage? {
        Bundle.main.url(forResource: shader.exampleName, withExtension: "heic", subdirectory: "ShaderExamples")
            .flatMap(NSImage.init(contentsOf:))
    }
}

private extension RecommendedShader.Kind {
    var title: LocalizedStringResource {
        switch self {
        case .tv: "TVs and arcade monitors"
        case .handheld: "Handheld screens"
        case .pixels: "Clean pixels"
        }
    }
}

private extension RecommendedShader {
    var title: LocalizedStringResource {
        switch self {
        case .classicCRT: "Classic CRT"
        case .curvedCRT: "Curved CRT"
        case .softCRT: "Soft CRT"
        case .proMonitor: "Professional monitor"
        case .lightCRT: "Light CRT"
        case .oldTV: "Old TV"
        case .colorLCD: "Color LCD"
        case .dotMatrix: "Dot matrix"
        case .gameBoyPocket: "Game Boy Pocket"
        case .sharpPixels: "Sharp pixels"
        case .smoothEdges: "Smooth edges"
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .classicCRT: "Scanlines and a fine color mask. A good first choice."
        case .curvedCRT: "Dark scanlines on a curved tube."
        case .softCRT: "Fine scanlines with a soft glow."
        case .proMonitor: "Every phosphor dot shows. Best on a 4K screen and a fast Mac."
        case .lightCRT: "Subtle scanlines, easy on slower Macs."
        case .oldTV: "Curved and blurry, with colors that bleed."
        case .colorLCD: "Red, green and blue stripes, like a Game Boy Advance up close."
        case .dotMatrix: "A thin grid between pixels, with softer colors."
        case .gameBoyPocket: "Shades of gray-green, for original Game Boy games."
        case .sharpPixels: "Crisp, even pixels at any window size, and nothing else."
        case .smoothEdges: "Redraws jagged edges as smooth shapes."
        }
    }
}
