# AGENTS.md

Pip's Pond is an offline macOS desktop pet with focus sessions and habit tracking. It uses SwiftUI and AppKit, with no third-party dependencies. See `README.md` for behavior, timings and a source map.

## Commands

Run everything from the repository root.

```sh
# Build
xcodebuild -project PipsPond.xcodeproj -scheme PipsPond -configuration Release -derivedDataPath .build build

# Model checks (there is no XCTest target)
mkdir -p .build
xcrun swiftc PipsPond/Pond.swift PipsPond/Stroll.swift PipsPond/Rub.swift Checks/PondChecks.swift -o .build/checks
.build/checks

# Regenerate the app icons after changing how Pip is drawn (overwrites the PNGs in AppIcon.appiconset)
xcrun swiftc -parse-as-library $(ls PipsPond/*.swift | grep -v Desktop.swift) Checks/RenderIcon.swift -o .build/rendericon
.build/rendericon

# Pack a build into a DMG
Scripts/make-dmg.sh ".build/Build/Products/Release/Pip's Pond.app" .build/Pips-Pond.dmg
```

Run the model checks after changing `Pond.swift`, `Stroll.swift` or `Rub.swift`, and extend `Checks/PondChecks.swift` when their rules change.

## Constraints

- **Stay offline.** The app is sandboxed with no network entitlement. Don't add networking, analytics, sign-in or packages.
- **Apple silicon only.** The project sets `ARCHS = arm64`. Intel Macs aren't supported.
- **Support macOS 14.** Liquid Glass and Foundation Models need macOS 26, so keep them behind `#available` with a fallback. Use the helpers in `Glass.swift` (`pondGlass`, `glassGroup`, `glassButton`) instead of calling `glassEffect` directly.
- **Respect Reduce Motion** in every animation. Views read `accessibilityReduceMotion`; `Desktop.swift` checks `NSWorkspace`.
- **Keep it gentle.** No penalties for days away, and automatic walks never count as a user's check-in.
- The project uses Swift 6. UI and model classes are `@MainActor`.

## Things to know

- `Pond.swift`, `Stroll.swift` and `Rub.swift` must build without SwiftUI or AppKit, because the checks compile them on their own.
- `Desktop.swift` and each file in `Checks/` have their own `@main`, so never compile two of them together.
- `PipsPond/` is a synchronized folder in the Xcode project. New files there join the target without editing `project.pbxproj`.
- Progress is a JSON-encoded `Pond` in UserDefaults under `pond.v1`. If it fails to decode, the user silently starts over, so new stored properties must be optional or decoded with a default. Demo mode is never saved.
- `Pip.nose(in:facesLeft:seated:)` gives the spot to rub. Update `Pip.nose` if the head is redrawn.
- Pip is drawn in code (`Pip.swift`, using the `Pen` type in `Ink.swift`). There are no image assets besides the icons.
- `NSPopover`'s built-in animation is off because it opens over Pip and then jumps aside. `animatePond` in `Desktop.swift` moves the whole window instead, so the corners, arrow and shadow stay together. `popoverShouldClose` delays closing until the animation ends; use `pond.close()` when the pond must close at once.
- Every redraw of Pip costs CPU, and hidden windows keep animating. `checkVisibility` in `Desktop.swift` pauses Pip when a window can't be seen, and `Breathing` in `Pip.swift` stops while walks or tricks drive the redraws. Measure CPU use after changing either.
- `ImageRenderer` leaves out buttons, toggles and glass. Take README screenshots from real windows.
- `Run/` and `.build/` are ignored by Git. `Run/Pip's Pond.app` is the copy in daily use: quit it before replacing it, and don't test with its bundle ID (`local.pipspond.mac`), because that shares its saved progress. Override `PRODUCT_BUNDLE_IDENTIFIER` for test builds.

## Conventions

- UI copy, code comments and documentation are in English. Copy is short, warm and never scolding.
- README images live in `docs/images/`. Update them when the UI they show changes.
- Keep the README's authorship section accurate, including its AI assistance and mascot rights notes.
- `.github/workflows/nightly.yml` builds pull requests and publishes every push to `main` as the `nightly` prerelease.
- Changes go through a branch and a pull request, squash-merged into `main`.
