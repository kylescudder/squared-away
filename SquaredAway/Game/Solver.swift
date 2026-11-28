import Foundation

/// Exact-cover search over 36-bit boards.
///
/// Every legal placement of every piece is precomputed and filed under the
/// lowest square it covers. The search always fills the lowest empty square
/// next, so it only tries placements filed under that square.
enum Solver {
    struct Result: Sendable {
        /// Solutions found, capped at the limit passed in.
        var count: Int
        /// The first solution found, one placement per remaining piece.
        var first: [Placement]?

        var isSolvable: Bool { count > 0 }
    }

    private struct Entry: Sendable {
        let mask: UInt64
        let placement: Placement
    }

    /// `table[piece][square]` lists the placements whose lowest square is `square`.
    private static let table: [[[Entry]]] = {
        PieceKind.allCases.map { piece in
            var bySquare = [[Entry]](repeating: [], count: Board.cellCount)
            for orientation in piece.distinctOrientations {
                for row in 0..<Board.size {
                    for col in 0..<Board.size {
                        let placement = Placement(piece: piece, orientation: orientation, origin: Cell(row: row, col: col))
                        guard placement.isOnBoard else { continue }
                        let mask = placement.mask
                        bySquare[mask.trailingZeroBitCount].append(Entry(mask: mask, placement: placement))
                    }
                }
            }
            return bySquare
        }
    }()

    /// Finds ways to finish the board.
    /// - Parameters:
    ///   - occupied: squares already covered by blockers or placed pieces.
    ///   - pieces: the pieces still to place. Their sizes must add up to the
    ///     number of empty squares, otherwise there is no solution.
    ///   - limit: stop counting after this many solutions.
    static func solve(occupied: UInt64, pieces: [PieceKind], limit: Int = 1) -> Result {
        let empty = (~occupied & Board.fullMask).nonzeroBitCount
        guard pieces.reduce(0, { $0 + $1.cellCount }) == empty else {
            return Result(count: 0, first: nil)
        }
        var search = Search(limit: limit, pieces: pieces)
        search.run(occupied: occupied, remaining: (1 << pieces.count) - 1)
        return Result(count: search.count, first: search.first)
    }

    static func solve(_ puzzle: Puzzle, limit: Int = 1) -> Result {
        solve(occupied: puzzle.blockerMask, pieces: PieceKind.allCases, limit: limit)
    }

    private struct Search {
        let limit: Int
        let pieces: [PieceKind]
        var count = 0
        var first: [Placement]?
        var stack: [Placement] = []

        init(limit: Int, pieces: [PieceKind]) {
            self.limit = limit
            self.pieces = pieces
            stack.reserveCapacity(pieces.count)
        }

        mutating func run(occupied: UInt64, remaining: Int) {
            if remaining == 0 {
                count += 1
                if first == nil { first = stack }
                return
            }
            let square = (~occupied & Board.fullMask).trailingZeroBitCount
            var bits = remaining
            while bits != 0 {
                let slot = bits.trailingZeroBitCount
                bits &= bits - 1
                for entry in Solver.table[pieces[slot].rawValue][square] where entry.mask & occupied == 0 {
                    stack.append(entry.placement)
                    run(occupied: occupied | entry.mask, remaining: remaining & ~(1 << slot))
                    stack.removeLast()
                    if count >= limit { return }
                }
            }
        }
    }
}
