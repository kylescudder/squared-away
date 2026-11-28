import SwiftUI

/// The coordinate space the Practice screen measures drags and the board in.
enum PlaySpace {
    static let name = "play"
}

/// A piece being dragged, in Practice-screen coordinates.
struct DragState: Equatable {
    enum Source: Equatable {
        case tray
        case board
    }

    let piece: PieceKind
    let orientation: Orientation
    let source: Source
    var finger: CGPoint
    /// Where on the piece it was picked up, as a fraction of its size.
    let grab: CGPoint
    /// How far above the finger the piece floats, so the finger doesn't hide it.
    let lift: CGFloat

    /// Top-left of the dragged piece when drawn at `size`.
    func origin(size: CGSize) -> CGPoint {
        CGPoint(x: finger.x - grab.x * size.width, y: finger.y - grab.y * size.height - lift)
    }
}

/// Makes a piece tappable and draggable.
///
/// The view it is attached to has to stay on screen for the whole drag (hide
/// it with opacity, don't remove it), or SwiftUI cancels the gesture.
struct PieceDragModifier: ViewModifier {
    let piece: PieceKind
    let orientation: Orientation
    let source: DragState.Source
    /// The piece's size inside this view; it is assumed to be centred.
    let pieceSize: CGSize
    let hitShape: AnyShape
    let enabled: Bool
    @Binding var drag: DragState?
    let onTap: () -> Void
    let onEnd: (DragState) -> Void

    func body(content: Content) -> some View {
        content.overlay {
            GeometryReader { geo in
                Color.clear
                    .contentShape(hitShape)
                    .onTapGesture(perform: onTap)
                    .gesture(
                        DragGesture(minimumDistance: 3)
                            .onChanged { value in
                                let frame = geo.frame(in: .named(PlaySpace.name))
                                let finger = CGPoint(x: frame.minX + value.location.x, y: frame.minY + value.location.y)
                                if var current = drag, current.piece == piece {
                                    current.finger = finger
                                    drag = current
                                } else {
                                    let inset = CGPoint(
                                        x: (geo.size.width - pieceSize.width) / 2,
                                        y: (geo.size.height - pieceSize.height) / 2
                                    )
                                    let grab = CGPoint(
                                        x: min(1, max(0, (value.startLocation.x - inset.x) / pieceSize.width)),
                                        y: min(1, max(0, (value.startLocation.y - inset.y) / pieceSize.height))
                                    )
                                    drag = DragState(
                                        piece: piece,
                                        orientation: orientation,
                                        source: source,
                                        finger: finger,
                                        grab: grab,
                                        lift: source == .tray ? 36 : 0
                                    )
                                }
                            }
                            .onEnded { _ in
                                if let current = drag, current.piece == piece {
                                    onEnd(current)
                                }
                                drag = nil
                            }
                    )
            }
        }
        .allowsHitTesting(enabled)
    }
}
