import SwiftUI

struct PracticeView: View {
    @Bindable var model: PracticeModel
    @AppStorage(Settings.dealFilter) private var filter: DealFilter = .any
    @AppStorage(Settings.coach) private var coach = false
    @AppStorage(Settings.checkerboard) private var checkerboard = false
    @AppStorage(Settings.autoFlip) private var autoFlip = true

    @State private var drag: DragState?
    @State private var gridFrame: CGRect = .zero
    @State private var showingNumberEntry = false
    @State private var numberText = ""
    @State private var bumpTrigger = 0

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let layout = Layout(size: geo.size)
                VStack(spacing: Layout.spacing) {
                    header
                        .frame(height: Layout.headerHeight)
                    DiceRowView(puzzle: model.puzzle, rolling: model.phase == .rolling, size: layout.dieSize)
                        .frame(height: Layout.diceHeight)
                    board(layout.boardMetrics)
                    statusLine
                        .frame(height: Layout.statusHeight)
                    if model.phase == .solved || model.phase == .revealed {
                        ResultCard(model: model, onNext: deal)
                            .frame(width: layout.contentWidth, height: Layout.controlsHeight + layout.trayHeight + Layout.spacing)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        controls
                            .frame(width: layout.contentWidth, height: Layout.controlsHeight)
                        TrayView(model: model, width: layout.contentWidth, drag: $drag, onDrop: drop)
                            .frame(height: layout.trayHeight)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 4)
                .coordinateSpace(name: PlaySpace.name)
                .overlay(alignment: .topLeading) { draggedPiece(layout.boardMetrics) }
            }
            .background(Theme.Colors.background)
            .navigationTitle("Practice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .alert("Play a puzzle number", isPresented: $showingNumberEntry) {
                TextField("1–\(Dice.puzzleCount.formatted())", text: $numberText)
                    .keyboardType(.numberPad)
                Button("Play") {
                    if let number = Int(numberText) {
                        Task { await model.load(number: number) }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Every roll has a number, so you and a rival can race on the same one.")
            }
        }
        .task {
            model.coachEnabled = coach
            model.autoFlipEnabled = autoFlip
            if model.phase == .idle { await model.deal(filter) }
        }
        .onChange(of: coach) { _, enabled in model.coachEnabled = enabled }
        .onChange(of: autoFlip) { _, enabled in model.autoFlipEnabled = enabled }
        .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: model.placements.count)
        .sensoryFeedback(.success, trigger: model.phase) { _, phase in phase == .solved }
        .sensoryFeedback(.error, trigger: bumpTrigger)
        .animation(.snappy(duration: 0.25), value: model.phase)
    }

    private func deal() {
        Task { await model.deal(filter) }
    }

    // MARK: Pieces

    private func board(_ metrics: GridMetrics) -> some View {
        BoardView(
            metrics: metrics,
            blockers: model.phase == .rolling ? [] : (model.puzzle?.blockers ?? []),
            checkerboard: checkerboard,
            preview: drag.flatMap { target(for: $0, metrics: metrics) }.map { spot in
                model.landing(for: spot).map { ($0, true) } ?? (spot, false)
            },
            hint: model.hint,
            onGridFrame: { gridFrame = $0 }
        ) {
            ForEach(Array(model.placements.values), id: \.piece) { placement in
                placedPiece(placement, metrics: metrics)
            }
        }
        .animation(.spring(duration: 0.35, bounce: 0.35), value: model.puzzle)
        .animation(.easeInOut(duration: 0.2), value: model.hint)
    }

    private func placedPiece(_ placement: Placement, metrics: GridMetrics) -> some View {
        let cells = placement.piece.cells(placement.orientation)
        return PieceView(
            piece: placement.piece,
            orientation: placement.orientation,
            metrics: metrics,
            highlighted: model.selected == placement.piece && model.isInteractive
        )
        .opacity(drag?.piece == placement.piece ? 0 : 1)
        .modifier(PieceDragModifier(
            piece: placement.piece,
            orientation: placement.orientation,
            source: .board,
            pieceSize: metrics.size(of: cells),
            hitShape: AnyShape(PieceShape(cells: cells, metrics: metrics)),
            enabled: model.isInteractive,
            drag: $drag,
            onTap: {
                withAnimation(.snappy(duration: 0.2)) {
                    if !model.tapOnBoard(placement.piece) { bumpTrigger += 1 }
                }
            },
            onEnd: drop
        ))
        .padding(.leading, metrics.point(placement.origin).x)
        .padding(.top, metrics.point(placement.origin).y)
    }

    @ViewBuilder
    private func draggedPiece(_ metrics: GridMetrics) -> some View {
        if let drag {
            let size = metrics.size(of: drag.piece.cells(drag.orientation))
            let origin = drag.origin(size: size)
            PieceView(piece: drag.piece, orientation: drag.orientation, metrics: metrics, lifted: true)
                .offset(x: origin.x, y: origin.y)
                .allowsHitTesting(false)
        }
    }

    /// Where a dragged piece would land: the nearest squares under it, or nil
    /// if it is off the board.
    private func target(for drag: DragState, metrics: GridMetrics) -> Placement? {
        let size = metrics.size(of: drag.piece.cells(drag.orientation))
        let origin = drag.origin(size: size)
        let centre = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        guard gridFrame.insetBy(dx: -metrics.pitch * 0.4, dy: -metrics.pitch * 0.4).contains(centre) else { return nil }
        let col = Int(((origin.x - gridFrame.minX) / metrics.pitch).rounded())
        let row = Int(((origin.y - gridFrame.minY) / metrics.pitch).rounded())
        return Placement(piece: drag.piece, orientation: drag.orientation, origin: Cell(row: row, col: col))
    }

    private func drop(_ drag: DragState) {
        let metrics = GridMetrics.board(width: gridFrame.width)
        let spot = target(for: drag, metrics: metrics)
        withAnimation(.snappy(duration: 0.18)) {
            if let spot, let landing = model.landing(for: spot), model.place(landing) { return }
            if spot == nil, drag.source == .board {
                model.returnToTray(drag.piece)
            } else if spot != nil {
                bumpTrigger += 1
            }
        }
    }

    // MARK: Chrome

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                if let rated = model.rated {
                    Text("Puzzle #\(rated.puzzle.number.formatted())")
                        .font(.subheadline.weight(.semibold))
                    DifficultyLabel(difficulty: rated.difficulty, solutions: rated.solutionCount)
                } else {
                    Text("Rolling…")
                        .font(.subheadline.weight(.semibold))
                    Text(" ").captionSecondary()
                }
            }
            Spacer()
            TimelineView(.periodic(from: .now, by: 0.1)) { context in
                Text(TimeFormat.clock(model.elapsed(at: context.date)))
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(model.phase == .solved ? Theme.Colors.valid : Theme.Colors.textPrimary)
                    .contentTransition(.numericText())
            }
            .accessibilityLabel("Time")
        }
        .padding(.horizontal)
    }

    private var statusLine: some View {
        ZStack {
            Color.clear
            if let message = model.message {
                Label(message, systemImage: model.isDeadEnd ? "exclamationmark.triangle.fill" : "lightbulb.fill")
                    .foregroundStyle(model.isDeadEnd ? Theme.Colors.invalid : Theme.Colors.textSecondary)
            } else if model.isDeadEnd {
                Label("Dead end: this layout can't be finished.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.Colors.invalid)
            } else if checkerboard, let puzzle = model.puzzle, model.isInteractive {
                Text(ColourCount.summary(puzzle.colourImbalance))
                    .foregroundStyle(Theme.Colors.textSecondary)
            } else if model.isInteractive, model.placements.isEmpty {
                Text("Tap a piece to turn it. Drag it onto the board.")
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
        }
        .font(.footnote.weight(.medium))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal)
    }

    private var controls: some View {
        HStack(spacing: 0) {
            ControlButton(title: "Turn", systemImage: "rotate.right", disabled: model.selected == nil || !model.isInteractive) {
                if let piece = model.selected {
                    withAnimation(.snappy(duration: 0.2)) { if !model.rotate(piece) { bumpTrigger += 1 } }
                }
            }
            ControlButton(title: "Flip", systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right", disabled: model.selected == nil || !model.isInteractive) {
                if let piece = model.selected {
                    withAnimation(.snappy(duration: 0.2)) { if !model.mirror(piece) { bumpTrigger += 1 } }
                }
            }
            ControlButton(title: "Undo", systemImage: "arrow.uturn.backward", disabled: !model.canUndo) {
                withAnimation(.snappy(duration: 0.2)) { model.undo() }
            }
            ControlButton(title: "Reset", systemImage: "arrow.counterclockwise", disabled: !model.canReset) {
                withAnimation(.snappy(duration: 0.25)) { model.reset() }
            }
            ControlButton(title: "Hint", systemImage: "lightbulb", disabled: !model.isInteractive) {
                model.showHint()
            }
            ControlButton(title: "Solve", systemImage: "eye", disabled: !model.isInteractive) {
                withAnimation(.snappy(duration: 0.3)) { model.revealSolution() }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Menu {
                Picker("Deal", selection: $filter) {
                    ForEach(DealFilter.allCases) { Text($0.name).tag($0) }
                }
                Divider()
                Button("Play a puzzle number…", systemImage: "number") {
                    numberText = ""
                    showingNumberEntry = true
                }
            } label: {
                Label(filter.name, systemImage: "slider.horizontal.3")
                    .labelStyle(.titleAndIcon)
                    .font(.subheadline.weight(.medium))
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("New roll", systemImage: "dice", action: deal)
                .disabled(model.phase == .rolling)
        }
    }

    // MARK: Layout

    private struct Layout {
        static let spacing: CGFloat = 10
        static let headerHeight: CGFloat = 44
        static let diceHeight: CGFloat = 40
        static let statusHeight: CGFloat = 18
        static let controlsHeight: CGFloat = 48

        let contentWidth: CGFloat
        let boardMetrics: GridMetrics
        let trayHeight: CGFloat
        let dieSize: CGFloat

        init(size: CGSize) {
            let width = min(size.width - 32, 520)
            contentWidth = width
            let slot = TrayView.slotSize(width: width)
            trayHeight = slot * 2 + TrayView.spacing
            let fixed = Self.headerHeight + Self.diceHeight + Self.statusHeight + Self.controlsHeight + trayHeight + Self.spacing * 5 + 4
            // Around the grid the board adds the row-label gutter and padding
            // across, and the column labels and padding down.
            let widthChrome = BoardView<EmptyView>.labelGutter + 10
            let heightChrome: CGFloat = 36
            let side = max(180, min(width - widthChrome, size.height - fixed - heightChrome))
            boardMetrics = GridMetrics.board(width: side)
            dieSize = min(40, (width - 6 * 8) / 7)
        }
    }
}

private struct ControlButton: View {
    let title: String
    let systemImage: String
    let disabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .medium))
                    .frame(height: 22)
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(disabled ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
        .disabled(disabled)
    }
}

struct DifficultyLabel: View {
    let difficulty: Difficulty
    let solutions: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: difficulty.symbol)
            Text("\(difficulty.name) · \(solutions.formatted()) solutions")
        }
        .captionSecondary()
    }
}

extension Difficulty {
    /// Shape, not colour, carries the level.
    var symbol: String {
        switch self {
        case .easy: "circle"
        case .medium: "circle.lefthalf.filled"
        case .hard: "circle.fill"
        case .brutal: "flame.fill"
        }
    }
}

enum ColourCount {
    static func summary(_ imbalance: Int) -> String {
        switch imbalance {
        case 0: "Light and dark empty squares are level."
        case let n where n > 0: "\(n) more light than dark: odd pieces lean light."
        default: "\(-imbalance) more dark than light: odd pieces lean dark."
        }
    }
}

private struct ResultCard: View {
    let model: PracticeModel
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            if model.phase == .solved {
                Text(model.lastSolveWasBest ? "New personal best!" : "Solved")
                    .font(.title3.weight(.bold))
                Text(TimeFormat.short(model.finishSeconds ?? 0))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                if model.assisted {
                    Text("Help was used, so this one doesn't count towards records.")
                        .footnoteSecondary()
                        .multilineTextAlignment(.center)
                } else if let best = model.stats.best {
                    Text("Best \(TimeFormat.short(best.seconds))" + (model.stats.recentAverage(5).map { " · last 5 avg \(TimeFormat.short($0))" } ?? ""))
                        .footnoteSecondary()
                }
            } else {
                Text("One way to solve it")
                    .font(.title3.weight(.bold))
                if let rated = model.rated {
                    Text("There are \(rated.solutionCount.formatted()) in all. Revealed rolls don't count towards records.")
                        .footnoteSecondary()
                        .multilineTextAlignment(.center)
                }
            }
            Spacer(minLength: 0)
            Button(action: onNext) {
                Label("Next roll", systemImage: "dice")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: Theme.Radius.md))
        }
        .padding(Theme.Spacing.lg)
        .background(Theme.Colors.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
    }
}
