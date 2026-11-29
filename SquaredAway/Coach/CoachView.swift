import SwiftUI

/// How to get faster, plus the practice aids.
struct CoachView: View {
    @AppStorage(Settings.coach) private var coach = false
    @AppStorage(Settings.checkerboard) private var checkerboard = false
    @AppStorage(Settings.autoFlip) private var autoFlip = true

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $coach) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Dead-end warnings")
                                Text("Warns the moment the board can't be finished. Solves with this on don't count towards records.")
                                    .captionSecondary()
                            }
                        } icon: {
                            Image(systemName: "exclamationmark.triangle")
                        }
                    }
                    Toggle(isOn: $checkerboard) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Checkerboard shading")
                                Text("Shades the board like a chessboard and counts light against dark. See the colour trick below.")
                                    .captionSecondary()
                            }
                        } icon: {
                            Image(systemName: "checkerboard.rectangle")
                        }
                    }
                    Toggle(isOn: $autoFlip) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Auto-flip")
                                Text("If a piece you're dragging only fits flipped over, the outline shows it flipped and it drops that way.")
                                    .captionSecondary()
                            }
                        } icon: {
                            Image(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                        }
                    }
                } header: {
                    Text("Practice aids")
                }

                Section("The rules") {
                    Tip(symbol: "dice", title: "Roll, then race",
                        body: "Roll the seven dice and put a blocker on each square they show. Then race to fit all nine pieces into the other 29 squares. First to fill the board wins the round.")
                    Tip(symbol: "checkmark.seal", title: "Every roll can be solved",
                        body: "All 62,208 possible rolls have at least one solution. The easiest has over 22,000 and the hardest has 11. The app shows the count, so you can practise the nasty ones.")
                }

                Section("Getting faster") {
                    Tip(symbol: "square.grid.2x2", title: "Awkward pieces first",
                        body: "The square, T, zig-zag and L have the fewest places to go, so place them first. Keep the dot and domino back for last: they're the filler for whatever gaps are left.")
                    Tip(symbol: "rectangle.inset.topleft.filled", title: "Work from the edges in",
                        body: "Corners, walls and the squares around blockers are the most restrictive spots. Fill those and the open middle tends to sort itself out.")
                    Tip(symbol: "circle.dashed", title: "Spot dead pockets early",
                        body: "Count every closed-off gap. A single square needs the dot. A gap of two needs the domino or the dot. A gap of five needs pieces that add up to five. If no leftover pieces fit a gap, undo now, not later.")
                    Tip(symbol: "arrow.uturn.backward", title: "Back up a little, not all the way",
                        body: "When you're stuck, lift the last two or three pieces rather than clearing the board. Most dead ends come from the most recent move.")
                    Tip(symbol: "flame", title: "Train on hard rolls",
                        body: "Set Practice to Hard or Brutal. Rolls with few solutions force exact placements, which builds the pattern sense that makes the easy ones fast.")
                }

                Section {
                    Tip(symbol: "checkerboard.rectangle", title: "Colour the board in your head",
                        body: "Shade the board like a chessboard. The domino, long bar, square, L and zig-zag always cover two light and two dark squares (one of each for the domino). Only four pieces are lopsided: the dot, the short bar and the corner each cover one extra of a colour, and the T covers three of one colour and one of the other.")
                    Tip(symbol: "plusminus", title: "Use the difference",
                        body: "Count the empty light and dark squares after the blockers go down. The difference has to be made up by those four lopsided pieces. If dark leads by 5, every one of them has to lean dark, T included, and that rules out most placements before you start.")
                } header: {
                    Text("The colour trick")
                } footer: {
                    Text("Turn on checkerboard shading and Practice shows the difference for each roll.")
                }
            }
            .navigationTitle("Coach")
        }
    }
}

private struct Tip: View {
    let symbol: String
    let title: String
    let text: String

    init(symbol: String, title: String, body: String) {
        self.symbol = symbol
        self.title = title
        text = body
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.md) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.Colors.accent)
                .frame(width: Theme.Spacing.iconRow)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(Theme.Colors.textSecondary)
            }
        }
        .padding(.vertical, 2)
    }
}
