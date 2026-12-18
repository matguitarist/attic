import Foundation
import Testing
@testable import AtticEmulation

struct DolphinControllersTests {
    let folder: EmulationFolder
    let config: URL

    init() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "dolphin-\(UUID().uuidString)")
        folder = EmulationFolder(root: root)
        config = root.appending(path: "DolphinConfig")
    }

    private func ini(_ name: String) throws -> IniFile {
        IniFile(contents: try String(contentsOf: config.appending(path: name), encoding: .utf8))
    }

    @Test func samePadsGetTheirOwnNumber() {
        #expect(EmulationFolder.dolphinDevices(["PS4 Controller", "Xbox Series X Controller", "PS4 Controller"])
                == ["SDL/0/PS4 Controller", "SDL/0/Xbox Series X Controller", "SDL/1/PS4 Controller"])
    }

    @Test func eachPlayerGetsAPadAndAPort() throws {
        try folder.prepareDolphinControllers(players: ["PS4 Controller", "Xbox Series X Controller"], configDirectory: config)
        let pads = try ini("GCPadNew.ini")
        #expect(pads.value(section: "GCPad1", key: "Device") == "SDL/0/PS4 Controller")
        #expect(pads.value(section: "GCPad1", key: "Buttons/A") == "`Button S`")
        #expect(pads.value(section: "GCPad1", key: "Main Stick/Up") == "`Left Y+`")
        #expect(pads.value(section: "GCPad2", key: "Device") == "SDL/0/Xbox Series X Controller")
        #expect(pads.value(section: "GCPad3", key: "Device") == nil)
        #expect(try ini("Dolphin.ini").value(section: "Core", key: "SIDevice1") == "6")
    }

    @Test func aPadSetUpInDolphinStays() throws {
        try FileManager.default.createDirectory(at: config, withIntermediateDirectories: true)
        try "[GCPad1]\nDevice = SDL/0/My Arcade Stick\nButtons/A = `Button E`\n[GCPad2]\nDevice = Quartz/0/Keyboard & Mouse\n"
            .write(to: config.appending(path: "GCPadNew.ini"), atomically: true, encoding: .utf8)
        try folder.prepareDolphinControllers(players: ["PS4 Controller", "Xbox Series X Controller"], configDirectory: config)
        let pads = try ini("GCPadNew.ini")
        #expect(pads.value(section: "GCPad1", key: "Device") == "SDL/0/My Arcade Stick")
        #expect(pads.value(section: "GCPad1", key: "Buttons/A") == "`Button E`")
        #expect(pads.value(section: "GCPad2", key: "Device") == "SDL/0/Xbox Series X Controller", "player 2 keeps port 2")
    }

    @Test func atticTakesBackItsOwnPadForAnotherController() throws {
        try folder.prepareDolphinControllers(players: ["PS4 Controller"], configDirectory: config)
        try folder.prepareDolphinControllers(players: ["Xbox Series X Controller"], configDirectory: config)
        #expect(try ini("GCPadNew.ini").value(section: "GCPad1", key: "Device") == "SDL/0/Xbox Series X Controller")
    }

    @Test func newHotkeysKeepDolphinsKeyboardShortcuts() throws {
        try folder.prepareDolphinControllers(players: ["PS4 Controller"], configDirectory: config)
        let hotkeys = try ini("Hotkeys.ini")
        #expect(hotkeys.value(section: "Hotkeys", key: "Device") == "Quartz/0/Keyboard & Mouse")
        #expect(hotkeys.value(section: "Hotkeys", key: "Load State/Load State Slot 1") == "F1")
        #expect(hotkeys.value(section: "Hotkeys", key: "General/Stop")
                == "Escape | (`SDL/0/PS4 Controller:Back` & `SDL/0/PS4 Controller:Start`)")
        #expect(hotkeys.value(section: "Hotkeys", key: "Save State/Save to Selected Slot")
                == "(`SDL/0/PS4 Controller:Back` & `SDL/0/PS4 Controller:Shoulder R`)")
    }

    @Test func turningHotkeysOffPutsDolphinsBackAndLeavesTheUsersAlone() throws {
        try folder.prepareDolphinControllers(players: ["PS4 Controller"], configDirectory: config)
        var hotkeys = try ini("Hotkeys.ini")
        hotkeys.set(section: "Hotkeys", key: "Load State/Load from Selected Slot", value: "`L`")
        try hotkeys.contents.write(to: config.appending(path: "Hotkeys.ini"), atomically: true, encoding: .utf8)

        try folder.prepareDolphinControllers(players: ["PS4 Controller"], configDirectory: config, quitCombo: false, stateHotkeys: false)
        hotkeys = try ini("Hotkeys.ini")
        #expect(hotkeys.value(section: "Hotkeys", key: "General/Stop") == "Escape")
        #expect(hotkeys.value(section: "Hotkeys", key: "Save State/Save to Selected Slot") == nil)
        #expect(hotkeys.value(section: "Hotkeys", key: "Load State/Load from Selected Slot") == "`L`")
    }
}
