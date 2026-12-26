import Foundation

/// The one way Attic moves something to the Trash.
///
/// When two threads make a process's first moves to the Trash at the same
/// moment, macOS refuses one of them (`dirNFErr`, "Directory not found"),
/// though the file is there. One at a time, it never does. So nothing else
/// in Attic calls `trashItem`; `TrashTests` checks.
public enum Trash {
    private static let turn = NSLock()

    public static func move(_ url: URL) throws {
        _ = try moveKeepingTrack(of: url)
    }

    /// The same, returning where `url` is in the Trash, to put it back.
    public static func moveKeepingTrack(of url: URL) throws -> URL {
        try turn.withLock {
            var inTrash: NSURL?
            try FileManager.default.trashItem(at: url, resultingItemURL: &inTrash)
            return inTrash as URL? ?? url
        }
    }
}
