# Control taps that become waypoints

Dec 14, 2026. Follow-up to the [design retrospective](design-retrospective.md). This branch stays unmerged.

## What we could establish

- Sorley's Trawler (38): capture 829 shows FOLD at x986–1074, y68–110. In 830, the photo has completed, optics is gone, and no route is visible. In 831 a new plotted line ends near x1027, y88, in the old FOLD rectangle. Those image receipts do not show the events between frames.
- Beneath the Well (35): 1683 shows one point and UNDO at roughly x245–414, y824–871. Capture 1684 shows two points with optics still open. The second endpoint becomes visible when the chart shifts in 1686; translated back into the former framing it lands around x330/y849. Route Program confirms two STOPs in 1687 and no points after explicit deletion in 1688. The 1683/1684 receipt gap exceeds the ten-second UNDO window. It permits expiry or a later press but does not establish when the actual press happened. No change to ALL STOP, which deliberately keeps the route.
- The exact retained Web artifact was matched to the earlier SHA-256 receipt. The cloud browser could not open a new disposable origin for that build (connection refused). No new Web input was sent. We did not use the original campaign profile. The historical clicks were browser pointer clicks, not handset touches.

## Reproduction and change

The equivalent input code was traced on the branch. In a fresh, paused real Main scene through Godot's native viewport input, a press **while** UNDO was present was already safe if it expired before release. A *new click* immediately after the expiry could add a second point. An analogous new click immediately after FOLD went away could author a chart order or confirmation marker. Deliberate chart taps still added a single point. This establishes a specific reproducible failure mode, not the exact chronology of the two historical clicks.

The former hit rectangle of UNDO or FOLD/OPEN now remains protected against **new chart presses** for the existing 300 ms close grace. This applies to only the vacated control seat, not the old camera panel or chart. Active controls retain priority. The expired control does not fire; the tap simply cannot be mistaken for a route. No change to camera framing, ordinary chart gesture thresholds, route execution, saves, encounters, or story. Once the grace ends, the spot may be used normally if it is water. This does not protect clicks on arbitrarily old screenshots.

### Focused evidence

Real Main at a 1092 × 984 window, isolated user data, mission paused; Godot 4.7.2 native headless, not the older 4.6.3 Web runtime or a physical Fold. The fixture sends actual Viewport button presses, not direct route commands for the checked events. Seeding a route and changing view availability are fixture setup only.

| Check | Original source at cc81f69 | Patched source |
| --- | --- | --- |
| Stable UNDO restores the prior route | Pass | Pass |
| Press live UNDO, expire before release | No waypoint | No waypoint |
| Click vacated UNDO seat immediately | Fail: one point became two | No point |
| Click fresh unobstructed water | Exactly one new point | Exactly one new point |
| Press live FOLD, hide optics before release | No waypoint | No waypoint |
| Click vacated FOLD seat immediately | Fail: chart order or marker | No order or marker |

Run only the focused probe in a disposable profile, after project import if needed:

```sh
iso=$(mktemp -d)
XDG_DATA_HOME="$iso/data" XDG_CONFIG_HOME="$iso/config" XDG_CACHE_HOME="$iso/cache" \
  godot --headless --path game --script res://tests/dot_input_route_probe.gd
```

No full campaign replay, APK, CI or physical-device validation. Before promotion, reproduce these two transitions in a reachable Web or Fold build to check actual presentation timing and touch behavior.
