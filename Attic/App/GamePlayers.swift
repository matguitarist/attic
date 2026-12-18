import GameController
import ControllerKit

/// Who plays which player in a game Attic starts: the controller used last is player 1, the others follow in the
/// order macOS lists them. Attic numbers them itself because SDL's own order changes from one run to the next.
@MainActor
enum GamePlayers {
    /// Each player's controller as programs built on SDL name it ("PS4 Controller"), player 1 first.
    static func sdlNames() -> [String] {
        let pads = GCController.controllers().filter { $0.extendedGamepad != nil }
        let ordered = pads.filter { $0 === GCController.current } + pads.filter { $0 !== GCController.current }
        let hardware = ControllerHardware.match(names: ordered.map(\.vendorName), in: ControllerHardware.connected())
        return zip(ordered, hardware).map { pad, hardware in
            ConnectedController(name: pad.vendorName, category: pad.productCategory, hardware: hardware).sdlName
        }
    }
}
