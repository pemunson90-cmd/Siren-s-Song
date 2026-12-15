extends Control
# Revert display: remove MissionHUD hint installation/refresh; retain Text and
# hints_seen validation, shared pricing hints and tests. No one-line off flag.
# One-verb-at-a-time prompts and first-use tips. Each appears once per campaign, at the
# moment it matters. A prompt never blocks or auto-advances play; GOT IT only hides it. The one
# exceptions are the first lock and heard-investigation warnings, which each pause once.
# WP-51 rules (this file is the one queue): one card at a time, in one fixed place while it is up. While a warning
# shows (lock card or first notice) only the tip that explains it may show; any other tip waits, hidden, and comes
# back only if its moment is still open (_moment_open), otherwise it is dropped. The card owns every tap on it and
# within one touch height of GOT IT (blocks()), so a tap near it never reaches the chart.
const Text = preload("res://src/campaign/onboarding_text.gd")
const Words = preload("res://src/presentation/hud_words.gd")
const Bay = preload("res://src/simulation/drone_bay/drone_bay.gd")
const WARNING_TIPS := ["warning", "sweep"]
const BalanceToggles = preload("res://src/simulation/balance_toggles.gd") # Pat, 11 Dec 2026, 1:45 PM ET ("Do all 3 here", loose ends item 1)
const SWEEP := [preload("res://src/simulation/sweeper_senses.gd").WARNING]
const PricedHints = preload("res://src/presentation/photo_pricing/photo_pricing_hints.gd")
const ThreatRead = preload("res://src/presentation/threat_read/threat_read.gd")
const FieldTools =preload("res://src/equipment/field_tools.gd")
var host
var panel: PanelContainer
var label: Label
var dismiss_button: Button
var current := ""
var extra_line := ""
var joined: Array = []  # warning tips that arrived while another warning card was up; they share its card
# Read-only first-use observations; no simulation, session or new save fields.
# Revert 067 by removing these observations/menu tip and the first_* text rows.
var observed_mission: Dictionary = {}
var observed_counts: Dictionary = {}
var pending_first_use: Dictionary = {}  # id -> sim time its moment was last seen; dropped after Text.FIRST_USE_MOMENT
var drones_aboard_at_start := false
var parked := false  # the showing tip is hidden for a warning and waits for its moment to be checked
var placed_top := -1.0  # the card's one place while it is up (set at its first refresh)
# WP-115: the zone the card sits in (top left, bottom left, top right, bottom right in that order) while it is up (NO_SPOT = not placed yet) and when the last card closed (tips never chain).
const UiStyle = preload("res://src/presentation/ui_style.gd")
const NO_SPOT := Vector2(-1.0, -1.0)
const CONTROL_TIPS := ["pause"]  # WP-158: tips that explain a control; they seat beside it
var placed_at := NO_SPOT
var last_closed_ms := -1
var touch := 0.0
var menu_dismiss: Button
func setup(owner) -> void:
	host = owner; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new(); panel.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(panel)
	var style := StyleBoxFlat.new(); style.bg_color = Color(.018, .055, .075, .95); style.border_color = Color("e9cb8c"); style.set_border_width_all(1); style.set_corner_radius_all(6)
	style.content_margin_left = 14; style.content_margin_right = 14; style.content_margin_top = 10; style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); panel.add_child(row)
	label = Label.new(); label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; label.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(label)
	dismiss_button = Button.new(); dismiss_button.text = "GOT IT"; dismiss_button.focus_mode = Control.FOCUS_NONE
	dismiss_button.pressed.connect(dismiss, CONNECT_DEFERRED); dismiss_button.set_meta("action", "hint_dismiss"); dismiss_button.set_meta("ui_action", "hint_dismiss"); row.add_child(dismiss_button)
	panel.hide()
func _process(_delta: float) -> void:
	# The HUD is hidden in menus, but this component still observes the existing
	# screen and recovered-material state. Menu controls own layout and touch.
	if host == null or host.screen not in ["research", "economy"] or seen("first_research"): return
	if host.expedition.get("research", {}).get("materials", []).is_empty(): return
	var box = host.panel_box
	var first: int = mini(1, box.get_child_count())
	var tip = host._menu_text(Text.hint_text("first_research"), 15)
	box.move_child(tip, first)
	var got_it = host._button(box, "GOT IT", func():
		if is_instance_valid(tip): tip.queue_free()
		if is_instance_valid(menu_dismiss): menu_dismiss.queue_free(), "hint_dismiss")
	menu_dismiss = got_it
	box.move_child(got_it, first + 1)
	host.hints_seen.append("first_research")
func _observe_first_use() -> void:
	var sim = host.sim
	if not is_same(observed_mission, sim.mission):
		observed_mission = sim.mission
		observed_counts = sim.mission.get("field_tools", {}).get("counts", {}).duplicate()
		pending_first_use.clear()
		drones_aboard_at_start = sim.units.size() > 1 and sim.units.slice(1).all(func(u): return Bay.aboard(u))
	if sim.units.any(func(u): return not u.get("transition", {}).is_empty()):
		_queue_first_use("first_depth")
	if sim.sonar.get("listening_until", []).any(func(until): return until > sim.elapsed):
		_queue_first_use("first_emit")
	var counts: Dictionary = sim.mission.get("field_tools", {}).get("counts", {})
	for id in FieldTools.field_ids():
		if counts.has(id) and observed_counts.has(id) and counts[id] < observed_counts[id]:
			_queue_first_use("first_field_tool")
	observed_counts = counts.duplicate()
func _queue_first_use(id: String) -> void:
	if not seen(id): pending_first_use[id] = host.sim.elapsed
func seen(id: String) -> bool:
	return id in host.hints_seen
func show_hint(id: String) -> void:
	# A tip that was parked for a warning and is replaced by the warning's own tip is not lost: it may return.
	if parked and not current.is_empty() and current != id: host.hints_seen.erase(current)
	current = id; extra_line = ""; joined.clear(); parked = false; placed_top = -1.0; placed_at = NO_SPOT
	if not seen(id):
		host.hints_seen.append(id)  # saved with the next ordinary archive write
func dismiss() -> void:
	# WP-115: a card that was showing starts the gap before the next one (a second card never lands on the same tap).
	if not current.is_empty() and not parked: last_closed_ms = UiStyle.now_ms()
	current = ""; joined.clear(); parked = false; placed_top = -1.0; placed_at = NO_SPOT; panel.hide()
# WP-115: whether the card may be placed at rect: inside the area and clear of every rectangle in avoid.
func _clear(rect: Rect2, area: Rect2, avoid: Array) -> bool:
	return area.encloses(rect) and not avoid.any(func(r): return r.grow(UiStyle.TIP_AVOID_GROW).intersects(rect))
# The card and one touch height round GOT IT belong to the card: a tap there never reaches the chart.
func zones() -> Array:
	return [panel.get_global_rect(), dismiss_button.get_global_rect().grow(touch)]
func blocks(point: Vector2) -> bool:
	return panel.visible and zones().any(func(zone): return zone.has_point(point))
# Whether another control (a global rectangle) sits in the card's tap area, where the card would take its taps.
func overlaps(rect: Rect2) -> bool:
	return panel.visible and zones().any(func(zone): return zone.intersects(rect))
# The drone tip's moment: every drone is still aboard (or, in a dive that starts them in the water, none has a route
# or is lost). Once a drone is deployed, ordered or lost the advice is over.
func _drone_moment() -> bool:
	for id in range(1, host.sim.units.size()):
		var u = host.sim.units[id]
		if Bay.lost(u) or not u.route.is_empty() or (drones_aboard_at_start and not Bay.aboard(u)): return false
	return true
# Whether a parked tip's reason to show is still true; if not it is dropped, never shown late.
func _moment_open(id: String) -> bool:
	var sim = host.sim
	match id:
		"ping": return sim.ping_time <= 0.0 and sim.elapsed < Text.PAUSE_MOMENT  # Pat, 10 Dec 2026 ("Yes to all", side by side item 3)
		"move": return not sim.units.any(func(u): return not u.route.is_empty())
		"pause": return sim.elapsed < Text.PAUSE_MOMENT
		"drone": return _drone_moment()
		"noise": return sim.selected == 0 and sim.motion_radius(0) > Text.NOISE_RADIUS
	return id.begins_with("priced_") and not PricedHints.stale(sim, id)
func _sweep_cue() -> String:
	var sim = host.sim
	for row in sim.Sonar.feedback(sim, sim.selected).rows:
		if sim.elapsed - row.time > 1.2 or row.classification not in SWEEP: continue
		var bearing := fposmod(rad_to_deg(atan2(row.direction.x, -row.direction.y)), 360.)
		return "Now: %03d degrees, heard %.1fs ago." % [roundi(bearing) % 360, sim.elapsed - row.time]
	return ""
# Read only fresh receiver-earned contacts; a lock on any living own craft matters.
func _warning_now() -> bool:
	var sim = host.sim
	for id in sim.contacts:
		var c = sim.contacts[id]; var target = int(c.get("target", -1))
		var age = sim.elapsed - float(c.time)
		if age < 0 or age >= .3 or target < 0 or target >= sim.units.size(): continue
		if c.get("recipient_target", false) or not sim.units[target].alive: continue
		if c.get("mode", "") not in ["LOCKING", "BEAM"] or c.get("lock", 0) <= 0: continue
		if sim.Depth.sight(sim, c, sim.units[target]): return true
	return false
func _wanted(warning: bool = false) -> String:
	var sim = host.sim; var op: int = sim.mission.get("id", -1)
	if not sim.outcome.is_empty(): return ""
	_observe_first_use()
	if not seen("warning") and Text.applies("warning", op) and _warning_now(): return "warning"
	var cue := _sweep_cue()
	if not cue.is_empty() and not seen("sweep") and Text.applies("sweep", op): extra_line = cue; return "sweep"
	# A first-use tip whose moment has passed is dropped, never shown late.
	for id in pending_first_use.keys():
		if sim.elapsed - float(pending_first_use[id]) > Text.FIRST_USE_MOMENT or sim.elapsed < float(pending_first_use[id]): pending_first_use.erase(id)
	# While a warning shows, no tip but the one that explains it.
	if warning: return ""
	for id in pending_first_use:
		if not seen(id) and Text.applies(id, op): return id
	if op > Text.MAX_OPERATION: return ""
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 3): op 01 teaches PING SONAR before anything else.
	if not seen("ping") and Text.applies("ping", op) and _moment_open("ping"): return "ping"
	if not seen("noise") and Text.applies("noise", op) and _moment_open("noise"): return "noise"
	var any_route: bool = sim.units.any(func(u): return not u.route.is_empty())
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 3): after the ping card the route card keeps its moment through the opening seconds.
	var opening: bool = sim.elapsed < 1.0 or (seen("ping") and sim.elapsed < Text.PAUSE_MOMENT)
	if not seen("move") and Text.applies("move", op) and opening and not any_route: return "move"
	if not seen("pause") and Text.applies("pause", op) and not sim.paused and sim.elapsed > 0.5 and _moment_open("pause"): return "pause"
	if not seen("drone") and Text.applies("drone", op) and seen("move") and seen("pause") and sim.elapsed > 4.0 and _drone_moment() and not sim.paused: return "drone"
	return PricedHints.wanted(sim, op, seen)
# WP-106: a tip's text with its "time is stopped" sentence removed (or reworded) once time runs.
const INNER_TIPS={
 "ping":"Ping shows nearby rock and Sirens, but they can hear it.",
 "move":"Select a craft in the dock, then tap open water to set its route.",
 "pause":"Tap Pause to plan or inspect without advancing time.",
 "drone":"Send a drone ahead to scout.",
 "sweep":"Put rock between your craft and the searching Siren.",
 "warning":"Break line of sight before the lock timer ends.",
 "noise":"Use Silent to move more quietly.",
 "first_depth":"Your craft stops and is exposed at both depths while crossing.",
 "first_emit":"Quietus pings for free, but drones use battery.",
 "first_research":"Recovered material unlocks research.",
 "first_field_tool":"Hold a tool to see what it does."
}
func _live_text(id: String, stopped: bool) -> String:
	if host.mission_hud.inner_layout() and INNER_TIPS.has(id):return INNER_TIPS[id]
	var text: String = Text.hint_text(id)
	var swap: Array = Words.TEXT.hint_run_swaps.get(id, [])
	if not stopped and not swap.is_empty(): text = text.replace(swap[0], swap[1])
	# WP-131: a tip never tells the player to do what is already done (GO SILENT while silent) or to use rock that is not near.
	var sim = host.sim
	if id in WARNING_TIPS and not sim.units.is_empty():
		if sim.units[0].get("silent", false):
			for pair in Words.TEXT.hint_silent_swaps: text = text.replace(pair[0], pair[1])
		elif BalanceToggles.no_lock_silent():
			for pair in Words.TEXT.hint_no_lock_silent_swaps: text = text.replace(pair[0], pair[1])
		var rock: Dictionary = ThreatRead.nearest_rock(sim, 0)
		if rock.is_empty() or float(rock.gap) > ThreatRead.Table.ROCK_NEAR:
			for pair in Words.TEXT.hint_no_rock_swaps: text = text.replace(pair[0], pair[1])
	return text
# WP-164: set the card to a width and give its text the height that width needs, measured from the font. A wrapped Label
# reports its height one layout pass late, so a card measured right after a width change (WP-158's narrowing) read as
# screen-tall, found no seat and was hidden.
func _seat_width(card_width: float, h: float, font: int) -> void:
	var text_width: float = maxf(1, card_width - 40 - h * 1.4)
	label.custom_minimum_size.x = text_width; label.size.x = text_width
	label.custom_minimum_size.y = ceilf(label.get_theme_font("font").get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, text_width, font, -1, TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y)
	panel.custom_minimum_size = Vector2(card_width, 0); panel.reset_size()
# avoid: rectangles (this control's coordinates) the card must stay off: the craft, their labels, the Hunt chip.
# bottom: the lowest y the card may reach (the top of the status strip); -1 = the bottom of bounds.
func refresh(bounds: Vector2, h: float, font: int, top: float, avoid: Array = [], bottom: float = -1.0, strict_column:bool=false) -> void:
	var sim = host.sim
	if host.screen != "mission":
		panel.hide(); return
	touch = h
	# A step the player has already taken, or a moment that has passed, retires its own prompt.
	if current == "move" and sim.units.any(func(u): return not u.route.is_empty()): dismiss()
	if current == "ping" and sim.ping_time > 0.0: dismiss()  # Pat, 10 Dec 2026 ("Yes to all", side by side item 3): a ping sent retires its card
	if current == "drone" and not _drone_moment(): dismiss()
	if current.begins_with("priced_") and PricedHints.stale(sim, current): dismiss()
	var warning: bool = host.ocean.warning_showing()
	if not warning and parked:
		parked = false
		if not _moment_open(current): dismiss()
	var wanted := _wanted(warning)
	# WP-115: no second tip card until TIP_GAP_MS after the last one closed; a warning's own tip never waits.
	if current.is_empty() and wanted not in WARNING_TIPS and last_closed_ms >= 0 and UiStyle.now_ms() - last_closed_ms < UiStyle.TIP_GAP_MS: wanted = ""
	if warning and not current.is_empty() and current not in WARNING_TIPS and wanted not in WARNING_TIPS:
		parked = true; panel.hide(); return
	var busy: bool = host.advanced_orders or host.decoy_armed or host.knock_armed
	if busy and wanted not in WARNING_TIPS and current not in WARNING_TIPS:
		panel.hide(); return
	if not wanted.is_empty() and wanted != current and current in WARNING_TIPS and wanted in WARNING_TIPS:
		# WP-94: a second warning in the same stopped moment shares the card that is up: one card, one GOT IT.
		if not seen(wanted): host.hints_seen.append(wanted)
		if wanted not in joined: joined.append(wanted)
	elif not wanted.is_empty() and wanted != current and (current.is_empty() or wanted in WARNING_TIPS):
		show_hint(wanted)
		if wanted in WARNING_TIPS:
			# Independent saved acknowledgements; GOT IT never resumes time. A dive already stopped (by a lock or
			# another trial-rule pause) is left as it is: no second pause, no second refresh.
			if not sim.paused:
				sim.paused = true; host.call_deferred("_refresh")
	if current == "sweep" and extra_line.is_empty(): extra_line = _sweep_cue()
	if current.is_empty():
		panel.hide(); return
	# Give wrapped text its actual width before container minimum-size measurement.
	# Otherwise the first frame can retain a one-character-wide, screen-tall card.
	var width := minf(bounds.x - 24, 620.0)
	label.custom_minimum_size.x = maxf(1, width - 40 - h * 1.4)
	label.size.x = label.custom_minimum_size.x
	# WP-106: the card's text follows the dive. "Time is stopped" sentences and the footer show only while time is stopped,
	# and the "Now: ... heard Ns ago" line is the cue of this moment, never one read earlier (critic 58: stale after RUN).
	if current == "sweep" or "sweep" in joined: extra_line = _sweep_cue()
	var body: String = _live_text(current, sim.paused)
	for id in joined: body += "\n" + _live_text(id, sim.paused)
	if not extra_line.is_empty(): body += "\n" + extra_line
	if host.mission_hud.inner_layout():
		body=preload("res://src/presentation/public_copy.gd").short_hud(body)
	elif sim.paused: body += "\n" + Words.TEXT.hint_stopped
	label.text = body
	label.add_theme_font_size_override("font_size", font); dismiss_button.add_theme_font_size_override("font_size", font)
	dismiss_button.custom_minimum_size = Vector2(h * 1.4, h)
	_seat_width(width, h, font)
	# The card keeps its place while it is up, but never above the floor under the pause and FLEET plates: a plate
	# that grows after the card was first placed (its wording or text size changed) would otherwise sit under the
	# card's tap area and lose its taps.
	placed_top = maxf(placed_top, top)
	# WP-115: the card sits in a zone clear of the craft and their labels: top left, else top right, else bottom left,
	# else bottom right. It keeps its zone while that stays clear; with no clear zone it takes the first (as before).
	var area := Rect2(Vector2.ZERO, bounds)
	var low: float = (bottom if bottom > 0.0 else bounds.y) - panel.size.y - 12.0
	var right_x: float = bounds.x - panel.size.x - 12.0
	# Left zones first: the Hunt chip's own seats start at the top right, so the card seldom takes the chip's place.
	var spots := [Vector2(12, placed_top), Vector2(12, low), Vector2(right_x, placed_top), Vector2(right_x, low)]
	if placed_at == NO_SPOT or not _clear(Rect2(placed_at, panel.size), area, avoid):
		placed_at = spots[0]
		for spot in spots:
			if _clear(Rect2(spot, panel.size), area, avoid): placed_at = spot; break
	# WP-158: a tip that explains a control sits next to it. When the full-width card finds no clear seat under the pause
	# plate (the top left), it narrows (taller, more lines) until it fits there, rather than going to a far corner.
	if current in CONTROL_TIPS and placed_at != spots[0]:
		for narrow in [520.0, 440.0, 360.0]:
			if narrow >= width: continue
			_seat_width(narrow, h, font)
			if _clear(Rect2(spots[0], panel.size), area, avoid): placed_at = spots[0]; break
		if placed_at != spots[0]:
			_seat_width(width, h, font)
	if strict_column:
		# Do not accept the default overlaid seat when the constrained column is full.
		var chart:=Rect2(12.,placed_top,maxf(0.,bounds.x-24.),maxf(0.,bottom-placed_top-12.))
		var seat:=preload("res://src/presentation/chart_label_layout.gd").seat(placed_at,panel.size,chart,avoid)
		if not seat.has_area():panel.hide();return
		placed_at=seat.position
	panel.position = placed_at; panel.show(); move_to_front()
