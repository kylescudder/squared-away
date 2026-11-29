@testable import AppUnderTest
import XCTest

final class DiceTests: XCTestCase {
    func testDiceCoverEverySquareExactlyOnce() {
        let faces = Dice.all.flatMap(\.faces)
        XCTAssertEqual(faces.count, Board.cellCount)
        XCTAssertEqual(Set(faces).count, Board.cellCount)
    }

    func testEveryDieHasSixPrintedFaces() {
        XCTAssertTrue(Dice.all.allSatisfy { $0.physicalFaces.count == 6 })
    }

    func testThereAre62208Puzzles() {
        XCTAssertEqual(Dice.puzzleCount, 62_208)
    }

    func testPuzzleNumbersRoundTrip() {
        for number in [1, 2, 777, 31_104, 62_207, 62_208] {
            XCTAssertEqual(Puzzle(number: number)?.number, number)
        }
        XCTAssertNil(Puzzle(number: 0))
        XCTAssertNil(Puzzle(number: 62_209))
    }

    func testARollAlwaysGivesSevenDifferentBlockers() {
        var generator = SeededGenerator(seed: 42)
        for _ in 0..<200 {
            let puzzle = Puzzle.roll(using: &generator)
            XCTAssertEqual(Set(puzzle.blockers).count, 7)
            XCTAssertEqual(puzzle.blockerMask.nonzeroBitCount, 7)
        }
    }

    func testCellLabels() {
        XCTAssertEqual(Cell(label: "A1"), Cell(row: 0, col: 0))
        XCTAssertEqual(Cell(label: "f6"), Cell(row: 5, col: 5))
        XCTAssertNil(Cell(label: "G1"))
        XCTAssertNil(Cell(label: "A7"))
        XCTAssertEqual(Cell(row: 2, col: 3).label, "C4")
    }
}

final class PieceTests: XCTestCase {
    func testPiecesFillTheBoardAroundSevenBlockers() {
        XCTAssertEqual(PieceKind.allCases.reduce(0) { $0 + $1.cellCount }, Board.cellCount - 7)
    }

    func testDistinctOrientationCounts() {
        let expected: [PieceKind: Int] = [
            .dot: 1, .domino: 2, .bar3: 2, .corner: 4, .bar4: 2,
            .square: 1, .tee: 4, .ell: 8, .zig: 4,
        ]
        for piece in PieceKind.allCases {
            XCTAssertEqual(piece.distinctOrientations.count, expected[piece], "\(piece)")
        }
    }

    func testFourTurnsGetBackToTheStart() {
        var orientation = Orientation.identity
        for _ in 0..<4 { orientation = orientation.rotatedClockwise() }
        XCTAssertEqual(orientation, .identity)
    }

    func testMirroringTwiceGetsBackToTheStart() {
        for start in Orientation.all {
            XCTAssertEqual(PieceKind.ell.cells(start.mirrored().mirrored()), PieceKind.ell.cells(start))
        }
    }

    func testMirrorFlipsLeftToRightOnScreen() {
        // The L's foot points right; mirrored it points left.
        let mirrored = PieceKind.ell.cells(Orientation.identity.mirrored())
        XCTAssertEqual(Set(mirrored), [Cell(row: 0, col: 1), Cell(row: 1, col: 1), Cell(row: 2, col: 1), Cell(row: 2, col: 0)])
    }

    func testTurningIsClockwise() {
        // The T points down; one clockwise turn makes it point left.
        let turned = PieceKind.tee.cells(Orientation.identity.rotatedClockwise())
        XCTAssertEqual(Set(turned), [Cell(row: 0, col: 1), Cell(row: 1, col: 1), Cell(row: 2, col: 1), Cell(row: 1, col: 0)])
    }
}

final class SolverTests: XCTestCase {
    func testSolutionsAreValidAndCoverTheBoard() throws {
        for number in [1, 9_001, 40_000, 62_208] {
            let puzzle = Puzzle(number: number)!
            let result = Solver.solve(puzzle)
            let solution = try XCTUnwrap(result.first)
            XCTAssertEqual(Set(solution.map(\.piece)), Set(PieceKind.allCases))
            var covered = puzzle.blockerMask
            for placement in solution {
                XCTAssertTrue(placement.isOnBoard)
                XCTAssertEqual(placement.mask & covered, 0, "overlap in puzzle \(number)")
                covered |= placement.mask
            }
            XCTAssertEqual(covered, Board.fullMask)
        }
    }

    func testRandomRollsAreSolvable() {
        var generator = SeededGenerator(seed: 7)
        for _ in 0..<100 {
            XCTAssertTrue(Solver.solve(Puzzle.roll(using: &generator)).isSolvable)
        }
    }

    func testCountRespectsLimit() {
        let puzzle = Puzzle(number: 1)!
        XCTAssertEqual(Solver.solve(puzzle, limit: 3).count, 3)
    }

    func testWrongPieceTotalHasNoSolution() {
        let puzzle = Puzzle(number: 1)!
        XCTAssertFalse(Solver.solve(occupied: puzzle.blockerMask, pieces: [.dot]).isSolvable)
    }

    func testColourImbalanceMatchesEmptySquares() {
        for number in stride(from: 1, through: Dice.puzzleCount, by: 997) {
            let puzzle = Puzzle(number: number)!
            let empty = (~puzzle.blockerMask & Board.fullMask).cells
            let light = empty.filter { !$0.isDark }.count
            XCTAssertEqual(puzzle.colourImbalance, light - (empty.count - light))
            // The dot, both 3-pieces and the T can absorb at most 5.
            XCTAssertLessThanOrEqual(abs(puzzle.colourImbalance), 5)
        }
    }
}

@MainActor
final class PracticeModelTests: XCTestCase {
    private func makeModel() -> (PracticeModel, StatsStore) {
        let suite = "tests.\(UUID().uuidString)"
        let stats = StatsStore(defaults: UserDefaults(suiteName: suite)!)
        return (PracticeModel(stats: stats), stats)
    }

    func testPlacingTheSolutionFinishesAndRecordsACleanSolve() async {
        let (model, stats) = makeModel()
        await model.load(number: 12_345)
        XCTAssertEqual(model.phase, .playing)
        let solution = model.rated!.solution
        for placement in solution {
            XCTAssertTrue(model.place(placement))
        }
        XCTAssertEqual(model.phase, .solved)
        XCTAssertEqual(stats.records.count, 1)
        XCTAssertFalse(stats.records[0].assisted)
        XCTAssertEqual(stats.records[0].puzzleNumber, 12_345)
        XCTAssertTrue(model.lastSolveWasBest)
    }

    func testCannotPlaceOnABlockerOrAnotherPiece() async {
        let (model, _) = makeModel()
        await model.load(number: 500)
        let blocker = model.puzzle!.blockers[0]
        XCTAssertFalse(model.place(Placement(piece: .dot, orientation: .identity, origin: blocker)))
        let free = (~model.occupied() & Board.fullMask).cells[0]
        XCTAssertTrue(model.place(Placement(piece: .dot, orientation: .identity, origin: free)))
        XCTAssertFalse(model.canPlace(Placement(piece: .domino, orientation: .identity, origin: free)))
    }

    func testHintMarksTheSolveAsAssisted() async {
        let (model, stats) = makeModel()
        await model.load(number: 2_024)
        model.showHint()
        XCTAssertNotNil(model.hint)
        for placement in model.rated!.solution { model.place(placement) }
        XCTAssertEqual(model.phase, .solved)
        XCTAssertTrue(stats.records[0].assisted)
        XCTAssertNil(stats.best)
    }

    func testRevealKeepsPiecesAlreadyPlacedWhenPossible() async {
        let (model, stats) = makeModel()
        await model.load(number: 31_000)
        let first = model.rated!.solution[0]
        model.place(first)
        model.revealSolution()
        XCTAssertEqual(model.phase, .revealed)
        XCTAssertEqual(model.placements[first.piece], first)
        XCTAssertEqual(model.placements.count, 9)
        XCTAssertTrue(stats.records.isEmpty)
    }

    func testCoachFlagsADeadEnd() async {
        let (model, _) = makeModel()
        model.coachEnabled = true
        await model.load(number: 1)
        // Find any placement that leaves the board unsolvable.
        let occupied = model.occupied()
        let candidates = PieceKind.allCases.lazy.flatMap { piece in
            piece.distinctOrientations.lazy.flatMap { orientation in
                (0..<Board.cellCount).lazy.map { Placement(piece: piece, orientation: orientation, origin: Cell(index: $0)) }
            }
        }
        let deadEnd = candidates.first { placement in
            placement.isOnBoard && placement.mask & occupied == 0
                && !Solver.solve(occupied: occupied | placement.mask, pieces: PieceKind.allCases.filter { $0 != placement.piece }).isSolvable
        }
        guard let placement = deadEnd else {
            XCTFail("expected some placement to be a dead end")
            return
        }
        XCTAssertFalse(model.isDeadEnd)
        model.place(placement)
        XCTAssertTrue(model.isDeadEnd)
    }

    func testResetPutsTheRollBackAsDealt() async {
        let (model, _) = makeModel()
        await model.load(number: 19_410)
        XCTAssertFalse(model.canReset)
        let start = model.startDate
        let solution = model.rated!.solution
        model.place(solution[0])
        model.place(solution[1])
        model.rotate(.tee)
        model.showHint()
        XCTAssertTrue(model.canReset)

        model.reset()

        XCTAssertTrue(model.placements.isEmpty)
        XCTAssertEqual(model.trayOrientation(.tee), .identity)
        XCTAssertNil(model.hint)
        XCTAssertNil(model.message)
        XCTAssertNil(model.selected)
        XCTAssertFalse(model.isDeadEnd)
        XCTAssertFalse(model.canReset)
        XCTAssertEqual(model.phase, .playing)
        XCTAssertEqual(model.startDate, start, "the clock keeps running")
        XCTAssertTrue(model.assisted, "help used before a reset still counts")
    }

    func testUndoStepsBackThroughBoardChanges() async {
        let (model, _) = makeModel()
        await model.load(number: 7_777)
        XCTAssertFalse(model.canUndo)
        let solution = model.rated!.solution
        let first = solution[0], second = solution[1]
        model.place(first)
        model.place(second)
        model.returnToTray(first.piece)
        model.reset()
        XCTAssertTrue(model.placements.isEmpty)

        model.undo() // the reset
        XCTAssertEqual(model.placements, [second.piece: second])
        model.undo() // the take back
        XCTAssertEqual(model.placements, [first.piece: first, second.piece: second])
        model.undo() // the second place
        XCTAssertEqual(model.placements, [first.piece: first])
        model.undo() // the first place
        XCTAssertTrue(model.placements.isEmpty)
        XCTAssertFalse(model.canUndo)
    }

    func testUndoPutsAMovedOrTurnedPieceBack() async {
        let (model, _) = makeModel()
        await model.load(number: 4_321)
        let bar = model.rated!.solution.first { $0.piece == .bar4 }!
        model.place(bar)
        if model.rotate(.bar4) {
            model.undo()
            XCTAssertEqual(model.placements[.bar4], bar)
            XCTAssertEqual(model.trayOrientation(.bar4), bar.orientation)
        }
        // A tray turn isn't a step of its own.
        model.rotate(.tee)
        model.undo()
        XCTAssertTrue(model.placements.isEmpty)
        XCTAssertNotEqual(model.trayOrientation(.tee), .identity)
    }

    func testDoubleTapTakesAPieceBackWithoutTurningIt() async {
        let (model, _) = makeModel()
        await model.load(number: 4_321)
        let piece = model.rated!.solution.first { $0.piece == .ell }!
        model.place(piece)
        let start = Date.now
        model.tapOnBoard(.ell, at: start)
        XCTAssertTrue(model.tapOnBoard(.ell, at: start.addingTimeInterval(0.2)))
        XCTAssertNil(model.placements[.ell])
        XCTAssertEqual(model.trayOrientation(.ell), piece.orientation, "the first tap's turn is cancelled")
        model.undo()
        XCTAssertEqual(model.placements[.ell], piece, "one undo puts it back as it was")
    }

    func testSlowTapsJustTurn() async {
        let (model, _) = makeModel()
        await model.load(number: 4_321)
        let piece = model.rated!.solution.first { $0.piece == .ell }!
        model.place(piece)
        let start = Date.now
        model.tapOnBoard(.ell, at: start)
        model.tapOnBoard(.ell, at: start.addingTimeInterval(1))
        XCTAssertNotNil(model.placements[.ell])
    }

    func testAutoFlipLandsTheFlippedSideWhenOnlyThatFits() async throws {
        let (model, _) = makeModel()
        await model.load(number: 1)
        // A spot where a piece doesn't fit as it is, but does flipped over.
        let spots = PieceKind.allCases.lazy.flatMap { piece in
            piece.distinctOrientations.lazy.flatMap { orientation in
                (0..<Board.cellCount).lazy.map { Placement(piece: piece, orientation: orientation, origin: Cell(index: $0)) }
            }
        }
        let spot = try XCTUnwrap(spots.first { spot in
            let flipped = Placement(piece: spot.piece, orientation: spot.orientation.mirrored(), origin: spot.origin)
            return !model.canPlace(spot) && model.canPlace(flipped)
                && spot.piece.cells(spot.orientation) != spot.piece.cells(flipped.orientation)
        })
        let landing = try XCTUnwrap(model.landing(for: spot))
        XCTAssertNotEqual(landing.orientation, spot.orientation)
        XCTAssertEqual(landing.origin, spot.origin)
        XCTAssertTrue(model.place(landing))
        XCTAssertEqual(model.trayOrientation(spot.piece), landing.orientation)

        model.undo()
        model.autoFlipEnabled = false
        XCTAssertNil(model.landing(for: spot))
    }

    func testRotatingAPlacedPieceKeepsItOnTheBoard() async {
        let (model, _) = makeModel()
        await model.load(number: 4_321)
        let bar = model.rated!.solution.first { $0.piece == .bar4 }!
        model.place(bar)
        if model.rotate(.bar4) {
            XCTAssertTrue(model.placements[.bar4]!.isOnBoard)
            XCTAssertNotEqual(model.placements[.bar4]!.orientation, bar.orientation)
        } else {
            XCTAssertEqual(model.placements[.bar4], bar)
        }
    }
}

@MainActor
final class StatsStoreTests: XCTestCase {
    func testBestAndAveragesIgnoreAssistedSolves() {
        let stats = StatsStore(defaults: UserDefaults(suiteName: "tests.\(UUID().uuidString)")!)
        XCTAssertTrue(stats.record(.init(puzzleNumber: 1, seconds: 60, date: .now, assisted: false, solutionCount: 100)))
        XCTAssertFalse(stats.record(.init(puzzleNumber: 2, seconds: 10, date: .now, assisted: true, solutionCount: 100)))
        XCTAssertTrue(stats.record(.init(puzzleNumber: 3, seconds: 40, date: .now, assisted: false, solutionCount: 100)))
        XCTAssertEqual(stats.best?.seconds, 40)
        XCTAssertEqual(stats.overallAverage, 50)
        XCTAssertNil(stats.recentAverage(5))
    }

    func testHistoryPersists() {
        let suite = "tests.\(UUID().uuidString)"
        let stats = StatsStore(defaults: UserDefaults(suiteName: suite)!)
        stats.record(.init(puzzleNumber: 9, seconds: 33, date: .now, assisted: false, solutionCount: 5))
        let reloaded = StatsStore(defaults: UserDefaults(suiteName: suite)!)
        XCTAssertEqual(reloaded.records.map(\.puzzleNumber), [9])
    }

    func testTimeFormatting() {
        XCTAssertEqual(TimeFormat.short(42.37), "42.3s")
        XCTAssertEqual(TimeFormat.short(65.2), "1:05.2")
        XCTAssertEqual(TimeFormat.clock(65.2), "1:05.2")
    }
}

/// A small deterministic generator so roll tests are repeatable.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
