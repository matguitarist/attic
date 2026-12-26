import Foundation
import Testing
@testable import AtticLibraryScanning

struct TrashTests {
    private let base = FileManager.default.temporaryDirectory.appending(path: "TrashTests-\(UUID().uuidString)")

    private func folder(_ name: String) throws -> URL {
        let url = base.appending(path: name)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: url.appending(path: "a.png"))
        return url
    }

    /// macOS refuses one of two first moves made at the same moment, so
    /// every move has to wait for its turn in `Trash.move`.
    @Test func everyMoveToTheTrashGoesThroughTrash() throws {
        var root = URL(filePath: #filePath)
        for _ in 0..<4 { root.deleteLastPathComponent() }
        var strays: [String] = []
        var seen = 0
        for sources in ["Attic", "AtticKit/Sources"] {
            let files = FileManager.default.enumerator(at: root.appending(path: sources), includingPropertiesForKeys: nil)
            while let file = files?.nextObject() as? URL {
                guard file.pathExtension == "swift" else { continue }
                seen += 1
                let text = try String(contentsOf: file, encoding: .utf8)
                // ArchiveKit's own `.trash` doesn't take turns either.
                if text.contains("trashItem(") || text.contains("Disposal = .trash") { strays.append(file.lastPathComponent) }
            }
        }
        #expect(seen > 100)
        #expect(strays.sorted() == [])
    }

    @Test func tidyingSaysWhatTheTrashRefused() throws {
        defer { try? FileManager.default.removeItem(at: base) }
        let locked = try folder("locked/images")
        let parent = locked.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: parent.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: parent.path) }
        var plan = MediaTidyPlan()
        plan.discard(locked, .leftoverMedia)
        #expect(MediaTidier.apply(plan).leftBehind == [locked])
        #expect(FileManager.default.fileExists(atPath: locked.path))
    }
}
