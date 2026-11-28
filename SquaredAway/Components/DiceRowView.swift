import SwiftUI

/// The seven dice: tumbling while `rolling`, otherwise showing the roll.
struct DiceRowView: View {
    let puzzle: Puzzle?
    let rolling: Bool
    var size: CGFloat = 38

    var body: some View {
        HStack(spacing: size * 0.22) {
            ForEach(Dice.all.indices, id: \.self) { index in
                DieView(
                    die: Dice.all[index],
                    face: puzzle.map { Dice.all[index].faces[$0.faceIndices[index]] },
                    rolling: rolling,
                    size: size,
                    seed: index
                )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rolling ? "Rolling" : "Blockers: \(puzzle?.blockers.map(\.label).joined(separator: ", ") ?? "none")")
    }
}

private struct DieView: View {
    let die: Die
    let face: Cell?
    let rolling: Bool
    let size: CGFloat
    let seed: Int

    var body: some View {
        Group {
            if rolling {
                TimelineView(.animation(minimumInterval: 0.07)) { context in
                    let tick = Int(context.date.timeIntervalSinceReferenceDate * 14) + seed * 3
                    let shown = die.physicalFaces[(tick * 7 + seed) % die.physicalFaces.count]
                    face(shown.label)
                        .rotationEffect(.degrees(Double((tick * 37 + seed * 53) % 50) - 25))
                        .offset(y: CGFloat((tick + seed) % 3) * -2)
                }
            } else {
                face(self.face?.label ?? "–")
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
    }

    private func face(_ label: String) -> some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(Theme.Colors.dieFace)
            .shadow(color: .black.opacity(0.18), radius: 2, y: 1.5)
            .overlay {
                Text(label)
                    .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.dieText)
            }
            .frame(width: size, height: size)
    }
}
