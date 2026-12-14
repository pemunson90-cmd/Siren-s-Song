# Gemini Web campaign playtest | December 13, 2026

This branch is a standalone record and must not be merged. It does not replace the accepted game baseline. The game fixes are in the branch history. The played Web binaries and save snapshots are not published here.

## Read first

- [Level-by-level design retrospective](design-retrospective.md): all 42 operations accounted for, played routes and difficulty, confusing mechanics, and design priorities.
- [Follow-up: FOLD and UNDO waypoint input](control-seat-follow-up.md): focused reproduction, scoped source fix, native fixture results and remaining Web/device limits.
- [Historical run notebook](run-01-notebook.md): observed routes, failed attempts, recoveries, player friction and source findings.
- [Machine-readable evidence](evidence.json): exact played build, reproducibility pins, observed coverage and hashes for retained screenshots.
- [Retained screenshots](evidence/): the Cold Foundry repair and the rollback boundary. Later pre-rollback pictures that did not survive are not represented as files.

The first run recovered operations 01 through 07, 09, 11 and 12, then entered 13. It did not reach an ending. A cloud rollback returned the live profile to the start of operation 05 with four credited operations. The owner approved replaying those lost operations and continuing on the same profile. Keep replay outcomes separate from the original run, and back up the playable state privately after each arc.

The replacement export was verified in play at Cold Foundry. The last three source fixes were not built into the Web artifact. Web play at a Fold-like aspect ratio is not a physical Fold 7 test.

## Replay checkpoint: Shelf

Operations 05 and 06 are recovered again. The campaign board confirms six credits and Op 07 next. No ending yet. See [replay route notes](run-02-replay-shelf.md) and the [replay evidence manifest](run-02-shelf-evidence.json). The private backup was verified separately.

## Replay checkpoint: Divergence

Operations 07, 09 and 11 are recovered again via the Shelf route. The game displayed nine credits and Op 12 Confluence next after reopening the campaign. No ending yet. Read the [Divergence route notes](run-02-replay-divergence.md) and [evidence manifest](run-02-divergence-evidence.json) for the three debriefs, the nine-credit board and the exact played build.

## Replay checkpoint: Confluence and the witness rescue

Confluence is recovered again and The Concealed Record is cleared for the first time. Standing Down is a provisional fork, not the ending. After reopening, the game showed eleven credits and Op 15 Glass Fence. See the [route notes](run-02-replay-confluence.md) and [evidence manifest](run-02-confluence-evidence.json) for the failed attempt, successful rescue, and exact played build.

## Mid-Glass Reach checkpoint: Sorley

Glass Fence and Needle Strait are cleared. The optional trawler photographs established that Sorley's boy was alive; the separate rescue operation brought him out. The board shows 15 credits and Op 17 Furnace Drift next. See the [route notes](run-02-replay-sorley.md) and [evidence manifest](run-02-sorley-evidence.json) for the played routes, 37 screenshots, and the exact build.

## Source-only fixes from Glass Reach

- Archive: clear the inherited minimum width on the wrapped operations banners that clipped the controls when Sorley's teaser appeared. Source commit bbe9fe614deab621fca42a179caf30cac08cae07.
- Receiver actions: the chosen passive receiver's object menu sends LISTEN to that receiver instead of falling through to an automatically framed photo. The craft's separate PHOTO and LISTEN still exist. Source commit ba926a75bcb81b0fa6bff35132df588c097241c1.

Neither change was rebuilt into the Web artifact used for the campaign. The prior notes and screenshots describe the played build, not acceptance of these two fixes.

## Glass Reach checkpoint: Furnace Drift and Silt Archive

Furnace Drift and Silt Archive are cleared, with 17 recovered operations and Lantern Lock next. See the [route notes](run-02-replay-furnace-silt.md) and [evidence manifest](run-02-furnace-silt-evidence.json) for the routes, the receiver workaround and 30 screenshots. The research-log copy now identifies cumulative research, rather than implying that a part from a previous dive was recovered again. Source commit be541eed50526beade45f3e1b8dbcff7291f70c6; not in the played build.

## Glass Reach departure checkpoint

The service choice physically opened the central cut in Lantern Lock and carried forward into Last Boat Out. The game recorded one boat out. The chapter departure shows Shelf / Concealed / Service and 19 credits, with Hammerwake available as the current-branch continuation. There is no final ending yet. See the [route notes](run-02-replay-lantern-boat.md) and [evidence manifest](run-02-lantern-boat-evidence.json).

Source-only follow-up at ecf58e43d630d7db86dd8acd616aef29319ed4e3 makes the existing current-branch choice primary while leaving Prism Grave available and Resume Dive first when a dive is in progress. Not rebuilt or played.

Source-only camera copy at cd0a93c63cd7ed1ac68bfc2e7002aa5d7fc6df1f distinguishes the before-shot preview from an actual exposure. No change to film, noise, or capture rules. The fresh browser initially could not open the profile because the original browser still held it; the original board still showed all 19 credits. Play resumed in the original browser, without a restore or a new game.

Source-only Web profile export at 5e05d557559f0fba0e5cdd6c1621859ea03c295f keeps the existing validated local file and requests a browser download. The played build saved only to browser-managed storage, with no ordinary download observed. The new code reports a request rather than guaranteeing it completed, and was not rebuilt or tested in the browser.

## Iron Choir checkpoint

In Hammerwake, Quietus opened Lock A before releasing the freight sled, then witnessed its arrival. Pressure Stair required three local locks at different depths, followed by a return to Middle for recovery. The same campaign shows 21 recovered operations and continues to Choir Cut. No final ending yet. See the [route notes](run-02-replay-hammerwake-stair.md) and [44-capture evidence manifest](run-02-hammerwake-stair-evidence.json).

**Source-only follow-up (not rebuilt or runtime-tested):** [Pressure Stair captures 1197 and 1215](run-02-replay-hammerwake-stair.md) show range without a bearing and a misleading SETTLING label at the wrong depth. The patch distinguishes the required band, a depth change in progress, range, and motion. Lock bearings use only already visible chart sites. The work gates, distances, and gameplay are unchanged. Original patch: 676e7c02456532651c527f9b1092c0bbd338dcce; published equivalent: f9d356df557be7ba5d70a6ba37205488e25dcf56.

## Iron Choir departure

In Choir Cut, Quietus seated the ballast at BYPASS, which kept the western service route open in Last Shift. The east voyage delivered the sled but Quietus ran out of air. The west retry recovered both at full hull. The same campaign shows 23 recovered and continues to Final Survey. No final ending yet. See the [route notes](run-02-replay-choir-last-shift.md) and [33-capture evidence manifest](run-02-choir-last-shift-evidence.json).

**Source-only follow-up (not rebuilt or runtime-tested):** [Choir Cut captures 1288 and 1293](run-02-replay-choir-last-shift.md) distinguish the socket where the ballast was seated from the recovery mouth where Quietus left. The patch reports placement, saved campaign commitment, and extraction separately; no mechanics or saved fields changed. Original patch: 4c937aca8e0ef8e92a648dbc760db9e187349cb2; published equivalent: 3ee0ecb49d92d40cfd21f9e58d19ff8eb64d736f.


## Calder Trench checkpoint

The same Standard campaign has 27 recovered operations. Both Final Surveys, Calder Shut-In and The Human Gallery are complete. Beneath the Well was not credited: the first dive was lost and the cloud connection dropped during the retry. Files were recovered, but no browser state or final ending was verified after that disconnect. The verified save backup remains private. See the [route notes](run-02-replay-calder-well.md) and [13-capture public manifest](run-02-calder-well-evidence.json).


## Campaign ending: MARKED

Beneath the Well recovered at 05:46 with 86% hull and both drones aboard. END OF LINE recorded MARKED on the Shelf / Concealed / Service / Bypass route. The native credits played and the archive verified 28 recoveries. The playthrough stopped there. See the [ending report](run-02-marked-ending.md) and [21-capture evidence index](run-02-marked-ending-evidence.json).

The 28-recovery hard save was verified in-game in the original cloud profile. The last verified private backup outside that profile is still the 27-recovery checkpoint. The ending evidence does not contain save data.
