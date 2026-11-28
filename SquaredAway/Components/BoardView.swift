import SwiftUI

/// The 6×6 board with its row and column labels, blockers and an optional
/// layer of pieces on top.
struct BoardView<Pieces: View>: View {
    let metrics: GridMetrics
    let blockers: [Cell]
    var checkerboard = false
    /// A piece hovering over the board during a drag, and whether it fits.
    var preview: (placement: Placement, fits: Bool)?
    var hint: Placement?
    var onGridFrame: ((CGRect) -> Void)?
    @ViewBuilder var pieces: () -> Pieces

    nonisolated static var labelGutter: CGFloat { 18 }

    var body: some View {
        let side = metrics.length(Board.size)
        VStack(spacing: 4) {
            HStack(spacing: metrics.gap) {
                Color.clear.frame(width: Self.labelGutter - metrics.gap, height: 1)
                ForEach(1...Board.size, id: \.self) { number in
                    Text("\(number)")
                        .frame(width: metrics.cell)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                VStack(spacing: metrics.gap) {
                    ForEach(0..<Board.size, id: \.self) { row in
                        Text(Cell(row: row, col: 0).rowLabel)
                            .frame(width: Self.labelGutter, height: metrics.cell)
                    }
                }
                ZStack(alignment: .topLeading) {
                    cells
                    blockerLayer
                    pieces()
                    if let hint {
                        PieceShape(cells: hint.piece.cells(hint.orientation), metrics: metrics)
                            .stroke(Theme.Colors.hint, style: StrokeStyle(lineWidth: 2.5, dash: [6, 4]))
                            .frame(width: metrics.size(of: hint.piece.cells(hint.orientation)).width,
                                   height: metrics.size(of: hint.piece.cells(hint.orientation)).height,
                                   alignment: .topLeading)
                            .padding(.leading, metrics.point(hint.origin).x)
                            .padding(.top, metrics.point(hint.origin).y)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                    if let preview {
                        previewLayer(preview.placement, fits: preview.fits)
                    }
                }
                .frame(width: side, height: side, alignment: .topLeading)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(PlaySpace.name)) } action: { frame in
                    onGridFrame?(frame)
                }
            }
        }
        .font(.system(size: 11, weight: .semibold, design: .rounded))
        .foregroundStyle(Theme.Colors.boardLabel)
        .padding(.top, 6)
        .padding([.bottom, .trailing], metrics.gap * 2)
        .background(Theme.Colors.board, in: RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
    }

    private var cells: some View {
        ForEach(0..<Board.cellCount, id: \.self) { index in
            let cell = Cell(index: index)
            RoundedRectangle(cornerRadius: metrics.cell * 0.2, style: .continuous)
                .fill(checkerboard && cell.isDark ? Theme.Colors.boardCellDark : Theme.Colors.boardCell)
                .overlay {
                    if checkerboard && cell.isDark {
                        RoundedRectangle(cornerRadius: metrics.cell * 0.2, style: .continuous)
                            .fill(Color.black.opacity(0.25))
                    }
                }
                .frame(width: metrics.cell, height: metrics.cell)
                .padding(.leading, metrics.point(cell).x)
                .padding(.top, metrics.point(cell).y)
        }
    }

    private var blockerLayer: some View {
        ForEach(blockers, id: \.self) { cell in
            Circle()
                .fill(
                    RadialGradient(colors: [Color(hex: 0x3A4157), Theme.Colors.blocker],
                                   center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: metrics.cell * 0.5)
                )
                .overlay(Circle().stroke(Theme.Colors.blockerRing, lineWidth: 1.5))
                .padding(metrics.cell * 0.14)
                .frame(width: metrics.cell, height: metrics.cell)
                .padding(.leading, metrics.point(cell).x)
                .padding(.top, metrics.point(cell).y)
                .transition(.scale(scale: 1.8).combined(with: .opacity))
                .accessibilityLabel("Blocker on \(cell.label)")
        }
    }

    private func previewLayer(_ placement: Placement, fits: Bool) -> some View {
        let shapeCells = placement.piece.cells(placement.orientation)
        let size = metrics.size(of: shapeCells)
        return PieceShape(cells: shapeCells, metrics: metrics)
            .fill((fits ? Theme.Colors.valid : Theme.Colors.invalid).opacity(0.35))
            .overlay(PieceShape(cells: shapeCells, metrics: metrics)
                .stroke(fits ? Theme.Colors.valid : Theme.Colors.invalid, lineWidth: 2))
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .padding(.leading, metrics.point(placement.origin).x)
            .padding(.top, metrics.point(placement.origin).y)
            .allowsHitTesting(false)
    }
}

extension BoardView where Pieces == EmptyView {
    init(metrics: GridMetrics, blockers: [Cell], checkerboard: Bool = false) {
        self.init(metrics: metrics, blockers: blockers, checkerboard: checkerboard, pieces: { EmptyView() })
    }
}

/// Pieces drawn on the board, not interactive.
struct StaticPiecesLayer: View {
    let placements: [Placement]
    let metrics: GridMetrics

    var body: some View {
        ForEach(placements, id: \.piece) { placement in
            PieceView(piece: placement.piece, orientation: placement.orientation, metrics: metrics)
                .padding(.leading, metrics.point(placement.origin).x)
                .padding(.top, metrics.point(placement.origin).y)
        }
    }
}
