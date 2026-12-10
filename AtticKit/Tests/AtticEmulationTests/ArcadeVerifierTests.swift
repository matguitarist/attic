import Foundation
import Testing
@testable import AtticEmulation

@Suite("Arcade set verification")
struct ArcadeVerifierTests {
    private let root: URL
    private let dats: URL
    private let roms: URL
    private let bios: URL

    init() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "ArcadeVerifierTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        dats = root.appending(path: "DATs", directoryHint: .isDirectory)
        roms = root.appending(path: "ROMs/mame", directoryHint: .isDirectory)
        bios = root.appending(path: "BIOS", directoryHint: .isDirectory)
        for folder in [dats, roms, bios] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
    }

    private func crc(_ data: Data) -> String { String(format: "%08x", CoreUpdateChecker.crc32(of: data)) }
    private func chip(_ byte: UInt8) -> Data { Data(repeating: byte, count: 1024) }

    /// A zip of `files` (name → data) at `url`.
    private func zip(_ url: URL, _ files: [String: Data]) throws {
        let work = root.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        for (name, data) in files { try data.write(to: work.appending(path: name)) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
        process.arguments = ["-q", "-j", url.path] + files.keys.sorted().map { work.appending(path: $0).path }
        try process.run()
        process.waitUntilExit()
    }

    /// MAME's -listxml, much shortened: a game, its clone, and a GD-ROM
    /// game with a disc image.
    private func writeMAMEList() throws {
        let xml = """
        <?xml version="1.0"?>
        <mame build="0.289 (mame0289)">
          <machine name="game" romof="board">
            <description>A Game (World, set 1)</description>
            <rom name="g1.bin" size="1024" crc="\(crc(chip(1)))"/>
            <rom name="g2.bin" size="1024" crc="\(crc(chip(2)))"/>
            <rom name="bios.bin" merge="bios.bin" bios="v1" size="1024" crc="\(crc(chip(9)))"/>
            <rom name="unknown.bin" size="1024" status="nodump"/>
          </machine>
          <machine name="gamej" cloneof="game" romof="game">
            <description>A Game (Japan)</description>
            <rom name="g1.bin" merge="g1.bin" size="1024" crc="\(crc(chip(1)))"/>
            <rom name="g2j.bin" size="1024" crc="\(crc(chip(3)))"/>
          </machine>
          <machine name="gdgame" romof="board">
            <description>A GD-ROM Game</description>
            <rom name="pic.pic" size="1024" crc="\(crc(chip(4)))"/>
            <disk name="gdl-0001" sha1="\(String(repeating: "ab", count: 20))"/>
          </machine>
          <machine name="board" isbios="yes">
            <description>The Board BIOS</description>
          </machine>
        </mame>
        """
        try Data(xml.utf8).write(to: dats.appending(path: "mame.xml"))
    }

    private func load(_ wanted: Set<String>) -> ArcadeVerifier {
        ArcadeVerifier.load(from: dats, wanted: wanted, cacheDirectory: root.appending(path: "cache"))
    }

    @Test func aSetIsRebuiltFromLooseFilesAndTheLeftoversFound() throws {
        try writeMAMEList()
        // A zip with another version's g1.bin, the right one unpacked
        // beside it, and an unpacked clone's chip no set here uses.
        try zip(roms.appending(path: "game.zip"), ["g1.bin": chip(7), "g2.bin": chip(2)])
        let loose = roms.appending(path: "game", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: loose.appending(path: "gamej"), withIntermediateDirectories: true)
        try chip(1).write(to: loose.appending(path: "g1.bin"))
        try chip(2).write(to: loose.appending(path: "g2.bin"))
        try chip(3).write(to: loose.appending(path: "gamej/g2j.bin"))
        // The board's BIOS set the game boots from.
        try zip(bios.appending(path: "board.zip"), ["bios.bin": chip(9)])
        // A clone unpacked on its own: its zip gets only its own chip.
        let clone = roms.appending(path: "gamej", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: clone, withIntermediateDirectories: true)
        try chip(3).write(to: clone.appending(path: "g2j.bin"))
        // A set nothing here completes.
        try FileManager.default.createDirectory(at: roms.appending(path: "gdgame"), withIntermediateDirectories: true)

        let verifier = load(["game", "gamej", "gdgame"])
        let plan = verifier.rebuildPlan(folder: roms, preferring: .mame)
        #expect(plan.rebuilds.map(\.name) == ["game", "gamej"])
        let game = try #require(plan.rebuilds.first)
        #expect(game.parts.first { $0.name == "g1.bin" }?.entry == nil)
        #expect(game.parts.first { $0.name == "g2.bin" }?.entry == "g2.bin")
        #expect(plan.rebuilds.last?.parts.map(\.name) == ["g2j.bin"])
        // The old zip's g1.bin, another version's, is replaced.
        #expect(game.dropped == ["g1.bin"])
        #expect(plan.incomplete.map(\.name) == ["gdgame"])
        #expect(plan.incomplete.first?.missing == [SetProblems.File(name: "pic.pic", expected: crc(chip(4)))])
        #expect(Set(plan.leftovers.map(\.lastPathComponent)) == ["g1.bin", "g2.bin", "g2j.bin"])
        #expect(plan.leftovers.count == 4)

        for rebuild in plan.rebuilds { try ArcadeVerifier.rebuild(rebuild) }
        #expect(verifier.check(roms.appending(path: "game.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .verified)
        #expect(verifier.check(roms.appending(path: "gamej.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .verified)
        // Whole now: nothing more to rebuild.
        #expect(verifier.rebuildPlan(folder: roms, preferring: .mame).rebuilds.isEmpty)
    }

    @Test func aCompleteSetIsVerified() throws {
        try writeMAMEList()
        try zip(roms.appending(path: "game.zip"), ["g1.bin": chip(1), "g2.bin": chip(2)])
        // It boots from its board's BIOS set.
        try zip(bios.appending(path: "board.zip"), ["bios.bin": chip(9)])
        let check = load(["game"]).check(roms.appending(path: "game.zip"), preferring: .mame, biosDirectory: bios)
        #expect(check?.verdict == .verified)
        #expect(check?.name == "A Game")
    }

    @Test func missingAndWrongChipsAreTold() throws {
        try writeMAMEList()
        try zip(roms.appending(path: "game.zip"), ["g1.bin": chip(7)])
        let check = load(["game"]).check(roms.appending(path: "game.zip"), preferring: .mame, biosDirectory: bios)
        #expect(check?.verdict == .differs)
        #expect(check?.detail?.contains("MAME 0.289") == true)
        // The CRC the chip should have, and the one it has.
        #expect(check?.problems?.otherVersionROMs == [SetProblems.File(name: "g1.bin", expected: crc(chip(1)), found: crc(chip(7)))])
        #expect(check.flatMap { $0.problems?.json }.flatMap(SetProblems.init(json:)) == check?.problems)

        try FileManager.default.removeItem(at: roms.appending(path: "game.zip"))
        try zip(roms.appending(path: "game.zip"), ["g1.bin": chip(1)])
        #expect(load(["game"]).check(roms.appending(path: "game.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .incomplete)
    }

    @Test func aCloneTakesItsParentsChips() throws {
        try writeMAMEList()
        try zip(roms.appending(path: "game.zip"), ["g1.bin": chip(1), "g2.bin": chip(2)])
        try zip(roms.appending(path: "gamej.zip"), ["g2j.bin": chip(3)])
        let verifier = load(["game", "gamej"])
        #expect(verifier.check(roms.appending(path: "gamej.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .verified)
        // Without its parent, it lacks g1.bin.
        try FileManager.default.removeItem(at: roms.appending(path: "game.zip"))
        #expect(verifier.check(roms.appending(path: "gamej.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .incomplete)
    }

    @Test func aDiscImageIsCheckedByItsHeader() throws {
        try writeMAMEList()
        try zip(roms.appending(path: "gdgame.zip"), ["pic.pic": chip(4)])
        let verifier = load(["gdgame"])
        #expect(verifier.check(roms.appending(path: "gdgame.zip"), preferring: .mame, biosDirectory: bios)?.detail?.contains("gdl-0001.chd") == true)

        // A CHD v5 header, with the disc's SHA-1 at byte 84.
        var header = Data("MComprHD".utf8) + Data([0, 0, 0, 124, 0, 0, 0, 5]) + Data(count: 68)
        header += Data(repeating: 0xab, count: 20) + Data(count: 20)
        header.replaceSubrange(56..<64, with: Self.hunkAndUnitBytes)
        let folder = roms.appending(path: "gdgame", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try header.write(to: folder.appending(path: "gdl-0001.chd"))
        #expect(verifier.check(roms.appending(path: "gdgame.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .verified)

        header.replaceSubrange(84..<104, with: Data(repeating: 0xcd, count: 20))
        try header.write(to: folder.appending(path: "gdl-0001.chd"))
        #expect(verifier.check(roms.appending(path: "gdgame.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .differs)
    }

    /// A CD's 19,584-byte hunks of 2,448-byte units: a header without them isn't a CHD.
    static let hunkAndUnitBytes = Data([0, 0, 0x4C, 0x80, 0, 0, 0x09, 0x90])

    @Test func aLooseDiscImageGoesIntoItsSetsFolder() throws {
        try writeMAMEList()
        try zip(roms.appending(path: "gdgame.zip"), ["pic.pic": chip(4)])
        // The right disc, by its SHA-1, under any name beside the zips.
        var header = Data("MComprHD".utf8) + Data([0, 0, 0, 124, 0, 0, 0, 5]) + Data(count: 68)
        header += Data(repeating: 0xab, count: 20) + Data(count: 20)
        header.replaceSubrange(56..<64, with: Self.hunkAndUnitBytes)
        try header.write(to: roms.appending(path: "gdl-0001.chd"))
        let verifier = load(["gdgame"])
        let plan = verifier.rebuildPlan(folder: roms, preferring: .mame)
        let move = try #require(plan.discMoves.first)
        #expect(move.to == roms.appending(path: "gdgame/gdl-0001.chd"))
        // Disc images are never leftovers.
        #expect(plan.leftovers.isEmpty)
        try ArcadeVerifier.move(move)
        #expect(verifier.check(roms.appending(path: "gdgame.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .verified)
        #expect(verifier.rebuildPlan(folder: roms, preferring: .mame).discMoves.isEmpty)
    }

    @Test func anUnknownSetAndNoDAT() throws {
        try writeMAMEList()
        try zip(roms.appending(path: "other.zip"), ["x.bin": chip(5)])
        #expect(load(["other"]).check(roms.appending(path: "other.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .unknown)
        #expect(ArcadeVerifier.none.check(roms.appending(path: "other.zip"), preferring: .mame, biosDirectory: bios) == nil)
    }

    /// FinalBurn Neo lists each of a board's BIOS versions in every game:
    /// any one of them is enough.
    @Test func oneBIOSVersionIsEnough() throws {
        var games = ""
        for index in 0..<ArcadeVerifier.biosSharing {
            games += """
              <game name="ng\(index)" romof="neogeo">
                <description>Neo Game \(index)</description>
                <rom name="p\(index).bin" size="1024" crc="\(crc(chip(UInt8(100 + index))))"/>
                <rom name="sp-s2.sp1" merge="sp-s2.sp1" size="1024" crc="\(crc(chip(10)))"/>
                <rom name="uni-bios.rom" merge="uni-bios.rom" size="1024" crc="\(crc(chip(11)))"/>
              </game>

            """
        }
        let dat = """
        <?xml version="1.0"?>
        <datafile>
          <header><name>FinalBurn Neo - Arcade Games</name></header>
        \(games)</datafile>
        """
        try Data(dat.utf8).write(to: dats.appending(path: "fbneo.dat"))
        try zip(roms.appending(path: "ng0.zip"), ["p0.bin": chip(100)])
        let verifier = load(["ng0"])
        // No BIOS at all: the game can't start.
        #expect(verifier.check(roms.appending(path: "ng0.zip"), preferring: .fbneo, biosDirectory: bios)?.detail?.contains("neogeo.zip") == true)
        // One version of it, in the BIOS folder: enough.
        try zip(bios.appending(path: "neogeo.zip"), ["sp-s2.sp1": chip(10)])
        #expect(verifier.check(roms.appending(path: "ng0.zip"), preferring: .fbneo, biosDirectory: bios)?.verdict == .verified)
    }

    /// Astro Chase takes its Atari XL chips from maxaflex.zip: without it,
    /// the BIOS set is missing, not three chips.
    @Test func chipsFromABIOSSetAreItsOwn() throws {
        let xml = """
        <?xml version="1.0"?>
        <mame build="0.289 (mame0289)">
          <machine name="mf_achas" romof="maxaflex">
            <description>Astro Chase (Max-A-Flex)</description>
            <rom name="ac.rom" size="1024" crc="\(crc(chip(1)))"/>
            <rom name="atarixl.rom" merge="atarixl.rom" size="1024" crc="\(crc(chip(2)))"/>
            <rom name="maxaflex.uc" merge="maxaflex.uc" size="1024" crc="\(crc(chip(3)))"/>
          </machine>
          <machine name="maxaflex" isbios="yes">
            <description>Max-A-Flex</description>
          </machine>
        </mame>
        """
        try Data(xml.utf8).write(to: dats.appending(path: "mame.xml"))
        try zip(roms.appending(path: "mf_achas.zip"), ["ac.rom": chip(1)])
        let verifier = load(["mf_achas"])
        let problems = verifier.check(roms.appending(path: "mf_achas.zip"), preferring: .mame, biosDirectory: bios)?.problems
        #expect(problems?.missingBIOS == "maxaflex.zip")
        #expect(problems?.missingROMs.isEmpty == true)
        #expect(problems?.biosROMs?.map(\.name) == ["atarixl.rom", "maxaflex.uc"])
        // In the BIOS folder, where MAME's core looks: mame/bios.
        let folder = ArcadeVerifier.biosSetFolder(for: .mame, in: bios)
        #expect(folder == bios.appending(path: "mame/bios", directoryHint: .isDirectory))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try zip(folder.appending(path: "maxaflex.zip"), ["atarixl.rom": chip(2), "maxaflex.uc": chip(3)])
        #expect(verifier.check(roms.appending(path: "mf_achas.zip"), preferring: .mame, biosDirectory: bios)?.verdict == .verified)
    }

    /// A game listed on its own whose chips are kept in another set's zip,
    /// and a game with BIOS versions of its own.
    @Test func chipsElsewhereAndAGamesOwnBIOS() throws {
        let dat = """
        <?xml version="1.0"?>
        <datafile>
          <header><name>FinalBurn Neo - Arcade Games</name></header>
          <game name="puzzle">
            <description>Puzzle</description>
            <rom name="p1.bin" size="1024" crc="\(crc(chip(1)))"/>
          </game>
          <game name="puzzler">
            <description>Puzzle R</description>
            <rom name="pr1.bin" size="1024" crc="\(crc(chip(2)))"/>
            <rom name="p1.bin" size="1024" crc="\(crc(chip(1)))"/>
          </game>
          <game name="maze">
            <description>Maze</description>
            <rom name="m1.bin" size="1024" crc="\(crc(chip(3)))"/>
            <rom name="maze-bios.sp1" size="1024" crc="\(crc(chip(4)))"/>
            <rom name="maze-bios_hack.sp1" size="1024" crc="\(crc(chip(5)))"/>
          </game>
        </datafile>
        """
        try Data(dat.utf8).write(to: dats.appending(path: "fbneo.dat"))
        try zip(roms.appending(path: "puzzle.zip"), ["p1.bin": chip(1)])
        try zip(roms.appending(path: "puzzler.zip"), ["pr1.bin": chip(2)])
        try zip(roms.appending(path: "maze.zip"), ["m1.bin": chip(3), "maze-bios.sp1": chip(4)])
        let verifier = load(["puzzle", "puzzler", "maze"])
        let puzzler = verifier.check(roms.appending(path: "puzzler.zip"), preferring: .fbneo, biosDirectory: bios)
        #expect(puzzler?.verdict == .incomplete)
        #expect(puzzler?.detail?.contains("puzzle.zip") == true)
        #expect(puzzler?.problems?.missingROMs.map(\.name) == ["p1.bin"])
        #expect(verifier.check(roms.appending(path: "maze.zip"), preferring: .fbneo, biosDirectory: bios)?.verdict == .verified)
    }

    @Test func arcadeDATsArentNoIntros() throws {
        try writeMAMEList()
        #expect(DATVerifier.load(from: dats).sets.isEmpty)
        #expect(ArcadeVerifier.isArcadeZip(URL(fileURLWithPath: "/x/mame0289lx.zip")))
    }

    /// Hikaru's case: MAME lists the BIOS versions as choices, and the
    /// EEPROMs' default contents, which most BIOS zips don't carry.
    @Test func aBIOSSetWithoutItsEEPROMDefaultsIsntMissing() throws {
        let xml = """
        <?xml version="1.0"?>
        <mame build="0.289 (mame0289)">
          <machine name="racer" romof="hikaru">
            <description>Racer</description>
            <rom name="r1.bin" size="1024" crc="\(crc(chip(1)))"/>
            <rom name="epr-23400a.ic94" merge="epr-23400a.ic94" bios="bios0" size="1024" crc="\(crc(chip(5)))"/>
            <rom name="epr-23400.ic94" merge="epr-23400.ic94" bios="bios1" size="1024" crc="\(crc(chip(6)))"/>
            <rom name="93c46.ic115" merge="93c46.ic115" size="128" crc="\(crc(chip(7)))"/>
            <rom name="x76f100.ic85" merge="x76f100.ic85" size="132" crc="\(crc(chip(8)))" status="baddump"/>
          </machine>
          <machine name="hikaru" isbios="yes">
            <description>Hikaru BIOS</description>
          </machine>
        </mame>
        """
        try Data(xml.utf8).write(to: dats.appending(path: "mame.xml"))
        try zip(roms.appending(path: "racer.zip"), ["r1.bin": chip(1)])
        try FileManager.default.createDirectory(at: bios.appending(path: "mame/bios"), withIntermediateDirectories: true)
        try zip(bios.appending(path: "mame/bios/hikaru.zip"), ["epr-23400a.ic94": chip(5), "epr-23400.ic94": chip(6)])
        let verifier = load(["racer"])
        let check = verifier.check(roms.appending(path: "racer.zip"), preferring: .mame, biosDirectory: bios)
        #expect(check?.problems?.missingBIOS == nil)
        #expect(check?.verdict == .verified)

        // Without the BIOS set, it's missing, with its chips to look for.
        try FileManager.default.removeItem(at: bios.appending(path: "mame/bios/hikaru.zip"))
        let missing = verifier.check(roms.appending(path: "racer.zip"), preferring: .mame, biosDirectory: bios)
        #expect(missing?.problems?.missingBIOS == "hikaru.zip")
        #expect(missing?.problems?.biosROMs?.map(\.name) == ["epr-23400a.ic94", "epr-23400.ic94"])
    }

    // MARK: - Keisho

    /// An installed Keisho whose games.xml lists a Model 2 game, its
    /// clone (with an alternate dump of one chip) and an I/O board.
    private func installKeisho() throws {
        let app = root.appending(path: "Emulators/Keisho/Keisho.app/Contents", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: app.appending(path: "MacOS"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: app.appending(path: "Resources"), withIntermediateDirectories: true)
        try Data().write(to: app.appending(path: "MacOS/Keisho"))
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!-- Keisho's comments may hold -- which XML forbids. -->
        <games>
          <game name="racer" board="model2">
            <title>Racer</title>
            <devices><device name="model1io"/></devices>
            <roms>
              <region name="ioboard"><file name="io.25" offset="0x0" crc="0x\(crc(chip(5)))"/></region>
              <region name="maincpu"><file name="r1.12" offset="0x0" crc="0x\(crc(chip(1)))"/></region>
              <region name="drivecpu" required="false"><file name="drive.ic12" offset="0x0" crc="0x\(crc(chip(8)))"/></region>
            </roms>
          </game>
          <game name="racerj" parent="racer" board="model2">
            <title>Racer (Japan)</title>
            <roms>
              <region name="maincpu"><file name="r1.12" offset="0x0" crc="0x\(crc(chip(1)))"/></region>
              <region name="prot"><file name="key.bin" offset="0x0" crc="0x\(crc(chip(2)))" alt_crc="0x\(crc(chip(3)))"/></region>
            </roms>
          </game>
        </games>
        """
        try Data(xml.utf8).write(to: app.appending(path: "Resources/games.xml"))
    }

    @Test func modelSetsAreCheckedAgainstTheInstalledKeisho() throws {
        try installKeisho()
        try zip(roms.appending(path: "racer.zip"), ["r1.12": chip(1)])
        try zip(roms.appending(path: "racerj.zip"), ["key.bin": chip(3)])
        let arcade = load(["racer", "racerj"])
        #expect(arcade.sources == [.keisho])
        #expect(arcade.canCheck(preferring: .keisho))
        // Nothing for the boards MAME runs until its list is there.
        #expect(!arcade.canCheck(preferring: .mame))

        // The I/O board's chip is in neither zip: missing, until its
        // device set is in the BIOS folder. The drive board's is optional.
        let racer = try #require(arcade.check(roms.appending(path: "racer.zip"), preferring: .keisho, biosDirectory: bios))
        #expect(racer.verdict == .incomplete)
        #expect(racer.problems?.missingROMs.map(\.name) == ["io.25"])
        #expect(racer.problems?.dat == "Keisho")
        try FileManager.default.createDirectory(at: bios.appending(path: "mame/bios"), withIntermediateDirectories: true)
        try zip(bios.appending(path: "mame/bios/model1io.zip"), ["io.25": chip(5)])
        #expect(arcade.check(roms.appending(path: "racer.zip"), preferring: .keisho, biosDirectory: bios)?.verdict == .verified)

        // The clone takes its shared chip from the parent's zip, and an
        // alternate dump of its own counts.
        let clone = try #require(arcade.check(roms.appending(path: "racerj.zip"), preferring: .keisho, biosDirectory: bios))
        #expect(clone.verdict == .verified)
        #expect(clone.name == "Racer (Japan)")
    }

    @Test func atticsCopyOfKeishosListStandsInUntilItIsInstalled() throws {
        let set = try #require(ArcadeVerifier.keishoSet(emulationRoot: root))
        #expect(set.name.hasPrefix("Keisho "))
        let daytona = try #require(set.machines["daytona"])
        #expect(daytona.title == "Daytona USA")
        #expect(set.parents["daytona"]?.contains("model1io") == true)
        #expect(set.machines.values.contains { $0.roms.contains { $0.alternates != nil } })
        // Model 3 too.
        #expect(set.machines["scud"] != nil)
    }
}
