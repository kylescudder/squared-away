import Foundation

/// The board is 6×6. Rows are lettered A–F from the top and columns are
/// numbered 1–6 from the left, so "A1" is the top-left square.
enum Board {
    static let size = 6
    static let cellCount = size * size
    /// One bit per square, bit `row * 6 + col`.
    static let fullMask: UInt64 = (1 << UInt64(cellCount)) - 1
}

struct Cell: Hashable, Codable, Sendable {
    let row: Int
    let col: Int

    init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }

    /// Parses a coordinate such as "C4".
    init?(label: String) {
        let chars = Array(label.uppercased())
        guard chars.count == 2,
              let letter = chars[0].asciiValue,
              let digit = chars[1].wholeNumberValue else { return nil }
        let row = Int(letter) - 65
        let col = digit - 1
        guard (0..<Board.size).contains(row), (0..<Board.size).contains(col) else { return nil }
        self.init(row: row, col: col)
    }

    init(index: Int) {
        self.init(row: index / Board.size, col: index % Board.size)
    }

    var index: Int { row * Board.size + col }
    var bit: UInt64 { 1 << UInt64(index) }
    var isOnBoard: Bool { (0..<Board.size).contains(row) && (0..<Board.size).contains(col) }

    var rowLabel: String { String(UnicodeScalar(UInt8(65 + row))) }
    var label: String { "\(rowLabel)\(col + 1)" }

    /// Checkerboard colour: A1 is light.
    var isDark: Bool { (row + col) % 2 == 1 }

    func offset(by other: Cell) -> Cell {
        Cell(row: row + other.row, col: col + other.col)
    }
}

extension UInt64 {
    /// The cells whose bits are set.
    var cells: [Cell] {
        (0..<Board.cellCount).filter { self & (1 << UInt64($0)) != 0 }.map(Cell.init(index:))
    }
}
