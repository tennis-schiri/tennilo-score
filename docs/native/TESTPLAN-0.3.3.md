# TENNILO Score 0.3.3 / Build 42

- Experimental live-match screen ignores top and bottom container safe area; no negative offset. Top-left controls use a reserved width; system clock remains untouched. Top padding 6 pt, left inset 18 pt. Remaining height is allocated to score tiles. Bottom inset stays 12 pt. Menu uses the regular safe area; live score hit testing is disabled while menu is open. Selection and pause overlays keep 30 pt top clearance.
- Preserve 0.3.2 offline scoring, synchronization, app identifiers, archive and pinned demo revision. No web deployment.
- Watch launcher catalog retains dark original PNG and explicit sizes, with 33pt notification variant added. Previously light in-app ScoreMark now uses the same dark PNG. Both watch build configurations explicitly specify CFBundleIconName; installer refuses to install if built bundle icon metadata is incorrect. Existing diagnostic logs and compiled asset report retained. No uninstall or data reset.

## Device acceptance (not performed on Linux)
1. Install both apps and confirm 0.3.3/42. Verify duration and gear align to left of system time without overlap or clipping, including a match longer than 60 minutes. Tap gear; verify menu, close, score controls, and Undo. Check first-serve, doubles setup, rest and finish overlays.
2. Verify point tiles and bottom clearance on real watch. If watchOS intercepts taps in the upper safe area, a revised placement is necessary.
3. Inspect the launcher icon. If still light, restart Watch without uninstalling; retain the installer output and watch-icon-assets.json / watch-info.plist for investigation. The actual launcher cache and image rendering cannot be verified here.
4. Repeat 0.3.2 offline/sync scenarios; ensure no lost/duplicated points.
