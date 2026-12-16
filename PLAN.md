# TinySeasons roadmap

1. **Phase 1 foundation.** Build a macOS 13 menu bar accessory with a SwiftUI settings window. Persist animation, intensity and power controls. Render procedural Christmas snowfall in one transparent SpriteKit view per display. Build, test and package with GitHub Actions.
2. **Validate on macOS.** Check click-through behavior, focus, Finder layering, Spaces, full-screen apps, Retina scaling, display reconfiguration and sleep/wake. Profile one and multiple displays before committing to performance targets.
3. **Complete Christmas Wonderland.** Add a theme catalog and previews, decorations, animations for Santa and companion characters, and a scheduler for occasional events. Keep rendering and window lifecycle independent of theme-specific artwork.
4. **Expand themes.** Add a validated theme manifest when the second theme defines the shared fields. Consider weather, scheduled switching, downloads and purchasing after the local theme model is stable.

## Phase 1 architecture

AppKit owns the menu bar item and window lifecycle. SwiftUI owns settings presentation. The overlay manager reconciles display IDs and sets window policy. Each scene owns its particles and resizes with its view. The Foundation-only core owns persistence and rendering policy so tests can cover them without a window server.

The overlay uses desktop window levels and stays below ordinary application windows. Spaces and Finder layering depend on macOS window-server behavior and need visual validation. SwiftPM avoids an Xcode project for this first phase. A packaging script provides the application bundle and agent metadata.
