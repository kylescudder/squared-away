import Foundation

/// A roll of the seven dice: which distinct face each die landed on.
///
/// Every roll has a number from 1 to 62,208 (a mixed-radix reading of the
/// face indices), so two people can play exactly the same layout.
struct Puzzle: Hashable, Codable, Sendable {
    let faceIndices: [Int]

    init(faceIndices: [Int]) {
        precondition(faceIndices.count == Dice.all.count)
        for (die, index) in zip(Dice.all, faceIndices) {
            precondition(die.faces.indices.contains(index))
        }
        self.faceIndices = faceIndices
    }

    /// Puzzle number 1...62,208.
    init?(number: Int) {
        guard (1...Dice.puzzleCount).contains(number) else { return nil }
        var rest = number - 1
        var indices = [Int](repeating: 0, count: Dice.all.count)
        for dieIndex in Dice.all.indices.reversed() {
            let radix = Dice.all[dieIndex].faces.count
            indices[dieIndex] = rest % radix
            rest /= radix
        }
        self.init(faceIndices: indices)
    }

    /// Rolls the dice. Each die lands on one of its six printed faces.
    static func roll<G: RandomNumberGenerator>(using generator: inout G) -> Puzzle {
        let indices = Dice.all.map { die -> Int in
            let face = die.physicalFaces.randomElement(using: &generator)!
            return die.faces.firstIndex(of: face)!
        }
        return Puzzle(faceIndices: indices)
    }

    static func roll() -> Puzzle {
        var generator = SystemRandomNumberGenerator()
        return roll(using: &generator)
    }

    var number: Int {
        var value = 0
        for (die, index) in zip(Dice.all, faceIndices) {
            value = value * die.faces.count + index
        }
        return value + 1
    }

    /// Blockers in dice order.
    var blockers: [Cell] {
        zip(Dice.all, faceIndices).map { $0.faces[$1] }
    }

    var blockerMask: UInt64 {
        blockers.reduce(0) { $0 | $1.bit }
    }

    /// Empty light squares minus empty dark squares. The dot, both 3-pieces
    /// and the T are the only pieces that cover an unequal number of each, so
    /// they have to soak up this difference.
    var colourImbalance: Int {
        let lightBlockers = blockers.filter { !$0.isDark }.count
        let darkBlockers = blockers.count - lightBlockers
        return darkBlockers - lightBlockers
    }
}
