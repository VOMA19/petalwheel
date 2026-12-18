# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Petalwheel is a macOS 14+ menu-bar file converter (Swift Package, single executable target, no Xcode project). The user drags files, taps Shift, and drops them on a petal of a radial "fan" wheel. Outputs go next to the originals, which are never modified.

## Commands

```bash
brew install ffmpeg webp                     # dev deps when not using the bundled toolchain
swift build && .build/debug/Petalwheel       # build and run the app
./scripts/build-app.sh [--install]           # release .app in build/ (embeds ffmpeg/ffprobe/cwebp)
./scripts/build-ffmpeg.sh                    # build the LGPL ffmpeg into build/ffmpeg-lgpl (slow, once)

# Tests: end-to-end through the headless CLI, there are no XCTest targets
./scripts/test-suite.sh --binary .build/debug/Petalwheel --quick     # what CI runs
./scripts/test-suite.sh --binary .build/debug/Petalwheel             # full matrix, a few minutes
./scripts/test-suite.sh --filter 'tool/split|convert/tone' --keep    # subset; keep outputs for inspection
python3 scripts/check-l10n.py                                        # localization check, also in CI

# CLI (same engines as the UI; output is always English)
.build/debug/Petalwheel --convert webp photo.png
.build/debug/Petalwheel --tool compress video.mov
.build/debug/Petalwheel --list
```

Reports land in `build/test-report.md` and `build/test-report.xml`. See `docs/TESTING.md` for fixtures and validation rules, and `docs/RELEASE.md` for DMG, signing and notarization.

## Constraints

- **Branch `theme/purple-glow` is for the visual restyle ONLY.** On this branch, do not modify `Sources/Petalwheel/Model`, `Sources/Petalwheel/App` or `Sources/Petalwheel/Engine` without explicit authorization from the user.

- **Command Line Tools only, no Xcode.** Macro-based SwiftUI wrappers (`@State`, `@Observable`) don't compile. Use `ObservableObject` with `@StateObject` / `@ObservedObject`.
- **Localization:** every user-facing string goes through `L()` / `Lp()` (`App/Localization.swift`) or a SwiftUI literal, with entries in both `Resources/en.lproj` and `Resources/ru.lproj` `Localizable.strings`. Russian plurals need `one`/`few`/`many`. `CommandLineMode.swift` is exempt (CLI stays English). Don't interpolate into SwiftUI literals; use `L()` with format args.
- **Russian README:** `README.ru.md` mirrors `README.md`; update both.

## Architecture

The pipeline is **Model → Fan → App (JobCoordinator) → Engine/Editors**.

- `Model/Contracts.swift` holds the shared contracts. Its header says to change them only deliberately:
  - `ConversionEngine` (`canConvert` / `convert`): one per format family in `Engine/*Engine.swift`.
  - `ToolModule` (`canRun` / `run`): `Image/Media/Archive/FolderToolsModule`.
  - `FileTool`: the enum of every tool. `ToolOptions` is the single parameter bag for all tools.
  - `OutputNaming`: all output paths (`photo (compressed).jpg`, `photo 2.jpg`, temp dirs).
- `Model/ConversionCatalog.swift` is the source of truth for which format converts to which. `Model/ToolCatalog.swift` decides which tools and fan categories apply to the dragged files (only those valid for *every* file are shown). `FolderCatalog` does the same for dropped folders.
- `App/JobCoordinator.swift` routes a fan selection to the first engine whose `canConvert` matches, or to the tool module whose `canRun` matches. It runs per-file jobs concurrently (bounded by `JobSettings`) and drives the progress HUD. Batch tools (collage, PDF, merge, join, archive) take all inputs at once.
- **Engine order matters and is duplicated.** The `engines` array is defined in both `JobCoordinator` and `App/CommandLineMode.swift`. The specific engines (`RawImageEngine`, `IconEngine`, `DataFormatEngine`, `SubtitleASSEngine`, `FB2Engine`) must come before the generic ones. Change both lists together. Also note the CLI's `toolModules` leaves out `FolderToolsModule`; folders go through `FolderCommandLine`.
- **Interactive tools** (`FileTool.isInteractive`) open an editor via `App/EditorRouter.swift` instead of running headless. Each editor returns an `EditorExport` closure, which the coordinator runs with the HUD. The CLI rejects them.
- `App/DragGestureMonitor.swift` detects drag + Shift by polling the mouse, modifiers and drag pasteboard, so no Accessibility permission is needed. `Fan/` draws the wheel.
- External binaries (ffmpeg, ffprobe, cwebp) come from `Contents/Resources/Tools` inside the .app, and from Homebrew otherwise (`Engine/ProcessRunner.swift`).

## Adding a format or tool

1. Add the case to `FileFormat` / `FileTool`, and the conversion pairs to `ConversionCatalog` or the tool to `ToolCatalog`.
2. Implement it in an engine or module. Register a new engine in **both** engine lists.
3. Mirror the format in `targets_for()` in `scripts/test-suite.sh`. The suite's `--list` coverage check fails until it knows every listed format and tool.
4. Add en + ru strings, then run `check-l10n.py`.

The app was renamed from Kumquat in 1.1.0. Some legacy names remain on purpose (the `KQ` prefixes, `PreferencesMigration`, `KQ_TIMEOUT`). Don't rename them casually: `PreferencesMigration` carries old settings over.
