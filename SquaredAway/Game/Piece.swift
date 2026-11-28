import Foundation

/// The nine pieces. Together they cover 29 squares, which is the 36-square
/// board minus the seven blockers.
enum PieceKind: Int, CaseIterable, Codable, Sendable, Identifiable {
    case dot
    case domino
    case bar3
    case corner
    case bar4
    case square
    case tee
    case ell
    case zig

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .dot: "Dot"
        case .domino: "Domino"
        case .bar3: "Short bar"
        case .corner: "Corner"
        case .bar4: "Long bar"
        case .square: "Square"
        case .tee: "T"
        case .ell: "L"
        case .zig: "Zig-zag"
        }
    }

    /// Cells of the piece in its starting orientation, as (row, col) offsets.
    var baseCells: [Cell] {
        switch self {
        case .dot: [c(0, 0)]
        case .domino: [c(0, 0), c(0, 1)]
        case .bar3: [c(0, 0), c(0, 1), c(0, 2)]
        case .corner: [c(0, 0), c(1, 0), c(1, 1)]
        case .bar4: [c(0, 0), c(0, 1), c(0, 2), c(0, 3)]
        case .square: [c(0, 0), c(0, 1), c(1, 0), c(1, 1)]
        case .tee: [c(0, 0), c(0, 1), c(0, 2), c(1, 1)]
        case .ell: [c(0, 0), c(1, 0), c(2, 0), c(2, 1)]
        case .zig: [c(0, 1), c(0, 2), c(1, 0), c(1, 1)]
        }
    }

    var cellCount: Int { baseCells.count }

    /// Cells in the given orientation, shifted so the top-left of the
    /// bounding box is (0, 0).
    func cells(_ orientation: Orientation) -> [Cell] {
        normalized(baseCells.map(orientation.apply))
    }

    /// Every distinct orientation (1 for the dot and square, up to 8).
    var distinctOrientations: [Orientation] {
        var seen = Set<[Cell]>()
        return Orientation.all.filter { seen.insert(cells($0)).inserted }
    }
}

private func c(_ row: Int, _ col: Int) -> Cell { Cell(row: row, col: col) }

private func normalized(_ cells: [Cell]) -> [Cell] {
    let minRow = cells.map(\.row).min() ?? 0
    let minCol = cells.map(\.col).min() ?? 0
    return cells
        .map { Cell(row: $0.row - minRow, col: $0.col - minCol) }
        .sorted { ($0.row, $0.col) < ($1.row, $1.col) }
}

/// A quarter-turn count and an optional mirror, applied mirror first.
struct Orientation: Hashable, Codable, Sendable {
    var turns: Int
    var flipped: Bool

    static let identity = Orientation(turns: 0, flipped: false)
    static let all: [Orientation] = [false, true].flatMap { flipped in
        (0..<4).map { Orientation(turns: $0, flipped: flipped) }
    }

    func rotatedClockwise() -> Orientation {
        Orientation(turns: (turns + 1) % 4, flipped: flipped)
    }

    /// Mirrors left-to-right as seen on screen.
    func mirrored() -> Orientation {
        // Mirroring after `turns` clockwise turns equals mirroring first and
        // turning the other way.
        Orientation(turns: (4 - turns) % 4, flipped: !flipped)
    }

    func apply(_ cell: Cell) -> Cell {
        var point = flipped ? Cell(row: cell.row, col: -cell.col) : cell
        for _ in 0..<turns {
            // Clockwise on screen: (row, col) -> (col, -row).
            point = Cell(row: point.col, col: -point.row)
        }
        return point
    }
}

/// A piece sitting on the board.
struct Placement: Hashable, Codable, Sendable {
    let piece: PieceKind
    let orientation: Orientation
    /// Board cell of the top-left corner of the piece's bounding box.
    let origin: Cell

    var cells: [Cell] {
        piece.cells(orientation).map { origin.offset(by: $0) }
    }

    var isOnBoard: Bool { cells.allSatisfy(\.isOnBoard) }

    /// Only meaningful when `isOnBoard`.
    var mask: UInt64 {
        cells.reduce(0) { $0 | $1.bit }
    }
}
