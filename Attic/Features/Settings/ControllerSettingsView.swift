import SwiftUI
import AtticModels
import ControllerKit
import ControllerKitUI

/// Settings › Controls: one global setup for every controller, plus
/// profiles to save and restore it.
struct ControllerSettingsView: View {
    @Environment(ControllerSettingsStore.self) private var store
    @Environment(GamepadInputMonitor.self) private var gamepad

    @State private var isNamingProfile = false
    @State private var newProfileName = ""

    var body: some View {
        @Bindable var store = store
        @Bindable var gamepad = gamepad

        Form {
            ConnectedControllersSection()

            ButtonsSection(mapping: $store.settings.buttonMapping)

            Section {
                Picker("Confirm Button", selection: $store.settings.layout) {
                    Text("Bottom — Xbox, PlayStation").tag(ButtonLayout.classic)
                    Text("Right — Nintendo, Switch").tag(ButtonLayout.nintendo)
                }
                LabeledContent("Confirm / Back") {
                    HStack(spacing: 6) {
                        ButtonGlyphView(gamepad.confirmPadGlyph)
                        Text("/")
                        ButtonGlyphView(gamepad.backPadGlyph)
                    }
                    .font(.title3)
                }
            } header: {
                Text("Menus")
            } footer: {
                Text("Used in Attic, Cabinet Mode and RetroArch's menus.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle("Left stick also works as the D-pad", isOn: $store.settings.leftStickAsDPad)
                Toggle("Quit games with Select + Start", isOn: $store.settings.quitWithSelectStart)
                Toggle("Save and load states with Select", isOn: $store.settings.stateHotkeys)
                Toggle("Only the controller in use plays in DuckStation and PCSX2", isOn: $store.settings.onlyControllerInUse)
                Picker("Game menu", selection: $store.settings.pauseMenu) {
                    ForEach(PauseMenuCombo.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            } header: {
                Text("In Games")
            } footer: {
                Text("Hold Select and press R1 to save a state, L1 to load it, Left or Right to change the slot, R2 to fast-forward: in RetroArch, DuckStation, PCSX2 and Dolphin, like Select + Start to quit. The left stick and game menu apply to RetroArch games; the game menu resumes, saves and loads states, and quits. DuckStation and PCSX2 number controllers in no set order: with only the controller in use, the one you used last is always player 1; turn it off for two players. Games save normally on the way out.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(ControllerSettingsStore.presets) { profile in
                    profileRow(profile, deletable: false)
                }
                ForEach(store.savedProfiles) { profile in
                    profileRow(profile, deletable: true)
                }
                Button("Save Current Settings as Profile…") {
                    newProfileName = ""
                    isNamingProfile = true
                }
            } header: {
                Text("Profiles")
            } footer: {
                if let error = store.lastError {
                    Text(error).font(.caption).foregroundStyle(.red)
                } else {
                    Text("Saved profiles are kept in the Emulation folder.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .alert("Save Profile", isPresented: $isNamingProfile) {
            TextField("Name", text: $newProfileName)
            Button("Save") { store.saveCurrentSettings(as: newProfileName) }
                .disabled(newProfileName.trimmingCharacters(in: .whitespaces).isEmpty)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Saving with an existing profile's name replaces it.")
        }
    }

    private func profileRow(_ profile: ControllerProfile, deletable: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(profile.name)
                Text(summary(of: profile.settings))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if store.matchingProfile?.id == profile.id {
                Label("In Use", systemImage: "checkmark")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.tint)
                    .help("In Use")
            } else {
                Button("Load") { store.apply(profile) }
            }
            if deletable {
                Button(role: .destructive) {
                    store.delete(profile)
                } label: {
                    Label("Delete", systemImage: "trash")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderless)
                .help("Delete")
            }
        }
    }

    private func summary(of settings: ControllerSettings) -> String {
        var parts = [settings.layout == .classic
            ? String(localized: "Bottom confirms")
            : String(localized: "Right confirms")]
        if settings.buttonMapping == .faceButtonsSwapped {
            parts.append(String(localized: "A/B swapped in games"))
        } else if !settings.buttonMapping.isDefault {
            parts.append(String(localized: "Custom buttons"))
        }
        if settings.leftStickAsDPad { parts.append(String(localized: "Stick as D-pad")) }
        if !settings.quitWithSelectStart { parts.append(String(localized: "No quit combo")) }
        if !settings.stateHotkeys { parts.append(String(localized: "No state hotkeys")) }
        return parts.formatted(.list(type: .and, width: .narrow))
    }
}

/// Which controller button presses each game button: RetroArch's standard
/// pad, named like a Super Nintendo pad. The same Buttons section as every
/// app's, hearing presses through `GamepadInputMonitor`.
private struct ButtonsSection: View {
    @Binding var mapping: ButtonMapping
    @Environment(GamepadInputMonitor.self) private var gamepad
    @State private var capturing: RetroPadButton?

    private static let order: [RetroPadButton] = [.up, .down, .left, .right, .a, .b, .x, .y, .l, .r, .l2, .r2, .l3, .r3, .select, .start]

    var body: some View {
        ButtonMappingSection(
            rows: Self.order.map { button in
                ButtonMappingRow(id: button.title, title: button.title) {
                    ControllerButtonPicker(String(localized: "Controller button for \(button.title)"),
                                           selection: Binding { mapping.physical(for: button) } set: { if let new = $0 { mapping.set(new, for: button) } },
                                           isListening: Binding { capturing == button } set: { capturing = $0 ? button : nil },
                                           source: gamepad, choices: PhysicalButton.mappable, allowsNone: false)
                }
            },
            controllerCaption: gamepad.connectedControllerName,
            swap: (.faceButtons, swapFaceButtons),
            restore: { mapping = .default },
            canRestore: !mapping.isDefault,
            accent: .accentColor,
            footer: Text("Click a button, then press the new one on a controller, or choose it from its menu. Buttons are named like on a Super Nintendo pad, RetroArch's standard; by default games use them by position, like the console's own pad. Applies to every player in RetroArch games, and to players 1 and 2 in DuckStation and PCSX2.")
                .font(.caption)
                .foregroundStyle(.secondary)
        )
        .onDisappear { capturing = nil }
    }

    private func swapFaceButtons() {
        let (a, b, x, y) = (mapping.physical(for: .a), mapping.physical(for: .b), mapping.physical(for: .x), mapping.physical(for: .y))
        mapping.set(b, for: .a)
        mapping.set(a, for: .b)
        mapping.set(y, for: .x)
        mapping.set(x, for: .y)
    }
}

extension RetroPadButton {
    var title: String {
        switch self {
        case .a: "A"
        case .b: "B"
        case .x: "X"
        case .y: "Y"
        case .l: "L"
        case .r: "R"
        case .l2: "L2"
        case .r2: "R2"
        case .l3: "L3"
        case .r3: "R3"
        case .select: "Select"
        case .start: "Start"
        case .up: String(localized: "D-pad Up")
        case .down: String(localized: "D-pad Down")
        case .left: String(localized: "D-pad Left")
        case .right: String(localized: "D-pad Right")
        }
    }
}

extension PauseMenuCombo {
    var title: String {
        switch self {
        case .off: String(localized: "Off")
        case .holdStart: String(localized: "Hold Start")
        case .holdSelect: String(localized: "Hold Select")
        case .sticks: String(localized: "Press both sticks")
        }
    }
}
