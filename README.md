# TinySeasons

TinySeasons is a native macOS menu bar app for seasonal desktop animation. Phase 1 adds Christmas Wonderland snowfall over the existing wallpaper. It targets macOS 13 or later and has no third-party dependencies.

Open the snowflake in the menu bar to toggle animations, choose an intensity, switch on Low Power Mode, or open Settings for a fine-grained slider. Preferences persist across launches. Low Power Mode lowers the requested frame rate from 60 to 30 FPS and halves emission density. Reduce Motion and display sleep suspend snowfall.

## Build, test, and run

From Windows, push these files to your GitHub repository with Actions enabled. The [macOS workflow](.github/workflows/macos.yml) runs on pushes and pull requests and can also be started from the Actions tab. Check the **Build and test** step for XCTest results. After a successful run, download the **TinySeasons-macOS** artifact and extract its inner ZIP on a Mac. The bundle is for development inspection and testing. Use the Mac build commands below if local security policy prevents opening a downloaded development build. Distribution signing and notarization are later work.

On a Mac with Xcode and its command-line tools selected:

    swift test
    bash Scripts/package-app.sh
    open dist/TinySeasons.app

The script builds for Apple silicon and Intel, checks bundle metadata and binary architectures, and creates a ZIP preserving the app bundle.

## Project structure

| Path | Purpose |
| --- | --- |
| Sources/TinySeasons/ | AppKit menu and desktop windows, SwiftUI settings, SpriteKit scene |
| Sources/TinySeasonsCore/ | UserDefaults settings and snowfall rendering policy |
| Tests/TinySeasonsCoreTests/ | Persistence, intensity limits and rendering policy tests |
| Packaging/ and Scripts/ | Agent bundle metadata and packaging |
| .github/workflows/ | macOS build, test and artifact upload |
| [PLAN.md](PLAN.md) | Architecture and implementation milestones |

The overlay uses the public Core Graphics desktop icon window level and AppKit's all-Spaces behavior. Its intended layer is above the wallpaper and below Finder icons and ordinary windows. See Apple's [window collection behavior](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct) and [mouse event handling](https://developer.apple.com/documentation/appkit/nswindow/ignoresmouseevents).

## Verification

Windows is used for source and configuration checks. Compilation, XCTest and packaging require the macOS workflow or a Mac with Xcode. The initial workspace has no connected GitHub repository, so no CI run result is available yet.

On a Mac, verify menu and settings synchronization, persistence after quitting, Finder icon interaction, and keyboard focus in another app. Repeat with multiple displays, different scales, full-screen apps and Spaces. Connect and disconnect a display while snow is falling. Toggle Reduce Motion in Accessibility settings and check display sleep and wake. Repeat on macOS 13 to validate the minimum OS.

For performance, use Activity Monitor to record CPU, memory and Energy Impact, and use Instruments Time Profiler to capture 60-second runs. Record the OS version, hardware, display layout, and intensity. Compare disabled animations, 55% intensity, and 55% with Low Power Mode on the same setup. Repeat with one and multiple displays. Phase 1 has no measured performance baseline.

Next milestone is macOS behavior and performance validation, followed by Christmas decorations and character animation.
