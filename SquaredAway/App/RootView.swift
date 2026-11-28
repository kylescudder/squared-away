import SwiftUI

struct RootView: View {
    let stats: StatsStore
    let practice: PracticeModel

    var body: some View {
        TabView {
            Tab("Practice", systemImage: "square.grid.3x3.fill") {
                PracticeView(model: practice)
            }
            Tab("Table", systemImage: "dice") {
                TableView()
            }
            Tab("Stats", systemImage: "chart.line.uptrend.xyaxis") {
                StatsView(stats: stats)
            }
            Tab("Coach", systemImage: "graduationcap") {
                CoachView()
            }
        }
    }
}
