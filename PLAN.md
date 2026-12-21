# TinySeasons roadmap

## Phase 1 | Native foundation

Implemented the macOS 13 menu bar accessory, SwiftUI settings, UserDefaults persistence, transparent per-display overlay, SpriteKit snowfall, and universal packaging. The GitHub Actions packaging fix passed on the Phase 1 revision.

## Phase 2 | Christmas Wonderland

Implemented three snowfall depth layers, wind, adjustable intensity, Santa and his sleigh team, idle snowmen, walking penguins and reindeer, Christmas trees with twinkling lights, optional accumulation, shooting stars, and falling presents. Settings persist individual effect and character toggles and separate Santa and special event intervals.

The existing AppKit overlay still owns window behavior. The SpriteKit scene hosts layered snow and a scene theme. Christmas-specific scenery, sprites, choreography and event selection live in the Christmas theme. The Foundation core owns preferences and the reusable jittered event clock. The dependency-free Windows preview uses the same original sprites.

Windows browser smoke testing passed. The new Swift tests and universal package require a fresh GitHub Actions run. Runtime behavior and performance remain open in the [macOS validation guide](MACOS_VALIDATION.md).

## Phase 2.5 | Premium visual polish

Implemented a shaded, soft 2.5D Christmas sprite set with matching art and animation frames in Canvas and SpriteKit. Trees have snow-covered boughs, dimensional ornaments, independent lights and a golden star. Characters have blink frames, alternating foot poses and idle motion. Santa's team has staggered strides and a short spark trail. Snowfall retains three depth layers with a softer texture and mixed gusts, and the snow bank uses a shaded profile. Low Power Mode reduces particle work.

The desktop preview now offers three wallpaper palettes, simulated desktop chrome, an optional window, a checkerboard asset inspector, light and dark appearance, and a full-screen presentation mode. Windows Edge smoke tests passed and screenshots were captured. Native Swift tests, package verification, runtime behavior and performance are still awaiting macOS.

## Phase 3 | Premium macOS interface

Implemented a native status-item popover, timed pause and resume, a registry-backed theme gallery, sidebar settings, and two-step first-launch onboarding. Christmas Wonderland is the sole available theme. Eight planned themes have informational cards and no scene factories.

The interface shares SettingsManager with the overlay and adds persisted display placement, display count, appearance, character scale, activity, speed, and frame-rate preferences. Launch at Login uses the system service and reports availability or approval state. The renderer keeps the original Christmas artwork and animation architecture. The new icon and menu mark are packaged with the app.

Windows Edge smoke tests passed for the interface simulation and existing desktop preview. Phase 3 requires a fresh macOS build and XCTest run. Native appearance, login registration, window behavior and resource use require a Mac session.

## Next milestone | macOS validation

Run the macOS workflow, test the packaged app on macOS 13 and a current release, and profile single and multiple displays. Use the [macOS validation guide](MACOS_VALIDATION.md) for the scenario matrix.

## Phase 4 | Seasons and live weather

- Started the calendar core with local-time meteorological seasons for both hemispheres and XCTest coverage for month boundaries and time zones.
- Added browser previews for Winter, Spring, Summer and Autumn with selectable scenes and independent effects.
- Build Winter as the first additional registered theme and add an automatic mode with a manual theme override.
- Connect a selected city to current conditions. Show when a reading was last updated and retain the last available result if a refresh fails.
- Translate conditions into independent overlay effects, starting with rain, snow and wind. Weather effects are drawn over the user's existing wallpaper.
- Keep macOS regression checks open for Christmas click reactions and desktop click-through.
