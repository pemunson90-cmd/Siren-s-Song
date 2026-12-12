# Builder conventions

- New simulation features own one module with static applies, tick, valid and command seams.
- Document the integration seam and how to revert the feature in its module header.
- Keep feature tick hooks narrow; register save checks in persistence/save_checks.gd.
- Save-check phases preserve existing shape guards and short-circuit order.
- Keep new orders in their family under simulation/orders, registered in the order table.
- Add operations through operation_catalog and a <region>_operations.gd factory.
- Keep tunable numbers in simulation/tuning.gd or the feature's data table.
- Keep save fields in the feature dictionary; validate them in the owning module.
- Preserve optional fields and compatible versions; bump VERSION only for shape changes.
- Never add simulation-data checks to save_store.gd.
- Keep presentation in the feature's own view module with a narrow documented seam.
- Do not add tests unless Pat asks (Pat, 2026-12-04 and 2026-12-09). The one kept check is in docs/TESTING.md; archived tests and why are in `_scrap-20261212/WHY.md`.
- Prefer lines under 140 characters. Do not rename existing files during extractions.
- Android touch and Back are primary; keyboard is fallback. Preserve 48 dp targets.

- Presentation flow extractions retain Main's existing entry signatures and
  host-bound callbacks as forwarders; state ownership and deferred order stay.
- Prove moved bodies, rules, numbers and text unchanged, then match core and
  named UI counts. Each ARCH2 extraction has its own reviewed PR and CI.
- Incremental presentation registration lives in presentation/feature_views.gd.
  Migrated views expose applies(sim), build_panel(hud) and draw(view). The panel
  seam refreshes existing controls; setup, input and Node lifetimes stay owned
  by their existing hosts. Keep applicability checks free of state changes.
- Preserve each original refresh/draw position and the separate ordered HUD,
  ground and world lists. A small adapter implements the same contract when an
  existing feature draws in more than one layer. Preserve every original layer
  slot. Only registered views use this seam; migrate one feature per PR.
- If a view also owns a Control screen, keep that Node class and its lifecycle
  unchanged; a small RefCounted adapter supplies the shared contract. Keep
  ordered segments separate while intervening legacy calls are still present.
- For a craft-local draw pass, use a private synchronous context containing the
  existing canvas, simulation reference and unit index. Keep the caller's exact
  transform slot and restore behavior; the context owns no gameplay state.
- Use separate ordered lists at existing panel/draw phases when intervening
  host composition must retain its position. Keep shared summary/navigation
  composition and its local variables in the host; do not cross unrelated writes.
- Applicability must preserve existing inactive-feature resets and hiding.
  Use non-null applicability with the original internal guards when needed.
- This contract covers existing mission feature panels and rendering seams.
  Existing setup, input, picking and shared query/text composition remain owned
  by their hosts. Framework terrain/course primitives and unrelated hosts stay
  outside this feature registration scope.
