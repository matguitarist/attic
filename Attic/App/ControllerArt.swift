import SwiftUI
import AtticModels
import ControllerKit
import ControllerKitUI

/// ControllerKit's families, by a name of their own: AtticModels has a
/// `ControllerFamily` too, with the keyboard and without the PS5.
typealias PadFamily = ControllerKit.ControllerFamily

/// What an on-screen hint shows: a button as it looks on the controller,
/// or a keyboard key.
enum HintGlyph: Hashable {
    case pad(PhysicalButton, PadFamily)
    case key(ButtonGlyph)
}

/// A controller button as it looks on the pad, as tall as the text around it, in the text's color.
struct PadButtonView: View {
    let button: PhysicalButton
    let family: PadFamily

    var body: some View {
        if let image = ControllerButton(rawValue: button.rawValue).flatMap({ PadArt.image($0, family) }) {
            // The hidden symbol gives the size and the baseline.
            Image(systemName: "circle.fill")
                .hidden()
                .overlay {
                    Image(decorative: image, scale: 1)
                        .renderingMode(.template)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .scaleEffect(1.25)
                }
        } else {
            Image(systemName: "circle.fill")
        }
    }
}

/// The pictures, decoded once: hints are redrawn often.
@MainActor
private enum PadArt {
    private static var images: [String: CGImage] = [:]

    static func image(_ button: ControllerButton, _ family: PadFamily) -> CGImage? {
        let key = "\(family.rawValue)/\(button.rawValue)"
        if let image = images[key] { return image }
        let image = ControllerIcons.image(for: button, on: family, side: 128)
        images[key] = image
        return image
    }
}

/// A controller button in a menu, with the name printed on it.
struct PadButtonLabel: View {
    let button: PhysicalButton
    let family: PadFamily

    var body: some View {
        if let button = ControllerButton(rawValue: button.rawValue) {
            ControllerButtonLabel(button, on: family)
        }
    }
}

/// Settings › Controls: what's connected, with its battery, and the button
/// icons, like every app's Controllers section. Made anew each time Settings
/// opens, so the level is current. It never watches presses: those belong to
/// `GamepadInputMonitor`.
struct ConnectedControllersSection: View {
    @Environment(GamepadInputMonitor.self) private var gamepad
    @State private var monitor = ControllerMonitor.forApp(defaults: nil)

    var body: some View {
        @Bindable var gamepad = gamepad
        Section {
            if !monitor.controllers.isEmpty || gamepad.usbControllerNames.isEmpty {
                ConnectedControllersList(monitor, accent: .accentColor)
            }
            // Pads Attic reads itself over USB: macOS doesn't know them.
            ForEach(Array(gamepad.usbControllerNames.enumerated()), id: \.offset) { _, name in
                LabeledContent {
                    Text(verbatim: "USB")
                } label: {
                    Label {
                        Text(name)
                    } icon: {
                        ControllerPicture(PadFamily.detect(name: name)).foregroundStyle(.secondary)
                    }
                }
            }
            Picker("Button Icons", selection: $gamepad.buttonIcons) {
                Text("Automatic").tag(AtticModels.ControllerFamily?.none)
                ForEach(AtticModels.ControllerFamily.allCases, id: \.self) { family in
                    Label(family.title, systemImage: family.symbol).tag(Optional(family))
                }
            }
        } header: {
            Text("Controllers")
        } footer: {
            Text("Button icons follow the controller connected, or show keyboard keys without one.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// ControllerKitUI's pickers hear presses through Attic's own reader, so
/// ControllerKit never watches them.
extension GamepadInputMonitor: ControllerPressSource {
    var iconFamily: PadFamily? { padFamily }
    var hasController: Bool { connectedControllerName != nil }

    func listen(_ owner: AnyHashable, _ action: @escaping (ControllerButton) -> Void) {
        captureNextButton { physical in action(physical) }
    }

    func stopListening(_ owner: AnyHashable) { cancelButtonCapture() }
}

extension GamepadInputMonitor {
    /// Whose buttons to draw for the pad: the icons chosen in Settings, or
    /// the connected controller's. Xbox's when that's the keyboard.
    var padFamily: PadFamily {
        switch buttonIcons {
        case .xbox: .xbox
        case .playStation: .playStation
        case .nintendo: .nintendo
        case .eightBitDo: .eightBitDo
        case .stadia: .stadia
        case .keyboard: .xbox
        case nil: PadFamily.detect(name: connectedControllerName, category: gameControllerCategory)
        }
    }
}
