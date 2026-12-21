# TinySeasons

TinySeasons is a macOS 13+ menu bar app that adds seasonal animation over the desktop. Christmas Wonderland includes layered snowfall, a flying sleigh team, snowmen, walking penguins and reindeer, lit Christmas trees, snow accumulation, shooting stars and falling presents. The artwork is original and the native app has no third-party dependencies.

Click the TinySeasons menu bar icon for the active theme preview, animation switch and intensity, quick character toggles, and 15-minute or one-hour pauses. The Theme Gallery shows Christmas Wonderland and eight Coming Soon themes. On first launch, the welcome flow lets you choose your initial animation, snowfall and Low Power Mode preferences before activating Christmas Wonderland.

Settings has General, Appearance, Performance and About sections. Desktop-only mode is the default. Above windows changes the window level in regular desktop Spaces and remains click-through. Primary display mode uses the first screen in the macOS display list. Activity affects snow density and visitor cadence, and snowfall intensity adjusts only snow. Low Power Mode reduces density, slows event scheduling and caps the selected frame rate at 30 fps. Display sleep and macOS Reduce Motion always suspend the overlay. Pausing for an inactive user session is configurable.

Launch at Login uses macOS Service Management and requires the packaged app bundle. If System Settings approval is pending, TinySeasons provides a link to Login Items. Automatic theme switching is marked Coming Soon. See [Apple Service Management](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp).
## Windows browser preview

From PowerShell in the project folder:

```powershell
Set-Location E:\animation
Start-Process .\Preview\index.html
```

The page opens directly in your default browser. Click TinySeasons in the simulated menu bar to open the popover, Settings or Theme Gallery. Use Preview onboarding above the desktop to replay the welcome flow. Browser preferences last for the current page. Launch at login and multiple monitors are labeled as macOS-only. Choose Bloom, Midnight or Linen to see the transparent scene against different wallpaper palettes. Enable the sample window to see how animation sits behind a foreground app. Checkerboard removes the desktop chrome and lets you isolate a sprite with the Inspect menu. Use Present full screen for a stage without the settings and toolbar, and Escape to return. The preview starts paused when the system requests reduced motion.

Canvas and SpriteKit use the same 15 transparent textures, including blink and stride poses, ornaments and spark artwork. The browser adds simulated desktop chrome and accelerated event timing. The native app renders over your actual wallpaper and uses SpriteKit actions and emitters. Each has a low-power option that reduces particle density and frame cadence. The browser also limits its device pixel ratio to two.
Run the Windows smoke test with Node.js 22 or newer and a Chromium browser:

```powershell
node .\Preview\smoke-test.mjs 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
```

## Season previews

Choose Winter, Spring, Summer, or Autumn from **Season preview** or open an individual preview from the browser gallery. Each has a photorealistic generated landscape with separate tree and wildlife sprites and its own animated effects. Wildlife stays small in the scene. The fox and turtle step through four foot poses and the rabbit cycles through a bound. Click the owl or choose Watch owl fly to see takeoff, wingbeats and landing. Trees blend into the photographed foreground with contact shadows and ground occlusion. Pause or adjust **Effect intensity** to inspect it. Choose **Christmas** to return to the existing desktop preview. These scenes use simulated effects and are available in the browser preview.

## Desktop surprises

Click a snowman to scatter it into a snow pile. It reforms after about four seconds. Click a walking penguin for a surprised hop. Click a landed present to unwrap a randomly chosen festive activity idea. Click a tree for a ripple of warm lights, a star flash, and a dusting of snow. Click the sleigh for a wave, a reindeer lift, and a crimson-and-gold trail. Santa sometimes drops another present if presents are enabled and the scene has room for one. On macOS, reactions are limited to desktop clicks and the overlay still passes input through to Finder.

## Visual presets

Choose **Soft**, **Balanced**, or **Vivid** to change snow brightness and foreground detail. Vivid uses brighter snow and crystal-shaped flakes. On macOS the preset is under **Settings → Appearance → Scene**. In the browser, **Cinematic winter** adds a photographic winter valley and a larger Santa flyby. The sleigh climbs and levels out before descending, and each reindeer cycles its own hoof poses as the reins follow the team. Use **Present full screen** to show the cinematic scene without desktop chrome. The native app renders over the existing wallpaper.

## macOS build, test, and run

Push the project to a GitHub repository with Actions enabled. The [macOS workflow](.github/workflows/macos.yml) runs on pushes and pull requests and can also be started from the Actions tab. It runs XCTest before building and uploading the universal development app. Download the **TinySeasons-macOS** artifact after a successful run and extract its inner ZIP on a Mac.

On a Mac with Xcode and its command-line tools selected:

```bash
swift test
bash Scripts/package-app.sh
open dist/TinySeasons.app
```

The script copies the artwork and original application icon into the app bundle, validates bundle metadata, checks the Apple silicon and Intel executable slices, and creates the ZIP. Signing for distribution and notarization are later work.

## Project structure

| Path | Purpose |
| --- | --- |
| Sources/TinySeasons/ | AppKit windows and menu, SwiftUI settings, SpriteKit scene and Christmas theme |
| Sources/TinySeasons/ChristmasArt/ | Shared native and preview sprite PNGs |
| Sources/TinySeasons/Branding/ | Original app and menu bar icons, shared with the browser |
| Sources/TinySeasonsCore/ | UserDefaults, desktop preferences, snowfall policy and randomized event clock |
| Tests/TinySeasonsCoreTests/ | Persistence, rendering policy and randomized clock tests |
| Preview/ | Standalone desktop scene preview and browser smoke test |
| Scripts/ | Packaging, macOS profiling and optional artwork regeneration |
| [PLAN.md](PLAN.md) | Progress and next milestones |

To regenerate the original artwork after editing its source, run `python Scripts/draw-christmas-art.py` with Pillow installed. Run `python Scripts/draw-branding.py` with Pillow to regenerate the branding. Preview and native builds use the checked-in assets.

## Verification

The Windows Edge smoke test covers existing seasonal animation, desktop layouts, the menu bar popover, quick characters, the gallery, sidebar settings, timed pause and resume, and onboarding. Pass an existing output directory as a second test argument to capture screenshots. Swift compilation, XCTest and universal packaging for Phase 3 remain pending a macOS workflow run.
Use the [macOS validation guide](MACOS_VALIDATION.md) to check the packaged app and measure CPU and resident memory. The public desktop window level is intended to place the overlay above the wallpaper and below Finder icons and ordinary windows. Verify actual layering and focus with the packaged app on a Mac. No macOS performance baseline has been measured.
