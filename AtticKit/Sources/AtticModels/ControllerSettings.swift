import Foundation
import ControllerKit

/// Which face button confirms: ControllerKit's, with the raw values
/// Attic's settings have always saved.
public typealias ButtonLayout = ControllerKit.ButtonLayout

/// What opens RetroArch's menu during a game: resume, save and load
/// states, quit.
public enum PauseMenuCombo: String, Sendable, Codable, CaseIterable {
    case off
    case holdStart
    case holdSelect
    /// Both sticks pressed in.
    case sticks

    /// RetroArch's `input_menu_toggle_gamepad_combo`.
    public var retroArchValue: String {
        switch self {
        case .off: "0"
        case .holdStart: "7"
        case .holdSelect: "8"
        case .sticks: "2"
        }
    }
}

/// What Select held with another button does in a game, the way Batocera
/// and RetroBat do it. Select + Start quits, a setting of its own.
public enum GameHotkey: String, Sendable, CaseIterable {
    case saveState, loadState, nextSlot, previousSlot, fastForward

    /// The button held with it.
    public static let modifier: PhysicalButton = .select

    /// The button pressed while the modifier is held.
    public var button: PhysicalButton {
        switch self {
        case .saveState: .r1
        case .loadState: .l1
        case .nextSlot: .dpadRight
        case .previousSlot: .dpadLeft
        case .fastForward: .r2
        }
    }

    /// RetroArch's bind for it.
    public var retroArchKey: String {
        switch self {
        case .saveState: "input_save_state_btn"
        case .loadState: "input_load_state_btn"
        case .nextSlot: "input_state_slot_increase_btn"
        case .previousSlot: "input_state_slot_decrease_btn"
        case .fastForward: "input_hold_fast_forward_btn"
        }
    }
}

/// How the controller behaves in Attic and in games Attic launches.
/// One global setting, saved and restored as a whole through profiles.
public struct ControllerSettings: Sendable, Codable, Hashable {
    public var layout: ButtonLayout
    /// Which controller button presses each RetroPad button in games
    /// (RetroArch, and DuckStation's PlayStation pad).
    public var buttonMapping: ButtonMapping
    /// Select + Start quits the running game.
    public var quitWithSelectStart: Bool
    /// The left stick also works as the D-pad in RetroArch games, for
    /// systems whose own pad had no stick.
    public var leftStickAsDPad: Bool
    /// Opens RetroArch's menu during a game.
    public var pauseMenu: PauseMenuCombo
    /// Select held with another button saves and loads states, changes
    /// the slot and fast-forwards (`GameHotkey`), in RetroArch and the
    /// standalone emulators that can.
    public var stateHotkeys: Bool
    /// Emulators that bind "SDL's first controller" (DuckStation, PCSX2)
    /// see only the controller used last, so it's always player 1. Off
    /// for two players, whose order SDL then picks.
    public var onlyControllerInUse: Bool

    public init(
        layout: ButtonLayout = .classic,
        buttonMapping: ButtonMapping = .default,
        quitWithSelectStart: Bool = true,
        leftStickAsDPad: Bool = false,
        pauseMenu: PauseMenuCombo = .holdStart,
        stateHotkeys: Bool = true,
        onlyControllerInUse: Bool = true
    ) {
        self.layout = layout
        self.buttonMapping = buttonMapping
        self.quitWithSelectStart = quitWithSelectStart
        self.leftStickAsDPad = leftStickAsDPad
        self.pauseMenu = pauseMenu
        self.stateHotkeys = stateHotkeys
        self.onlyControllerInUse = onlyControllerInUse
    }

    public static let `default` = ControllerSettings()

    // Missing keys fall back to defaults, so settings saved by an older
    // Attic (or a hand-edited profiles file) still load.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = ControllerSettings.default
        layout = (try? container.decode(ButtonLayout.self, forKey: .layout)) ?? defaults.layout
        buttonMapping = (try? container.decodeIfPresent(ButtonMapping.self, forKey: .buttonMapping)) ?? defaults.buttonMapping
        quitWithSelectStart = try container.decodeIfPresent(Bool.self, forKey: .quitWithSelectStart) ?? defaults.quitWithSelectStart
        leftStickAsDPad = try container.decodeIfPresent(Bool.self, forKey: .leftStickAsDPad) ?? defaults.leftStickAsDPad
        pauseMenu = (try? container.decodeIfPresent(PauseMenuCombo.self, forKey: .pauseMenu)) ?? defaults.pauseMenu
        stateHotkeys = try container.decodeIfPresent(Bool.self, forKey: .stateHotkeys) ?? defaults.stateHotkeys
        onlyControllerInUse = try container.decodeIfPresent(Bool.self, forKey: .onlyControllerInUse) ?? defaults.onlyControllerInUse
    }
}

/// A named, saved set of controller settings.
public struct ControllerProfile: Sendable, Codable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var settings: ControllerSettings

    public init(id: UUID = UUID(), name: String, settings: ControllerSettings) {
        self.id = id
        self.name = name
        self.settings = settings
    }
}
