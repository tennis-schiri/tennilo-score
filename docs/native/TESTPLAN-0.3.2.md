# TENNILO Score 0.3.2 / Build 41

## Implemented
- Watch projects points locally (not only when unreachable) from the last confirmed state and ordered durable outbox. Point labels, games, sets, serving team, regular and match tie-breaks, doubles/mixed lineups and normal point undo are reduced locally.
- ACK includes the confirmed snapshot; while actions are pending uncorrelated snapshots cannot overwrite the local projection. Replay checks previous score and rules; conflicting commands are retained locally and surfaced under Connection. Existing processed command ID check retained.
- Existing match archive and bundle identifiers preserved. Cached web bridge is explicitly upgraded on update.
- Watch icon uses the unchanged official source image and explicit watch launcher and notification sizes. Installer checks actual product and version. iPhone icon untouched.

## Automated checks performed on Linux
- Offline032Tests: advantage, no-ad, regular 10-point TB, side change, match finish/undo, short sets, MTB, best of five, doubles/mixed setup, journal round trip and rebase, retirement.
- Replay032Tests: causal ACK payload, archive record, stale action, changed rules, wrong match.
- Previous native smoke tests, JavaScript bridge tests, installer mocks, Swift syntax check.

## Required on real devices (not performed here)
1. Install both apps, open iPhone once and sync the match to watch. Verify version 0.3.2/41 and match archive.
2. Lock iPhone, count on watch through several games, change ends, undo. Verify immediate update and that opening iPhone does not duplicate points.
3. Switch off iPhone / Bluetooth and repeat with a complete match, including TB/MTB, doubles/mixed lineup and undo. Restart watch app mid-match; verify same projected score.
4. Reconnect and verify score, point history and pending count 0. Confirm previous completed matches remain. Simultaneous input on phone and watch should raise a conflict rather than silently merge.
5. Check launcher icon after update. Review installer asset report if still bright; do not uninstall or reset existing match data.

## Limits
- The first match must be prepared and synced from iPhone; creating a completely new match, rule edits, manual score correction and language changes still need a connected iPhone. Undo across rule changes requires the iPhone. Older doubles snapshots need one full sync to receive lineup state.
- Simultaneous conflicting streams are not automatically merged. Conflicting commands are retained locally, with count visible, but do not yet have a dedicated reconciliation UI. Replay rebuilds iPhone history with its own timestamps, so offline match duration/statistics timestamps still require device verification.
- Native watch projection of point warnings/pause labels is not yet a pixel-perfect copy of the demo. No Xcode/watchOS runtime here: device compilation, real WCSession, and icon rendering must be verified.
- Web demo unchanged; this is native-only.
