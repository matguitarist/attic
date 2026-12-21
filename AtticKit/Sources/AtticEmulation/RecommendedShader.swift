import Foundation

/// A preset Attic suggests at the top of the shader library, with an
/// example picture made by RetroArch itself (tools/shader-examples.sh).
/// The app names and describes each one.
public enum RecommendedShader: String, CaseIterable, Sendable, Identifiable {
    // The script reads the preset paths from this file.
    case classicCRT = "crt/crt-easymode.slangp"
    case curvedCRT = "crt/crt-geom.slangp"
    case softCRT = "crt/crt-guest-advanced.slangp"
    case proMonitor = "crt/crt-royale.slangp"
    case lightCRT = "crt/zfast-crt.slangp"
    case oldTV = "crt/newpixie-crt.slangp"
    case colorLCD = "handheld/lcd-grid-v2.slangp"
    case dotMatrix = "handheld/gameboy-advance-dot-matrix.slangp"
    case gameBoyPocket = "handheld/gameboy-pocket.slangp"
    case sharpPixels = "pixel-art-scaling/sharp-bilinear-simple.slangp"
    case smoothEdges = "edge-smoothing/xbrz/xbrz-freescale.slangp"

    public enum Kind: CaseIterable, Sendable {
        case tv, handheld, pixels
    }

    public var id: String { rawValue }
    public var preset: ShaderPreset { ShaderPreset(relativePath: rawValue) }

    public var kind: Kind {
        switch self {
        case .classicCRT, .curvedCRT, .softCRT, .proMonitor, .lightCRT, .oldTV: .tv
        case .colorLCD, .dotMatrix, .gameBoyPocket: .handheld
        case .sharpPixels, .smoothEdges: .pixels
        }
    }

    /// The example's file name, without its extension: "crt-geom".
    public var exampleName: String {
        URL(fileURLWithPath: rawValue).deletingPathExtension().lastPathComponent
    }

    /// The suggestions by kind, a handheld's own first for a handheld
    /// system. Ones the pack in use doesn't have are left out; with no pack
    /// yet (`groups` empty) all are shown, so there's something to see
    /// before downloading it.
    public static func suggestions(in groups: [ShaderPresetGroup], forHandheld: Bool) -> [(kind: Kind, shaders: [RecommendedShader])] {
        let installed = Set(groups.flatMap(\.presets).map(\.relativePath))
        let kinds: [Kind] = forHandheld ? [.handheld, .pixels, .tv] : [.tv, .pixels, .handheld]
        return kinds.compactMap { kind in
            let shaders = allCases.filter { $0.kind == kind && (groups.isEmpty || installed.contains($0.rawValue)) }
            return shaders.isEmpty ? nil : (kind, shaders)
        }
    }
}
