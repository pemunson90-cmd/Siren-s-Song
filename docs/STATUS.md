# Status

The one live status file. Keep it short. Update it in the change that alters the base, the active work, the top weaknesses, the blockers or the next action. History is in git and in [CHANGELOG.md](../CHANGELOG.md).

Updated: 2026-12-15

## Current integrated base

- `claude/integration` at `cabd5bd5` (2026-11-01). It holds items 126 to 148 and the stable-board package; a debug package of `6182568d` was built for Pat on 2026-11-01 (workflow run 41379272814).
- `main` at `f5b66a19`. `gauntlet/production` frozen at `26e09906`.

## Active work

- 2026-12-15 (Claude, Pat's 14 Dec 10:16 PM ET "All four"): the Dec 10 review's Part 2 A and B items are all in `main` now. This pass added the last three: Siren path searches skip water they can't reach (same routes, no flood search), the sea floor loads from a baked picture of the same pixels, and `build.sh android-release` makes a release-mode package. The default APK stays a debug build until Pat says otherwise.
- 2026-12-15 (Claude, on Pat's 14 Dec 9:17 PM ET ruling): Codex's Fold 7 screen work, Gemini's balance changes and Lilith Dot's playthrough fixes are on `claude/sirens-playtest-fold7-20261215`, with every difference behind Settings > BALANCE TESTS (see [MODULES](MODULES.md) "Playtest and Fold 7 toggles"). All off and ORIGINAL is main's game. Next: Pat plays the toggles and picks.
- Chartered overhaul run `overhaul-20261111` on branch `fable/overhaul-20261111`, in phase 9, paused on 15 November at `8210bdc4` and later docs. Done: `.fable/PROGRESS.md`; open problems: `.fable/ISSUES.md`; next steps (started by `/siren-s-start-opus`): `.fable/HANDOFF.md`. Debug APK of `8210bdc4` built locally and signed with the pinned development key.
- Parked: item 134, route flow (superseded by the release controls of item 127; reopen only if a critic finds route stops again).

## Top weaknesses

From `.fable/UX_AUDIT.md` (interface and looks), `.fable/CODE_AUDIT.md` (code) and `.fable/COLD_REVIEW_6.md` (whole game). What is still open, most costly first:

1. Long waits on the way home: route legs are about 450 m and Quietus is slow when silent; all three fifth-round critics spent much of a return leg waiting. A 2x speed button while no Siren hunts is proposed to Pat (his travel rules); critics of the eighth round still spent 35 to 45% of a dive waiting.
2. Photo payoff still favors distance and tools over photo quality (waits for Pat's playtest and the pay retune he approved).
3. Late-operation variety and the branching route graph.
4. Three play questions raised by Pat's own rules (tender door with quiet drones, the scout-ahead opening, operations 17 and 30 on discovered charts).
5. Code: `main.gd` still holds the state its helper modules reach into; drone state is read straight from `alive` in about 30 places.
6. Sound has never been assessed; phone feel can only be judged by Pat.

Fixed this week and no longer on the list: the hub as a wall of look-alike buttons, a tap on a Siren setting a route onto it, colliding chart labels, jargon on the route and wheel screens, mixed back labels, engineering notes in the credits, no visible drone deploy or recall, the dialog covering the craft, unconfirmed run endings, the lost screen hiding photographs, look-alike buttons, pause and life support not reading as controls, stale status lines.

## Blockers

- GitHub Actions: the monthly allowance is spent (12 November 2026). No workflow run, package build included, until Pat asks for one. Testing is local.
- The nightly workflow cannot run until `nightly-integration.yml` is on `main` (next promotion, Pat's call).
- Physical phone acceptance is Pat's.

## Waiting on Pat

Nothing blocks the work. For his play, when he gets to it: the items under "Open for Pat" in `.fable/PHASE9.md`, N-1 to N-7 in `.fable/FINAL_REPORT.md` section 9, and the older open questions in [QUESTIONS_FOR_PAT.md](QUESTIONS_FOR_PAT.md) (items 3 and 8).

## Next action

Resume the run with `/siren-s-start-opus`: it executes `.fable/HANDOFF.md` (sweep 12, a locally built phone APK for Pat, root's looks, a fun-first tenth critic round with the play API, then the route-tap rework and the rest of the queue). The biggest open weaknesses now need Pat's rulings (travel pace, Sentinel fairness, collision speed, film cost): see "Open for Pat" in `.fable/PHASE9.md`.

Testing rule (Pat, 2026-12-04 and 2026-12-09): one check, run before a deliverable: the launch and same-build back-out-and-resume check in [TESTING.md](TESTING.md). No save tests unless Pat asks. Every other test is archived in `_scrap-20261212/` (reasons in `_scrap-20261212/WHY.md`). No GitHub Actions run without Pat asking for it; every push carries `[skip ci]`.
