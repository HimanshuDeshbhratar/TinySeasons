# macOS validation

Test the packaged GitHub Actions artifact in a logged-in Mac desktop session. Record the commit, macOS version, Mac model, display layout and scaling, and whether each check passed, failed, or was blocked. Include reproduction steps for failures. Repeat on macOS 13 and a current supported version where available.

| Check | Procedure and expected result |
| --- | --- |
| Finder layering and click-through | Enable maximum snowfall on a contrasting wallpaper. Select, drag, and open a Finder desktop icon. Snow is visible over the wallpaper and below the icons. Clicks and drags reach Finder. |
| Window layering and focus | Type in another app while snow is running. Disable and re-enable snow from the menu bar, then resume typing. Snow stays below app windows. The overlay never takes keyboard focus. Open Settings separately and confirm it can take focus when requested. |
| Spaces and full screen | Create two desktop Spaces and switch between them. Open a full-screen app and then return to the desktop. Snow appears on desktop Spaces with no visible overlay over the full-screen app or leftover window on return. |
| Retina and mixed scaling | Use Retina and non-Retina displays if available. Change display scaling at runtime. Snow fills each display without clipping or gaps. |
| Display changes | Connect and disconnect a display, rearrange displays in Settings, and change resolution while snow is running. Snow follows the current layout and each connected screen has a single effect. |
| Sleep and wake | Sleep the displays and wake them. Snow resumes on the connected displays when enabled. Repeat with animations disabled and confirm they stay off. |
| Reduce Motion | Enable and disable Reduce Motion in Accessibility settings while snowfall is active. Snow stops when enabled and resumes when disabled. |

## Compare performance

Keep the same wallpaper, foreground workload, power source and display settings within each comparison. Use Activity Monitor to confirm the TinySeasons PID. Keep TinySeasons running throughout each comparison and let each setting settle for 30 seconds before sampling. Run the three commands individually after applying their corresponding setting. Replace 12345 with the PID.

    bash Scripts/profile-app.sh single-disabled 12345 60 single-disabled.csv
    bash Scripts/profile-app.sh single-normal 12345 60 single-normal.csv
    bash Scripts/profile-app.sh single-low-power 12345 60 single-low-power.csv

For both active cases, use 55% intensity and leave Reduce Motion off. Repeat the three runs with multiple displays using distinct filenames. The script samples process CPU percentage and resident memory in KiB. The CPU value comes from macOS ps and is a smoothed process estimate. Use the same sampling method across scenarios. Capture Activity Monitor Energy Impact and a separate Instruments Time Profiler trace for each setting if investigating resource use. The CSV contains process metrics only. Renderer frame timing and GPU utilization need separate instrumentation.

For each run, record sample count, median and peak CPU, median and peak resident memory, and observations about visual smoothness. Record the results for both display configurations and document any failures.

## Christmas Wonderland

Use the packaged app to confirm each character and effect toggle updates the live scene and survives relaunch. Set both intervals to 15 seconds to observe several visits. Check Santa's sleigh and reindeer team, walking penguins and reindeer, event fade-ins and exits, tree lights, snowfall depth and the snow bank. Test zero snowfall intensity with characters enabled, and disable characters while they are moving. Repeat with Low Power Mode and verify changes by measuring frame timing and resource use.

Inspect the polished sprites on bright, dark and neutral wallpapers at native and Retina scaling. Watch for snow texture edges, bank banding, glow clipping, seams between stride frames, and trail residue after Santa exits or is disabled. Compare Normal and Low Power modes on one and multiple displays.

## Phase 3 interface

Launch a fresh install of the packaged app. Finish onboarding with custom preferences, relaunch, and confirm the overlay and menu retain them. Open and dismiss the popover with the mouse and keyboard. Test Pause, Resume, and automatic expiry. Browse all nine gallery cards and check that only Christmas Wonderland is active. Open each sidebar section and verify settings apply and persist. Change appearance while Settings is open.

Toggle Launch at Login from the installed bundle, confirm the result in System Settings and verify after logging out and back in. Exercise both window levels with Finder and another app, and test primary-only mode across display reconnects. Check inactive-session pausing during fast user switching. Compare the chosen frame limits and Low Power Mode using the performance procedure.
