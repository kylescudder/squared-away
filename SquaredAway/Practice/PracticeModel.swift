import Foundation
import Observation

/// One practice round: the roll, the pieces on the board, the clock and any
/// help used.
@MainActor
@Observable
final class PracticeModel {
    enum Phase: Equatable {
        case idle
        case rolling
        case playing
        case solved
        case revealed
    }

    /// The shortest time the dice tumble for, so a roll always looks like one.
    static let rollDuration: Duration = .milliseconds(750)

    private(set) var phase: Phase = .idle
    private(set) var rated: RatedPuzzle?
    private(set) var placements: [PieceKind: Placement] = [:]
    private(set) var trayOrientations: [PieceKind: Orientation] = [:]
    var selected: PieceKind?
    private(set) var startDate: Date?
    private(set) var finishSeconds: Double?
    private(set) var assisted = false
    private(set) var hint: Placement?
    private(set) var message: String?
    private(set) var isDeadEnd = false
    private(set) var lastSolveWasBest = false
    /// Warn as soon as the pieces on the board can't lead to a solution.
    var coachEnabled = false {
        didSet { refreshDeadEnd() }
    }

    let stats: StatsStore
    private var dealGeneration = 0

    init(stats: StatsStore) {
        self.stats = stats
    }

    var puzzle: Puzzle? { rated?.puzzle }

    var remaining: [PieceKind] {
        PieceKind.allCases.filter { placements[$0] == nil }
    }

    func trayOrientation(_ piece: PieceKind) -> Orientation {
        trayOrientations[piece] ?? .identity
    }

    func elapsed(at date: Date) -> Double {
        if let finishSeconds { return finishSeconds }
        guard let startDate else { return 0 }
        return date.timeIntervalSince(startDate)
    }

    var isInteractive: Bool { phase == .playing }

    // MARK: Dealing

    /// Rolls a new puzzle that matches the filter.
    func deal(_ filter: DealFilter) async {
        await start { RatedPuzzle.deal(filter) }
    }

    /// Plays a specific puzzle number.
    func load(number: Int) async {
        guard let puzzle = Puzzle(number: number) else { return }
        await start { RatedPuzzle(puzzle) }
    }

    private func start(_ make: @escaping @Sendable () -> RatedPuzzle) async {
        dealGeneration += 1
        let generation = dealGeneration
        phase = .rolling
        rated = nil
        resetRound()
        async let minimum: Void? = try? Task.sleep(for: Self.rollDuration)
        let next = await Task.detached(priority: .userInitiated, operation: make).value
        _ = await minimum
        guard generation == dealGeneration else { return }
        rated = next
        phase = .playing
        startDate = .now
    }

    private func resetRound() {
        placements = [:]
        trayOrientations = [:]
        selected = nil
        startDate = nil
        finishSeconds = nil
        assisted = false
        hint = nil
        message = nil
        isDeadEnd = false
        lastSolveWasBest = false
    }

    // MARK: Moving pieces

    func occupied(excluding piece: PieceKind? = nil) -> UInt64 {
        var mask = puzzle?.blockerMask ?? 0
        for (kind, placement) in placements where kind != piece {
            mask |= placement.mask
        }
        return mask
    }

    func canPlace(_ placement: Placement) -> Bool {
        isInteractive && placement.isOnBoard && placement.mask & occupied(excluding: placement.piece) == 0
    }

    @discardableResult
    func place(_ placement: Placement) -> Bool {
        guard canPlace(placement) else { return false }
        placements[placement.piece] = placement
        trayOrientations[placement.piece] = placement.orientation
        selected = placement.piece
        piecesChanged()
        return true
    }

    func returnToTray(_ piece: PieceKind) {
        guard isInteractive, placements[piece] != nil else { return }
        placements[piece] = nil
        piecesChanged()
    }

    /// True when there is anything for Reset to undo.
    var canReset: Bool {
        isInteractive && (!placements.isEmpty || !trayOrientations.isEmpty || hint != nil || message != nil)
    }

    /// Puts the roll back as it was dealt: every piece back in the tray the
    /// right way up and any hint gone. The clock keeps running and help
    /// already used still counts, so a reset can't tidy up a record.
    func reset() {
        guard canReset else { return }
        placements = [:]
        trayOrientations = [:]
        selected = nil
        piecesChanged()
    }

    /// Turns a piece a quarter clockwise. A piece on the board turns about
    /// its middle and nudges over a square if it has to; it stays put if it
    /// can't fit. Returns false when it couldn't turn.
    @discardableResult
    func rotate(_ piece: PieceKind) -> Bool {
        reorient(piece) { $0.rotatedClockwise() }
    }

    @discardableResult
    func mirror(_ piece: PieceKind) -> Bool {
        reorient(piece) { $0.mirrored() }
    }

    private func reorient(_ piece: PieceKind, _ change: (Orientation) -> Orientation) -> Bool {
        guard isInteractive else { return false }
        selected = piece
        guard let current = placements[piece] else {
            trayOrientations[piece] = change(trayOrientation(piece))
            return true
        }
        let orientation = change(current.orientation)
        let oldCells = current.cells
        let newShape = piece.cells(orientation)
        let centreRow = Double(oldCells.map(\.row).reduce(0, +)) / Double(oldCells.count)
        let centreCol = Double(oldCells.map(\.col).reduce(0, +)) / Double(oldCells.count)
        let shapeRow = Double(newShape.map(\.row).reduce(0, +)) / Double(newShape.count)
        let shapeCol = Double(newShape.map(\.col).reduce(0, +)) / Double(newShape.count)
        let origin = Cell(row: Int((centreRow - shapeRow).rounded()), col: Int((centreCol - shapeCol).rounded()))
        let nudges = [(0, 0), (0, -1), (0, 1), (-1, 0), (1, 0), (-1, -1), (-1, 1), (1, -1), (1, 1)]
        for (dr, dc) in nudges {
            let candidate = Placement(piece: piece, orientation: orientation, origin: Cell(row: origin.row + dr, col: origin.col + dc))
            if canPlace(candidate) {
                placements[piece] = candidate
                trayOrientations[piece] = orientation
                piecesChanged()
                return true
            }
        }
        return false
    }

    private func piecesChanged() {
        hint = nil
        message = nil
        if placements.count == PieceKind.allCases.count {
            finish()
        } else {
            refreshDeadEnd()
        }
    }

    private func refreshDeadEnd() {
        guard coachEnabled, isInteractive, !placements.isEmpty else {
            isDeadEnd = false
            return
        }
        assisted = true
        isDeadEnd = !Solver.solve(occupied: occupied(), pieces: remaining).isSolvable
    }

    private func finish() {
        guard let startDate, let rated else { return }
        let seconds = Date.now.timeIntervalSince(startDate)
        finishSeconds = seconds
        phase = .solved
        selected = nil
        isDeadEnd = false
        lastSolveWasBest = stats.record(SolveRecord(
            puzzleNumber: rated.puzzle.number,
            seconds: seconds,
            date: .now,
            assisted: assisted,
            solutionCount: rated.solutionCount
        ))
    }

    // MARK: Help

    /// The order hints suggest pieces in: the fussiest first.
    static let hintOrder: [PieceKind] = [.square, .tee, .zig, .ell, .bar4, .corner, .bar3, .domino, .dot]

    /// Outlines where one more piece can go, keeping everything already on
    /// the board. If the board can't be finished, says so instead.
    func showHint() {
        guard isInteractive else { return }
        assisted = true
        let result = Solver.solve(occupied: occupied(), pieces: remaining)
        guard let solution = result.first else {
            hint = nil
            message = "No solution from here. Take a piece or two back off."
            isDeadEnd = true
            return
        }
        let byPiece = Dictionary(uniqueKeysWithValues: solution.map { ($0.piece, $0) })
        hint = Self.hintOrder.lazy.compactMap { byPiece[$0] }.first
        if let hint {
            message = "Try the \(hint.piece.name.lowercased()) here."
            trayOrientations[hint.piece] = hint.orientation
            selected = hint.piece
        }
    }

    /// Fills the board with a solution: one that keeps the pieces already
    /// placed when there is one.
    func revealSolution() {
        guard isInteractive, let rated else { return }
        let fromHere = Solver.solve(occupied: occupied(), pieces: remaining).first.map { found in
            Array(placements.values) + found
        }
        let solution = fromHere ?? rated.solution
        placements = Dictionary(uniqueKeysWithValues: solution.map { ($0.piece, $0) })
        assisted = true
        hint = nil
        message = nil
        isDeadEnd = false
        selected = nil
        finishSeconds = startDate.map { Date.now.timeIntervalSince($0) }
        phase = .revealed
    }
}
