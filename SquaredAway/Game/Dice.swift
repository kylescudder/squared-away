import Foundation

/// One of the seven blocker dice.
///
/// `physicalFaces` are the six faces as printed, including repeats, and are
/// what a roll picks from so the odds match a real throw. `faces` are the
/// distinct coordinates, used to number puzzles.
struct Die: Sendable {
    let physicalFaces: [Cell]
    let faces: [Cell]

    init(_ printed: String) {
        let cells = printed.split(separator: " ").compactMap { Cell(label: String($0)) }
        physicalFaces = cells
        var seen = Set<Cell>()
        faces = cells.filter { seen.insert($0).inserted }
    }
}

enum Dice {
    /// The seven dice, face by face. Between them they cover all 36 squares
    /// exactly once, so a roll always gives seven different blockers.
    static let all: [Die] = [
        Die("A1 C1 D1 D2 E2 F3"),
        Die("A2 B2 C2 A3 B1 B3"),
        Die("C3 D3 E3 B4 C4 D4"),
        Die("E1 F2 F2 B6 A5 A5"),
        Die("A4 B5 C6 C5 D6 F6"),
        Die("E4 F4 E5 F5 D5 E6"),
        Die("F1 F1 F1 A6 A6 A6"),
    ]

    /// 6 · 6 · 6 · 4 · 6 · 6 · 2 distinct rolls.
    static let puzzleCount = all.reduce(1) { $0 * $1.faces.count }
}
