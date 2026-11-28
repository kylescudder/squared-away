import Foundation

/// How hard a roll is, judged by how many ways it can be solved.
///
/// Thresholds come from solving all 62,208 rolls: counts run from 11 to
/// 22,317 with a median of 1,340. Easy is the top third, Brutal the
/// hardest 5%.
enum Difficulty: String, CaseIterable, Codable, Sendable, Identifiable {
    case easy
    case medium
    case hard
    case brutal

    var id: String { rawValue }

    var name: String {
        switch self {
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        case .brutal: "Brutal"
        }
    }

    init(solutionCount: Int) {
        switch solutionCount {
        case 1928...: self = .easy
        case 894..<1928: self = .medium
        case 266..<894: self = .hard
        default: self = .brutal
        }
    }

    /// Counting every solution of the easiest roll is still only a few
    /// milliseconds, so the count is never capped below the real total.
    static let countLimit = 50_000
}

/// What the Practice screen deals: any roll, or only rolls of one difficulty.
enum DealFilter: String, CaseIterable, Codable, Sendable, Identifiable {
    case any
    case easy
    case medium
    case hard
    case brutal

    var id: String { rawValue }

    var name: String {
        difficulty?.name ?? "Any roll"
    }

    var difficulty: Difficulty? {
        Difficulty(rawValue: rawValue)
    }
}

struct RatedPuzzle: Sendable {
    let puzzle: Puzzle
    let solutionCount: Int
    let solution: [Placement]

    var difficulty: Difficulty { Difficulty(solutionCount: solutionCount) }

    init(_ puzzle: Puzzle) {
        let result = Solver.solve(puzzle, limit: Difficulty.countLimit)
        self.puzzle = puzzle
        solutionCount = result.count
        solution = result.first ?? []
    }

    /// Rolls until the roll matches the filter.
    static func deal(_ filter: DealFilter) -> RatedPuzzle {
        while true {
            let rated = RatedPuzzle(Puzzle.roll())
            if filter.difficulty == nil || rated.difficulty == filter.difficulty {
                return rated
            }
        }
    }
}
