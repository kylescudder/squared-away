<img src="SquaredAway/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="96" height="96" alt="">

# Squared Away

A native iOS trainer for the dice-and-polyomino race game: roll seven dice,
drop a blocker on each square they show, then fit nine pieces into the 29
squares left. Built to get fast enough to beat Amelia.

## Features

- **Practice.** Every real dice roll, drag-and-drop pieces (tap to turn,
  Flip to mirror, double-tap a placed piece to take it back), Undo and Reset,
  a running clock, and a check the moment the board is full. Auto-flip drops
  a piece flipped over when only that side fits.
- **Difficulty from the maths.** Every roll's solutions are counted as it is
  dealt. Deal any roll, or only Easy, Medium, Hard or Brutal ones (the
  hardest 5%, down to 11 solutions).
- **Puzzle numbers.** All 62,208 rolls are numbered, so two people can race
  the same layout.
- **Help that's honest.** Hint outlines one piece that fits with what's
  already on the board, Solve finishes it from your position, and dead-end
  warnings flag a doomed board straight away. Any help marks the solve as
  assisted, and assisted solves don't count towards records.
- **Table mode.** For the real board: rolls the dice, keeps a stopwatch and a
  running score between two named players, and shows a solution afterwards.
- **Stats.** Best, last-5 average, overall average and a trend chart of
  clean solves.
- **Coach.** Strategy tips, including the checkerboard colour trick, with
  optional shading and a light/dark count on Practice.

## Stack

- SwiftUI and Observation, iOS 18+, Swift strict concurrency `complete`.
- Swift Charts for the trend chart.
- XcodeGen (`project.yml`); the `.xcodeproj` is generated and git-ignored.
- No backend, accounts or network. History lives in `UserDefaults`.

## Repo layout

```text
SquaredAway/
  App/          SquaredAwayApp, RootView (tabs), Settings keys
  Game/         Cell, Dice, Puzzle, Piece, Solver, Difficulty (no UI)
  Practice/     PracticeModel, PracticeView, TrayView, PieceDrag
  Table/        TableView
  Stats/        StatsStore, StatsView
  Coach/        CoachView
  Components/   Theme (shared), Theme+App, BoardView, PieceShape, DiceRowView
  Resources/    Assets.xcassets (AppIcon, AccentColor)
SquaredAwayTests/  unit tests for dice, pieces, solver, practice and stats
Scripts/ci/        ExportOptions.plist for the TestFlight export
.github/workflows/ ios-build.yml (PRs), ios-testflight.yml (main)
project.yml        XcodeGen spec
```

## Getting started

```sh
brew install xcodegen   # once
xcodegen generate
open SquaredAway.xcodeproj
```

Pick the `SquaredAway` scheme and run it on a simulator, or on your phone
after choosing your team under Signing & Capabilities.

## Development

```sh
xcodegen generate
xcodebuild test -project SquaredAway.xcodeproj -scheme SquaredAway \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

In Debug builds, launching with `-sample-stats` fills Stats with made-up
solves, which is handy for screenshots.

## Releasing

### iOS app

Merging to `main` runs `.github/workflows/ios-testflight.yml`, the same
process as the other apps: it archives with manual signing, numbers the build
with the run number and uploads it to TestFlight. Run it by hand from the
Actions tab, or pass a delivery UUID to `verify_delivery_id` to wait for
Apple's processing. Pull requests run `ios-build.yml` (simulator build and
unit tests).

| Setting | Value |
|---|---|
| Bundle ID | `uk.co.kylescudder.squaredaway` |
| Provisioning profile | App Store profile named `SquaredAway App Store` |
| Secret `IOS_SQUAREDAWAY_PROFILE_BASE64` | that profile, base64-encoded |
| Secrets shared with the other apps | `APPLE_TEAM_ID`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_KEY_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_P8`, `IOS_DISTRIBUTION_CERTIFICATE_BASE64`, `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD`, `IOS_KEYCHAIN_PASSWORD` |
| Runner | `xcode-27` (TestFlight), `macos-26` (PR build) |

One-time Apple setup: register the bundle ID, create the App Store
provisioning profile against the existing distribution certificate, and
create the app record in App Store Connect with that bundle ID.

## How the game works

The board is 6×6, rows A–F from the top and columns 1–6 from the left. Seven
dice each show a square. Between them the dice cover all 36 squares exactly
once, so a roll always gives seven different blockers:

| Die | Printed faces |
|---|---|
| 1 | A1 C1 D1 D2 E2 F3 |
| 2 | A2 B2 C2 A3 B1 B3 |
| 3 | C3 D3 E3 B4 C4 D4 |
| 4 | E1 F2 F2 B6 A5 A5 |
| 5 | A4 B5 C6 C5 D6 F6 |
| 6 | E4 F4 E5 F5 D5 E6 |
| 7 | F1 F1 F1 A6 A6 A6 |

Dice 4 and 7 repeat faces, so there are 6·6·6·4·6·6·2 = 62,208 distinct rolls.
Rolls pick from the printed faces, so the odds match a real throw.

The nine pieces are a dot, a domino, a short bar (3), a corner (3), a long
bar (4), a square, a T, an L (4) and a zig-zag (4): 29 squares in all.

The solver (`Game/Solver.swift`) is an exact-cover search on 36-bit masks
that always fills the lowest empty square next. Solving every roll on a Mac
takes about three minutes. Every roll is solvable, with between 11 and
22,317 solutions (median 1,340). The difficulty bands in
`Game/Difficulty.swift` come from that run.

The face lists were cross-checked against three open-source solvers, which
agree:
[dbiel/genius-square](https://github.com/dbiel/genius-square),
[alexjcook/GeniusSquareSolver](https://github.com/alexjcook/GeniusSquareSolver) and
[OutlawGlue/Genius-Square-Solver](https://github.com/OutlawGlue/Genius-Square-Solver).
The solvability result matches the publisher's claim and
[Noah Jensen's WWU honours thesis](https://cedar.wwu.edu/wwu_honors/711).

## Development notes

- This is a personal, offline app. It uses the house layout, XcodeGen setup,
  shared `Theme.swift`, the `AppUnderTest` module alias and strict
  concurrency, but leaves out the backend, auth, billing, sync, push, widgets,
  site and TestFlight pieces that the shared iOS core brings in.
- The look, name and artwork are original. Only the game mechanics (board,
  dice faces and piece set) follow the physical game.
