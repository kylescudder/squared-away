# AGENTS.md

## Project

Squared Away is an offline SwiftUI trainer for a dice-and-polyomino race
puzzle (6×6 board, seven blocker dice, nine pieces). See README.md for the
rules, the dice faces and where they come from.

## Shared conventions

- Follows the house iOS layout: `<App>/<Feature>/` folders, XcodeGen,
  `Components/Theme.swift` copied byte-for-byte from the shared core, app
  tokens in `Components/Theme+App.swift`.
- Test files import the app as `@testable import AppUnderTest` (module alias
  in `project.yml`).
- There is no backend, auth, billing, sync, push, widget or site code, so the
  `Scripts/check-shared-*.sh` manifests are not used here.

## Common commands

```sh
xcodegen generate
xcodebuild build -project SquaredAway.xcodeproj -scheme SquaredAway \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
xcodebuild test -project SquaredAway.xcodeproj -scheme SquaredAway \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

## Architecture

- `Game/` is pure Swift with no UI: `Cell`, `Dice`, `Puzzle` (numbering and
  rolling), `PieceKind`/`Orientation`/`Placement`, `Solver` (exact cover on
  `UInt64` masks) and `Difficulty` (bands from solution counts).
- `Practice/PracticeModel` owns a round: placements, tray orientations, the
  clock, hints, reveal, dead-end checks and recording to `StatsStore`.
- Drag and drop: `PieceDragModifier` reports the finger in the `play`
  coordinate space and `PracticeView` snaps it to the grid frame reported by
  `BoardView`. A dragged piece's source view stays on screen at opacity 0,
  because removing it cancels the gesture.
- Settings are `@AppStorage` keys in `App/Settings.swift`.
- If you change the dice or pieces, rerun a full solve of all 62,208 rolls
  and update the bands in `Difficulty.swift` and the numbers in README.md and
  `CoachView`.

## Strict concurrency

`SWIFT_STRICT_CONCURRENCY: complete`. Models are `@MainActor @Observable`.
Solving runs in `Task.detached`; `Game/` types are `Sendable` values.

## What not to commit

`SquaredAway.xcodeproj/`, `build/`, DerivedData and `.DS_Store` (see
`.gitignore`).
