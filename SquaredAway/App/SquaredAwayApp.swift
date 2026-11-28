import SwiftUI

@main
struct SquaredAwayApp: App {
    @State private var stats: StatsStore
    @State private var practice: PracticeModel

    init() {
        let stats = StatsStore()
        #if DEBUG
        // `-sample-stats` fills Stats with made-up solves for screenshots.
        if CommandLine.arguments.contains("-sample-stats") {
            stats.loadSampleData()
        }
        #endif
        _stats = State(initialValue: stats)
        _practice = State(initialValue: PracticeModel(stats: stats))
    }

    var body: some Scene {
        WindowGroup {
            RootView(stats: stats, practice: practice)
        }
    }
}
