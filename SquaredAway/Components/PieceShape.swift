import SwiftUI

/// Square size and spacing for drawing a grid of cells.
struct GridMetrics: Equatable {
    var cell: CGFloat
    var gap: CGFloat

    var pitch: CGFloat { cell + gap }

    func length(_ count: Int) -> CGFloat {
        CGFloat(count) * pitch - gap
    }

    func size(of cells: [Cell]) -> CGSize {
        let rows = (cells.map(\.row).max() ?? 0) + 1
        let cols = (cells.map(\.col).max() ?? 0) + 1
        return CGSize(width: length(cols), height: length(rows))
    }

    func point(_ cell: Cell) -> CGPoint {
        CGPoint(x: CGFloat(cell.col) * pitch, y: CGFloat(cell.row) * pitch)
    }

    static func board(width: CGFloat) -> GridMetrics {
        let gap = max(3, (width / 6) * 0.07)
        return GridMetrics(cell: (width - gap * 5) / 6, gap: gap)
    }

    static func compact(cell: CGFloat) -> GridMetrics {
        GridMetrics(cell: cell, gap: max(1.5, cell * 0.1))
    }
}

/// A polyomino drawn as rounded squares joined across the gaps between them.
struct PieceShape: Shape {
    let cells: [Cell]
    let metrics: GridMetrics

    func path(in rect: CGRect) -> Path {
        // Union the parts so strokes trace only the outside edge.
        var outline: CGPath?
        for part in parts() {
            outline = outline.map { $0.union(part) } ?? part
        }
        return outline.map { Path($0) } ?? Path()
    }

    private func parts() -> [CGPath] {
        var parts: [CGPath] = []
        let set = Set(cells)
        let size = metrics.cell
        let radius = size * 0.22
        let half = size / 2
        for cell in cells {
            let origin = metrics.point(cell)
            parts.append(Path(
                roundedRect: CGRect(origin: origin, size: CGSize(width: size, height: size)),
                cornerSize: CGSize(width: radius, height: radius),
                style: .continuous
            ).cgPath)
            let right = set.contains(Cell(row: cell.row, col: cell.col + 1))
            let down = set.contains(Cell(row: cell.row + 1, col: cell.col))
            if right {
                parts.append(CGPath(rect: CGRect(x: origin.x + half, y: origin.y, width: metrics.pitch, height: size), transform: nil))
            }
            if down {
                parts.append(CGPath(rect: CGRect(x: origin.x, y: origin.y + half, width: size, height: metrics.pitch), transform: nil))
            }
            if right, down, set.contains(Cell(row: cell.row + 1, col: cell.col + 1)) {
                parts.append(CGPath(rect: CGRect(x: origin.x + half, y: origin.y + half, width: metrics.pitch, height: metrics.pitch), transform: nil))
            }
        }
        return parts
    }
}

/// A piece as it appears in play, sized to its own bounding box.
struct PieceView: View {
    let piece: PieceKind
    let orientation: Orientation
    let metrics: GridMetrics
    var highlighted = false
    var lifted = false

    var body: some View {
        let cells = piece.cells(orientation)
        let shape = PieceShape(cells: cells, metrics: metrics)
        shape
            .fill(
                LinearGradient(
                    colors: [piece.color.mix(with: .white, by: 0.12), piece.color],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: metrics.size(of: cells).width, height: metrics.size(of: cells).height, alignment: .topLeading)
            .shadow(color: highlighted ? .white.opacity(0.75) : .clear, radius: 5)
            .shadow(color: .black.opacity(lifted ? 0.45 : 0), radius: lifted ? 10 : 0, y: lifted ? 8 : 0)
            .accessibilityElement()
            .accessibilityLabel(piece.name)
    }
}
