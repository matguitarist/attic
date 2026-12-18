import Foundation
import AtticModels

/// Dolphin's controllers: each player's GameCube pad on their own controller, and Select's hotkeys on player 1's.
///
/// Dolphin keeps its settings in ~/Library/Application Support/Dolphin, where a setup made in Dolphin itself lives,
/// so Attic only takes a pad that's still on the keyboard (Dolphin's default) or that Attic set up before. Dolphin
/// reads controllers through SDL and names them as SDL does ("PS4 Controller"): the names come from
/// ControllerKit's `sdlName`, which follows SDL's rules.
extension EmulationFolder {
    public static var dolphinConfigDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library/Application Support/Dolphin/Config", directoryHint: .isDirectory)
    }

    /// Dolphin's default device, the Mac's keyboard and mouse.
    static let dolphinKeyboard = "Quartz/0/Keyboard & Mouse"

    /// Dolphin's device for each player, from the SDL names of their controllers, player 1 first. Dolphin numbers
    /// controllers of the same name from 0.
    static func dolphinDevices(_ players: [String]) -> [String] {
        players.enumerated().map { index, name in
            "SDL/\(players[..<index].filter { $0 == name }.count)/\(name)"
        }
    }

    /// A GameCube pad by position: A at the bottom, B left, X right, Y at the top, Z on R1, the triggers on L2/R2.
    static let dolphinPadBindings: [(key: String, value: String)] = [
        ("Buttons/A", "`Button S`"), ("Buttons/B", "`Button W`"), ("Buttons/X", "`Button E`"), ("Buttons/Y", "`Button N`"),
        ("Buttons/Z", "`Shoulder R`"), ("Buttons/Start", "`Start`"),
        ("Main Stick/Up", "`Left Y+`"), ("Main Stick/Down", "`Left Y-`"),
        ("Main Stick/Left", "`Left X-`"), ("Main Stick/Right", "`Left X+`"),
        ("C-Stick/Up", "`Right Y+`"), ("C-Stick/Down", "`Right Y-`"),
        ("C-Stick/Left", "`Right X-`"), ("C-Stick/Right", "`Right X+`"),
        ("Triggers/L", "`Trigger L`"), ("Triggers/R", "`Trigger R`"),
        ("Triggers/L-Analog", "`Trigger L`"), ("Triggers/R-Analog", "`Trigger R`"),
        ("D-Pad/Up", "`Pad N`"), ("D-Pad/Down", "`Pad S`"), ("D-Pad/Left", "`Pad W`"), ("D-Pad/Right", "`Pad E`"),
    ]

    /// Dolphin's own hotkeys on macOS (HotkeyManager::LoadDefaults). Once Hotkeys.ini has a [Hotkeys] section,
    /// Dolphin reads a key missing from it as unbound, so a new section gets these first.
    static let dolphinDefaultHotkeys: [(key: String, value: String)] = [
        ("General/Open", "@(Ctrl+O)"),
        ("General/Toggle Pause", "F10"),
        ("General/Stop", "Escape"),
        ("General/Toggle Fullscreen", "@(Alt+Return)"),
        ("General/Open Achievements", "@(Alt+A)"),
        ("Stepping/Step Into", "F11"),
        ("Stepping/Step Over", "@(Shift+F10)"),
        ("Stepping/Step Out", "@(Shift+F11)"),
        ("Breakpoint/Toggle Breakpoint", "@(Shift+F9)"),
        ("General/Take Screenshot", "F9"),
        ("Wii/Connect Wii Remote 1", "@(Alt+F5)"),
        ("Wii/Connect Wii Remote 2", "@(Alt+F6)"),
        ("Wii/Connect Wii Remote 3", "@(Alt+F7)"),
        ("Wii/Connect Wii Remote 4", "@(Alt+F8)"),
        ("Wii/Connect Balance Board", "@(Alt+F9)"),
        ("Emulation Speed/Disable Emulation Speed Limit", "Tab"),
        ("Load State/Load State Slot 1", "F1"),
        ("Load State/Load State Slot 2", "F2"),
        ("Load State/Load State Slot 3", "F3"),
        ("Load State/Load State Slot 4", "F4"),
        ("Load State/Load State Slot 5", "F5"),
        ("Load State/Load State Slot 6", "F6"),
        ("Load State/Load State Slot 7", "F7"),
        ("Load State/Load State Slot 8", "F8"),
        ("Save State/Save State Slot 1", "@(Shift+F1)"),
        ("Save State/Save State Slot 2", "@(Shift+F2)"),
        ("Save State/Save State Slot 3", "@(Shift+F3)"),
        ("Save State/Save State Slot 4", "@(Shift+F4)"),
        ("Save State/Save State Slot 5", "@(Shift+F5)"),
        ("Save State/Save State Slot 6", "@(Shift+F6)"),
        ("Save State/Save State Slot 7", "@(Shift+F7)"),
        ("Save State/Save State Slot 8", "@(Shift+F8)"),
        ("Other State Hotkeys/Undo Load State", "F12"),
        ("Other State Hotkeys/Undo Save State", "@(Shift+F12)"),
        ("GBA Core/Load ROM", "@(`Ctrl`+`Shift`+`O`)"),
        ("GBA Core/Unload ROM", "@(`Ctrl`+`Shift`+`W`)"),
        ("GBA Core/Reset", "@(`Ctrl`+`Shift`+`R`)"),
        ("GBA Volume/Volume Down", "`KP_Subtract`"),
        ("GBA Volume/Volume Up", "`KP_Add`"),
        ("GBA Volume/Volume Toggle Mute", "`M`"),
        ("GBA Window Size/1x", "`KP_1`"),
        ("GBA Window Size/2x", "`KP_2`"),
        ("GBA Window Size/3x", "`KP_3`"),
        ("GBA Window Size/4x", "`KP_4`"),
        ("USB Emulation Devices/Show Skylanders Portal", "@(Ctrl+P)"),
        ("USB Emulation Devices/Show Infinity Base", "@(Ctrl+I)"),
    ]

    /// Dolphin's name for each hotkey Attic binds, with its control on the controller.
    static func dolphinHotkeys(quitCombo: Bool, stateHotkeys: Bool) -> [(key: String, button: String)] {
        var hotkeys: [(key: String, button: String)] = []
        if quitCombo { hotkeys.append(("General/Stop", "Start")) }
        if stateHotkeys {
            hotkeys += [
                ("Save State/Save to Selected Slot", "Shoulder R"), ("Load State/Load from Selected Slot", "Shoulder L"),
                ("Other State Hotkeys/Increase Selected State Slot", "Pad E"),
                ("Other State Hotkeys/Decrease Selected State Slot", "Pad W"),
                // A switch in Dolphin, not held as elsewhere.
                ("Emulation Speed/Disable Emulation Speed Limit", "Trigger R"),
            ]
        }
        return hotkeys
    }

    static let dolphinHotkeyKeys = dolphinHotkeys(quitCombo: true, stateHotkeys: true).map(\.key)

    /// Sets up Dolphin's pads for `players` (their controllers' SDL names, player 1 first, at most four) and its
    /// hotkeys on player 1's controller.
    public func prepareDolphinControllers(
        players: [String],
        configDirectory: URL = EmulationFolder.dolphinConfigDirectory,
        quitCombo: Bool = true,
        stateHotkeys: Bool = true
    ) throws {
        try FileManager.default.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        var owned = readOwnedSettings("dolphin") ?? [:]
        let devices = Self.dolphinDevices(Array(players.prefix(4)))

        // Pads
        let padsFile = configDirectory.appending(path: "GCPadNew.ini")
        var pads = IniFile(contents: (try? String(contentsOf: padsFile, encoding: .utf8)) ?? "")
        let coreFile = configDirectory.appending(path: "Dolphin.ini")
        var core = IniFile(contents: (try? String(contentsOf: coreFile, encoding: .utf8)) ?? "")
        var coreChanged = false
        for (index, device) in devices.enumerated() {
            let section = "GCPad\(index + 1)"
            let current = pads.value(section: section, key: "Device")
            guard current == nil || current == Self.dolphinKeyboard || current == owned["\(section)/Device"] else { continue }
            pads.set(section: section, key: "Device", value: device)
            for binding in Self.dolphinPadBindings { pads.set(section: section, key: binding.key, value: binding.value) }
            owned["\(section)/Device"] = device
            // Ports 2 to 4 start empty in Dolphin: plug a standard controller in (6).
            let port = "SIDevice\(index)"
            if index > 0, (core.value(section: "Core", key: port) ?? "0") == "0" {
                core.set(section: "Core", key: port, value: "6")
                coreChanged = true
            }
        }
        try pads.contents.write(to: padsFile, atomically: true, encoding: .utf8)
        if coreChanged { try core.contents.write(to: coreFile, atomically: true, encoding: .utf8) }

        // Hotkeys, on player 1's controller, beside the keyboard's.
        let hotkeysFile = configDirectory.appending(path: "Hotkeys.ini")
        var hotkeys = IniFile(contents: (try? String(contentsOf: hotkeysFile, encoding: .utf8)) ?? "")
        if !hotkeys.hasSection("Hotkeys") {
            hotkeys.set(section: "Hotkeys", key: "Device", value: Self.dolphinKeyboard)
            for hotkey in Self.dolphinDefaultHotkeys { hotkeys.set(section: "Hotkeys", key: hotkey.key, value: hotkey.value) }
        }
        let defaults = Dictionary(uniqueKeysWithValues: Self.dolphinDefaultHotkeys.map { ($0.key, $0.value) })
        let wanted: [String: String] = devices.first.map { device in
            Dictionary(uniqueKeysWithValues: Self.dolphinHotkeys(quitCombo: quitCombo, stateHotkeys: stateHotkeys).map { hotkey in
                let combo = "(`\(device):Back` & `\(device):\(hotkey.button)`)"
                return (hotkey.key, defaults[hotkey.key].map { "\($0) | \(combo)" } ?? combo)
            })
        } ?? [:]
        for key in Self.dolphinHotkeyKeys {
            let current = hotkeys.value(section: "Hotkeys", key: key) ?? ""
            let mine = owned["Hotkeys/\(key)"]
            // Only a hotkey still as Dolphin left it, or as Attic set it.
            guard current.isEmpty || current == defaults[key] || current == mine else { continue }
            if let value = wanted[key] {
                hotkeys.set(section: "Hotkeys", key: key, value: value)
                owned["Hotkeys/\(key)"] = value
            } else if mine != nil {
                if let value = defaults[key] {
                    hotkeys.set(section: "Hotkeys", key: key, value: value)
                } else {
                    hotkeys.remove(section: "Hotkeys", key: key)
                }
                owned["Hotkeys/\(key)"] = nil
            }
        }
        try hotkeys.contents.write(to: hotkeysFile, atomically: true, encoding: .utf8)
        try writeOwnedSettings(owned, for: "dolphin")
    }
}
