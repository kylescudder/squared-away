import Foundation
import Observation

struct SolveRecord: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    let puzzleNumber: Int
    let seconds: Double
    let date: Date
    /// Hints, a revealed solution or coach warnings were used.
    let assisted: Bool
    let solutionCount: Int

    var difficulty: Difficulty { Difficulty(solutionCount: solutionCount) }
}

/// Solve history, kept in `UserDefaults` on this device.
@MainActor
@Observable
final class StatsStore {
    static let maxRecords = 1_000

    private(set) var records: [SolveRecord]
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "solveRecords.v1") {
        self.defaults = defaults
        self.key = key
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode([SolveRecord].self, from: data) {
            records = decoded
        } else {
            records = []
        }
    }

    /// Newest first.
    var history: [SolveRecord] { records.reversed() }

    /// Solves that count towards records: no help used.
    var clean: [SolveRecord] { records.filter { !$0.assisted } }

    var best: SolveRecord? { clean.min { $0.seconds < $1.seconds } }

    /// Mean of the last `count` clean solves, once there are that many.
    func recentAverage(_ count: Int) -> Double? {
        let recent = clean.suffix(count)
        guard recent.count == count else { return nil }
        return recent.map(\.seconds).reduce(0, +) / Double(count)
    }

    var overallAverage: Double? {
        let clean = clean
        guard !clean.isEmpty else { return nil }
        return clean.map(\.seconds).reduce(0, +) / Double(clean.count)
    }

    /// Records a solve and says whether it is a new personal best.
    @discardableResult
    func record(_ record: SolveRecord) -> Bool {
        let previousBest = best?.seconds
        records.append(record)
        if records.count > Self.maxRecords {
            records.removeFirst(records.count - Self.maxRecords)
        }
        save()
        guard !record.assisted else { return false }
        return previousBest.map { record.seconds < $0 } ?? true
    }

    func removeAll() {
        records = []
        save()
    }

    #if DEBUG
    /// Replaces the history with 24 made-up solves that get steadily faster.
    func loadSampleData() {
        var generator = SystemRandomNumberGenerator()
        records = (0..<24).map { index in
            let puzzle = Puzzle.roll(using: &generator)
            let seconds = max(18, 95 - Double(index) * 2.6 + Double.random(in: -12...12, using: &generator))
            return SolveRecord(
                puzzleNumber: puzzle.number,
                seconds: seconds,
                date: Date.now.addingTimeInterval(Double(index - 24) * 3_600 * 5),
                assisted: index % 7 == 3,
                solutionCount: Int.random(in: 100...5_000, using: &generator)
            )
        }
        save()
    }
    #endif

    private func save() {
        if let data = try? JSONEncoder().encode(records) {
            defaults.set(data, forKey: key)
        }
    }
}

enum TimeFormat {
    /// "42.3s" under a minute, "1:05.2" over.
    static func short(_ seconds: Double) -> String {
        let tenths = Int((seconds * 10).rounded(.down))
        let minutes = tenths / 600
        let rest = Double(tenths % 600) / 10
        if minutes == 0 { return String(format: "%.1fs", rest) }
        return String(format: "%d:%04.1f", minutes, rest)
    }

    /// Whole seconds for chart axes: "25s", "1:40".
    static func axis(_ seconds: Double) -> String {
        let whole = Int(seconds.rounded())
        return whole < 60 ? "\(whole)s" : String(format: "%d:%02d", whole / 60, whole % 60)
    }

    /// Clock style for a running timer: "0:42.3".
    static func clock(_ seconds: Double) -> String {
        let tenths = Int((max(0, seconds) * 10).rounded(.down))
        return String(format: "%d:%02d.%d", tenths / 600, (tenths / 10) % 60, tenths % 10)
    }
}
