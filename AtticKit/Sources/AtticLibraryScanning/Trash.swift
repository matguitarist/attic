import Foundation
import PictureKit

/// The one way Attic moves something to the Trash.
///
/// When two threads make a process's first moves to the Trash at the same
/// moment, macOS refuses one of them (`dirNFErr`, "Directory not found"),
/// though the file is there. One at a time, it never does. PictureKit moves
/// files there too, so Attic's moves take turns with the kit's, through it.
/// Nothing in Attic calls `trashItem`; `TrashTests` checks.
public enum Trash {
    public static func move(_ url: URL) throws {
        _ = try moveKeepingTrack(of: url)
    }

    /// The same, returning where `url` is in the Trash, to put it back.
    public static func moveKeepingTrack(of url: URL) throws -> URL {
        try Disposal.moveToTrash(url)
    }
}
