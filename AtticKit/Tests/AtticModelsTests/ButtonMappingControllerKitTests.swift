import Foundation
import Testing
@testable import AtticModels

struct PhysicalButtonTests {
    @Test func savedMappingsStillLoad() throws {
        let json = #"{"overrides":{"b":"right","a":"bottom"}}"#
        let mapping = try JSONDecoder().decode(ButtonMapping.self, from: Data(json.utf8))
        #expect(mapping == .init(overrides: [.b: .right, .a: .bottom]))
    }

    @Test func homeCanNotBeMappedAndHasNoRetroArchButton() {
        #expect(!PhysicalButton.mappable.contains(.home))
        #expect(PhysicalButton.mappable.count == 16)
        #expect(PhysicalButton.home.retroArchMFiIndex == nil)
    }

    @Test func pcsx2NamesFaceButtonsByCompassPoint() {
        #expect(PhysicalButton.bottom.pcsx2Name == "FaceSouth")
        #expect(PhysicalButton.top.pcsx2Name == "FaceNorth")
        #expect(PhysicalButton.l2.pcsx2Name == "+LeftTrigger")
    }

    @Test func savedLayoutsStillLoad() throws {
        let settings = try JSONDecoder().decode(ControllerSettings.self, from: Data(#"{"layout":"nintendo"}"#.utf8))
        #expect(settings.layout == .nintendo)
        #expect(settings.layout.confirm == .right)
        #expect(settings.stateHotkeys && settings.onlyControllerInUse, "new settings start on")
    }
}
