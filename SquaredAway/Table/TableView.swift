import SwiftUI

/// For a game on the real board: rolls the dice, keeps the clock and the
/// score, and can show a solution afterwards.
struct TableView: View {
    @AppStorage(Settings.playerOneName) private var playerOne = "Me"
    @AppStorage(Settings.playerTwoName) private var playerTwo = "Rival"
    @AppStorage(Settings.playerOneWins) private var oneWins = 0
    @AppStorage(Settings.playerTwoWins) private var twoWins = 0

    @State private var rated: RatedPuzzle?
    @State private var rolling = false
    @State private var clockStart: Date?
    @State private var clockStopped: Double?
    @State private var showingSolution = false
    @State private var editingNames = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    DiceRowView(puzzle: rated?.puzzle, rolling: rolling, size: 42)
                        .padding(.top, Theme.Spacing.sm)
                    if let rated, !rolling {
                        VStack(spacing: 4) {
                            DifficultyLabel(difficulty: rated.difficulty, solutions: rated.solutionCount)
                            Text("Puzzle #\(rated.puzzle.number.formatted())").captionSecondary()
                        }
                    }
                    GeometryReader { geo in
                        let metrics = GridMetrics.board(width: geo.size.width - BoardView<EmptyView>.labelGutter - 10)
                        BoardView(
                            metrics: metrics,
                            blockers: rolling ? [] : (rated?.puzzle.blockers ?? []),
                            pieces: {
                                if showingSolution, let rated {
                                    StaticPiecesLayer(placements: rated.solution, metrics: metrics)
                                        .transition(.opacity)
                                }
                            }
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .aspectRatio(0.97, contentMode: .fit)
                    .frame(maxWidth: 330)
                    .coordinateSpace(name: PlaySpace.name)
                    .animation(.spring(duration: 0.35, bounce: 0.35), value: rolling)

                    clock
                    actions
                    scoreboard
                }
                .padding(.horizontal)
                .padding(.bottom, Theme.Spacing.xl)
            }
            .background(Theme.Colors.background)
            .navigationTitle("Table")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Roll", systemImage: "dice") { Task { await roll() } }
                        .disabled(rolling)
                }
            }
            .sheet(isPresented: $editingNames) { namesSheet }
        }
        .task { if rated == nil { await roll() } }
    }

    private func roll() async {
        showingSolution = false
        clockStart = nil
        clockStopped = nil
        rolling = true
        async let minimum: Void? = try? Task.sleep(for: PracticeModel.rollDuration)
        let next = await Task.detached(priority: .userInitiated) { RatedPuzzle.deal(.any) }.value
        _ = await minimum
        rated = next
        withAnimation { rolling = false }
    }

    private var clock: some View {
        Button {
            if let start = clockStart, clockStopped == nil {
                clockStopped = Date.now.timeIntervalSince(start)
            } else {
                clockStopped = nil
                clockStart = .now
            }
        } label: {
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                let seconds = clockStopped ?? clockStart.map { context.date.timeIntervalSince($0) } ?? 0
                VStack(spacing: 2) {
                    Text(TimeFormat.clock(seconds))
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(clockStart == nil ? "Tap to start the clock" : (clockStopped == nil ? "Tap to stop" : "Tap to restart"))
                        .captionSecondary()
                }
                .frame(maxWidth: .infinity, minHeight: 96)
                .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .medium), trigger: clockStopped)
    }

    private var actions: some View {
        HStack(spacing: Theme.Spacing.md) {
            Button {
                Task { await roll() }
            } label: {
                Label("Roll again", systemImage: "dice")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            Button {
                withAnimation { showingSolution.toggle() }
            } label: {
                Label(showingSolution ? "Hide solution" : "Show a solution", systemImage: showingSolution ? "eye.slash" : "eye")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .disabled(rated == nil || rolling)
        }
        .buttonBorderShape(.roundedRectangle(radius: Theme.Radius.md))
    }

    private var scoreboard: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack {
                Text("Score").font(.headline)
                Spacer()
                Button("Names") { editingNames = true }
                Button("Reset", role: .destructive) {
                    oneWins = 0
                    twoWins = 0
                }
                .disabled(oneWins == 0 && twoWins == 0)
            }
            .font(.subheadline)
            HStack(spacing: Theme.Spacing.md) {
                ScoreButton(name: playerOne, wins: oneWins, leading: oneWins > twoWins) { oneWins += 1 }
                ScoreButton(name: playerTwo, wins: twoWins, leading: twoWins > oneWins) { twoWins += 1 }
            }
            Text("Tap a name when they win a round.").captionSecondary()
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
    }

    private var namesSheet: some View {
        NavigationStack {
            Form {
                TextField("Player one", text: $playerOne)
                TextField("Player two", text: $playerTwo)
            }
            .navigationTitle("Players")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { editingNames = false }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

private struct ScoreButton: View {
    let name: String
    let wins: Int
    let leading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text("\(wins)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                HStack(spacing: 4) {
                    if leading { Image(systemName: "crown.fill").font(.caption) }
                    Text(name.isEmpty ? "Player" : name).lineLimit(1)
                }
                .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 88)
            .background(Theme.Colors.surfaceElevated, in: RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: wins)
        .sensoryFeedback(.increase, trigger: wins)
        .accessibilityLabel("\(name), \(wins) wins")
        .accessibilityHint("Adds a win")
    }
}
