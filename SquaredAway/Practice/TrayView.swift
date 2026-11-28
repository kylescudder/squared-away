import SwiftUI

/// The nine pieces waiting to be placed. Each keeps its slot when it is on
/// the board, shown as a faint outline you can tap to bring it back.
struct TrayView: View {
    let model: PracticeModel
    let width: CGFloat
    @Binding var drag: DragState?
    let onDrop: (DragState) -> Void

    static let rows: [[PieceKind]] = [
        [.bar4, .ell, .tee, .zig, .square],
        [.corner, .bar3, .domino, .dot],
    ]
    nonisolated static let spacing: CGFloat = 8

    nonisolated static func slotSize(width: CGFloat) -> CGFloat {
        (width - spacing * 4) / 5
    }

    var body: some View {
        let slot = Self.slotSize(width: width)
        let metrics = GridMetrics.compact(cell: slot / 4.6)
        VStack(spacing: Self.spacing) {
            ForEach(Self.rows.indices, id: \.self) { row in
                HStack(spacing: Self.spacing) {
                    ForEach(Self.rows[row]) { piece in
                        slotView(piece, slot: slot, metrics: metrics)
                    }
                }
            }
        }
        .frame(width: width)
    }

    private func slotView(_ piece: PieceKind, slot: CGFloat, metrics: GridMetrics) -> some View {
        let orientation = model.trayOrientation(piece)
        let onBoard = model.placements[piece] != nil
        let pieceSize = metrics.size(of: piece.cells(orientation))
        return ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Theme.Colors.surface)
                .strokeBorder(model.selected == piece && !onBoard ? Theme.Colors.accent : .clear, lineWidth: 2)
            if onBoard {
                PieceShape(cells: piece.cells(orientation), metrics: metrics)
                    .fill(piece.color.opacity(0.2))
                    .frame(width: pieceSize.width, height: pieceSize.height)
                    .frame(width: slot, height: slot)
                    .contentShape(Rectangle())
                    .onTapGesture { model.returnToTray(piece) }
                    .accessibilityLabel("\(piece.name), on the board")
                    .accessibilityHint("Takes it back off the board")
            } else {
                PieceView(
                    piece: piece,
                    orientation: orientation,
                    metrics: metrics,
                    highlighted: model.selected == piece
                )
                .frame(width: slot, height: slot)
                .opacity(drag?.piece == piece ? 0 : 1)
                .modifier(PieceDragModifier(
                    piece: piece,
                    orientation: orientation,
                    source: .tray,
                    pieceSize: pieceSize,
                    hitShape: AnyShape(Rectangle()),
                    enabled: model.isInteractive,
                    drag: $drag,
                    onTap: {
                        withAnimation(.snappy(duration: 0.2)) { _ = model.rotate(piece) }
                    },
                    onEnd: onDrop
                ))
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Tap to turn, drag onto the board")
            }
        }
        .frame(width: slot, height: slot)
    }
}
