extends Control
# Title, settings and credits. Sits above the existing campaign menu; dismissing
# it hands control to the original boot path untouched. Layout is a single
# centered column in a scroll view, so it holds at Fold7 cover (tall, narrow)
# and inner (near square) aspect ratios without shrinking text or targets.
const SaveStore = preload("res://src/persistence/save_store.gd")
const SettingsStore = preload("res://src/persistence/settings_store.gd")
const FrontendSettings = preload("res://src/presentation/frontend/frontend_settings.gd")
const CreditsText = preload("res://src/presentation/frontend/credits_text.gd")
const Soundscape = preload("res://src/audio/soundscape.gd")
const Depth = preload("res://src/presentation/frontend/settings_depth.gd")
const ReachTable=preload("res://src/presentation/frontend/menu_reach_table.gd")
const UiStyle=preload("res://src/presentation/ui_style.gd")
const TITLE_ART=preload("res://assets/title/splash.svg")
const TitleBackdrop=preload("res://src/presentation/frontend/title_backdrop.gd")
const PrepColumns=preload("res://src/presentation/prep_columns.gd")
const Metrics=preload("res://src/presentation/layout_metrics.gd")
enum Profile { NONE, OK, RECOVERED, UNREADABLE }
var profile_picker = preload("res://src/persistence/profiles/profile_picker.gd").new()
var host: Control
var settings_store := SettingsStore.new()
var values: Dictionary = {}
var profile := Profile.NONE
var profile_message := ""
var column: VBoxContainer
var scroll: ScrollContainer
var screen := "title"
var save_timer: Timer
var drift := 0.0
var title_label: Label
var title_backdrop: Control
# MENU REACH contexts share this settings builder and its single values store.
# Embedded settings keep Operations' sticky Back and archive warning region.
var embedded_settings=false
var operations_entry=""
var settings_dirty=false
# WP-62: a screen that shows a list beside details asks for two columns (_split, _grid) when the screen is wide
# enough (PrepColumns.wide, the test the Fittings screen uses). `again` redraws it if a resize changes the answer.
var wide_built=false
var rebuild:Callable
var relayout_pending=false
# WP-132: on a tall, near-square screen the settings page spreads over the height (taller rows, more air between them)
# instead of sitting in the top half; 1.0 everywhere else.
var row_scale:=1.0
func setup_settings(main:Control)->void:
	host=main;embedded_settings=true;name="Frontend"
	settings_store.path=host.settings_path;values=FrontendSettings.current.duplicate(true)
	settings_store.load_settings() # Read warning provenance without replacing live choices.
	FrontendSettings.apply(values,host)
	profile=Profile.NONE if host._campaign_pristine() else Profile.OK
	column=host.panel_box;scroll=host.scroll
	save_timer=Timer.new();save_timer.one_shot=true;save_timer.wait_time=ReachTable.SAVE_DEBOUNCE;add_child(save_timer);save_timer.timeout.connect(_persist)
	_watch_focus()
	_settings_screen()
# Classifies the campaign archive without modifying it.
static func inspect_profile(store_path: String) -> Dictionary:
	var probe := SaveStore.new()
	probe.path = store_path
	var data := probe.load_game()
	var exists := FileAccess.file_exists(store_path) or FileAccess.file_exists(store_path + ".bak")
	if not data.is_empty():
		if probe.warning.is_empty(): return {"state": Profile.OK, "message": ""}
		return {"state": Profile.RECOVERED, "message": probe.warning}
	if exists:
		return {"state": Profile.UNREADABLE, "message": "Your saved campaign could not be read. It may be damaged or from an incompatible version. The original files are untouched. Starting a new campaign copies them aside first, so nothing is lost."}
	return {"state": Profile.NONE, "message": ""}
# Copies unreadable archive files aside; returns the copies made.
static func preserve_unreadable(store_path: String, stamp: int) -> Array:
	var kept := []
	for suffix in ["", ".bak"]:
		var source: String = store_path + suffix
		if not FileAccess.file_exists(source): continue
		var target: String = "%s.incompatible-%d%s" % [store_path, stamp, suffix]
		if DirAccess.copy_absolute(source, target) == OK: kept.append(target)
	return kept
func setup(main: Control, use_live_values:=false) -> bool:
	host = main
	profile_picker.setup(self)
	var saved=settings_store.load_settings()
	values = FrontendSettings.current.duplicate(true) if use_live_values else saved
	FrontendSettings.apply(values, host)
	var info := inspect_profile(host.store.path)
	profile = info.state; profile_message = info.message
	name = "Frontend"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new(); backdrop.color = Color("04101a"); backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(backdrop)
	title_backdrop = TitleBackdrop.new(); add_child(title_backdrop) # C4: the dive's own chart look behind the title
	scroll =ScrollContainer.new(); scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; add_child(scroll)
	var margin := MarginContainer.new(); margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 32)
	scroll.add_child(margin)
	column = VBoxContainer.new(); column.add_theme_constant_override("separation", 14); column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; margin.add_child(column)
	save_timer = Timer.new(); save_timer.one_shot = true; save_timer.wait_time = ReachTable.SAVE_DEBOUNCE; add_child(save_timer); save_timer.timeout.connect(_persist)
	resized.connect(_fit_column)
	_watch_focus()
	_title_screen()
	return column != null
func _process(delta: float) -> void:
	# Any host navigation away from the boot menu (mission, briefing, ending) supersedes the overlay.
	if host != null and host.get("screen") != ("settings" if embedded_settings else "menu"): _dismiss(); return
	# WP-117: keep the drifting craft out from behind the menu controls (the visible part of the column, or the host's panel).
	if title_backdrop != null and is_instance_valid(column) and is_instance_valid(scroll):
		var cover: Rect2 = host.menu.get_global_rect() if embedded_settings and host.get("menu") != null else column.get_global_rect().intersection(scroll.get_global_rect())
		title_backdrop.set_keep_out(cover)
	if title_label == null or not is_instance_valid(title_label) or screen != "title": return
	if FrontendSettings.reduced_motion(): drift = 0.0; title_label.modulate.a = 1.0; return
	drift += delta
	title_label.modulate.a = 0.82 + 0.18 * sin(drift * 1.1)
# Keyboard focus moves through the panel; scroll each newly focused control into view once.
# (follow_focus re-pins on every relayout, which fights the host's repeated layouts.)
func _watch_focus() -> void:
	if is_inside_tree() and not get_viewport().gui_focus_changed.is_connected(_focus_moved): get_viewport().gui_focus_changed.connect(_focus_moved)
var pointer_frame := -10
# Pointer presses focus a button too; only keyboard and controller focus should move the scroll.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch: pointer_frame = Engine.get_process_frames()
func _focus_moved(control: Control) -> void:
	if Engine.get_process_frames() - pointer_frame <= 1: return
	if is_instance_valid(scroll) and is_instance_valid(control) and scroll.is_ancestor_of(control): _reveal.call_deferred(control)
func _reveal(control: Control) -> void:
	if not is_instance_valid(self) or not is_inside_tree() or not is_instance_valid(scroll) or not scroll.is_inside_tree(): return
	if is_instance_valid(control) and control.is_inside_tree() and not control.is_queued_for_deletion() and scroll.is_ancestor_of(control): scroll.ensure_control_visible(control)
func touch_height() -> float:
	var h = host.get("ui_touch_height") if host != null else 48.0
	return maxf(48.0, float(h))
func _fit_column() -> void:
	if embedded_settings:return
	if column == null: return
	column.custom_minimum_size.x = clampf(size.x - 64.0, 240.0, minf(Metrics.menu_width(size, true, touch_height()), size.x - 64.0) if wide_built else 620.0)
	# The plate behind the column follows its width, so a two-column page has the same dark ground a narrow one has.
	if title_backdrop != null: title_backdrop.set_plate(column.custom_minimum_size.x + 2.0 * PLATE_MARGIN if wide_built else 0.0)
	if rebuild.is_valid() and not relayout_pending and host != null and PrepColumns.wide(host) != wide_built:
		relayout_pending = true; _redraw.call_deferred()
func _redraw() -> void:
	relayout_pending = false
	if rebuild.is_valid(): rebuild.call()
# True when the screen being built has two columns.
func _register(again: Callable) -> bool:
	rebuild = again
	wide_built = host != null and PrepColumns.wide(host)
	_fit_column()
	return wide_built
# [left, right]: two columns side by side on a wide screen, the page's own column twice on a narrow one, so a
# screen adds its parts in reading order and the narrow layout is unchanged. Embedded settings use Main's frame.
func _split(again: Callable) -> Array:
	var wide := _register(again)
	if embedded_settings: return PrepColumns.open(host, again)
	if not wide: return [column, column]
	var row := HBoxContainer.new(); row.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_theme_constant_override("separation", roundi(Metrics.MENU_COLUMN_GAP)); column.add_child(row)
	var boxes := []
	for n in 2:
		var box := VBoxContainer.new(); box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; box.add_theme_constant_override("separation", 14); row.add_child(box); boxes.append(box)
	return boxes
# Two columns of equal cards on a wide screen, or null on a narrow one (cards then stack in the page's column).
func _grid(again: Callable) -> GridContainer:
	if not _register(again): return null
	var grid := GridContainer.new(); grid.columns = 2; grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", roundi(Metrics.MENU_COLUMN_GAP)); grid.add_theme_constant_override("v_separation", UiStyle.MODE_CARD_GAP)
	column.add_child(grid)
	return grid
# One card for a button and its note: a panel holding a column. Added to `grid`; returns the column inside.
func _card(grid: Container) -> VBoxContainer:
	var panel := PanelContainer.new(); panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL; panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UiStyle.mode_card_box()); panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 8); panel.add_child(box); grid.add_child(panel)
	# WP-151: a card fills a share of the page's height (the page was top-heavy on a tall screen), its content centred, and a tap anywhere on it presses its one button.
	panel.custom_minimum_size.y = size.y * CARD_HEIGHT_SHARE; box.alignment = BoxContainer.ALIGNMENT_BEGIN	# WP-157: title at the top, its line under it (centred, the card had an empty band above the title)
	panel.gui_input.connect(_card_input.bind(panel, box))
	# WP-157: the card's title button and its line share the card's height (button above, line under it) so no band is left empty.
	box.child_entered_tree.connect(func(child: Node) -> void:
		if child is Button: child.size_flags_vertical = Control.SIZE_EXPAND_FILL; child.size_flags_stretch_ratio = 2.0
		elif child is Label: child.size_flags_vertical = Control.SIZE_EXPAND_FILL; child.size_flags_stretch_ratio = 3.0)
	return box
const CARD_HEIGHT_SHARE := 0.34	# WP-157: was 0.31; two rows of cards now fill the page below the header on the tall screen
const CARD_TAP_SLOP := 14.0
var card_press := Vector2(-1e6, -1e6)
# WP-151: a press and release on the card's own area (its text, its padding) with no drag between presses the card's button, when the card has exactly one.
# A card with more than one button leaves taps to its buttons. The event is not consumed, so a drag still scrolls the page.
func _card_input(event: InputEvent, panel: Control, box: Control) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT: return
	if event.pressed: card_press = event.position; return
	if event.position.distance_to(card_press) > CARD_TAP_SLOP: return
	card_press = Vector2(-1e6, -1e6)
	var buttons := box.find_children("*", "Button", true, false)
	if buttons.size() != 1 or buttons[0].disabled: return
	if buttons[0].get_global_rect().has_point(panel.get_global_transform() * event.position): return	# the button took its own tap
	buttons[0].pressed.emit()
# Run `build` so that _text, _button and _choice_row add into `box`.
func _into(box: VBoxContainer, build: Callable) -> void:
	var previous = column
	column = box
	if embedded_settings: PrepColumns.into(host, box, build)
	else: build.call()
	column = previous
const PLATE_MARGIN := 16.0
# The title's own text follows the screen's touch height as the hub's does, up to this many times the 48 px base.
const TITLE_DENSITY_MAX := 1.6
func _density() -> float:
	return clampf(touch_height() / 48.0, 1.0, TITLE_DENSITY_MAX) if screen == "title" else 1.0
func _reset(next: String) -> void:
	screen = next; title_label = null; row_scale = 1.0
	rebuild = Callable(); wide_built = false; relayout_pending = false
	# The chart stays behind every front-end screen; only its drifting craft stops when the title is not shown.
	if title_backdrop != null: title_backdrop.visible = true; title_backdrop.set_frozen(next != "title")
	if embedded_settings:
		host._clear_menu();host.screen="settings"
	for child in column.get_children(): column.remove_child(child); child.queue_free()
	_fit_column()
	scroll.scroll_vertical = 0
func _text(text: String, size_px: int = 17, color: Color = Color(0, 0, 0, 0)) -> Label:
	if embedded_settings:
		var label=host._menu_text(text,size_px)
		if color.a>0:label.add_theme_color_override("font_color",color)
		return label
	var l := Label.new(); l.text = text; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", roundi(size_px * FrontendSettings.text_scale() * _density() * lerpf(1.0, row_scale, 0.5)))
	if color.a > 0: l.add_theme_color_override("font_color", color)
	column.add_child(l); return l
func _button(text: String, action: Callable, id: String, disabled := false) -> Button:
	if embedded_settings:
		var logical={"frontend_back":"back","frontend_new_campaign":"new_campaign"}.get(id,id)
		var target=host.menu_footer if id=="frontend_back" else column
		var control=host._button(target,text,action,logical);control.disabled=disabled
		if target==host.menu_footer:target.show()
		return control
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(0, touch_height() * row_scale); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_ALL; b.disabled = disabled; b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.set_meta("action", id); b.set_meta("ui_action", id)
	# The title's buttons carry the hub's font (touch height and text size), so 130% is plainly larger there too.
	if screen == "title": b.add_theme_font_size_override("font_size", Metrics.button_font(touch_height(), FrontendSettings.text_scale()))
	b.pressed.connect(action, CONNECT_DEFERRED); column.add_child(b)
	if not id.is_empty(): UiStyle.apply_for(b, id)
	return b
func _title_screen() -> void:
	_reset("title")
	title_label = _text("SIREN'S SONG", 42, Color("80d9cf"))
	_text("ONE PILOT. TWO DRONES. AN OCEAN THAT LISTENS.", 14)
	if title_backdrop==null: # the small picture is only the fallback now; the backdrop carries the Quietus
		var key_art=TextureRect.new();key_art.texture=TITLE_ART;key_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;key_art.custom_minimum_size=Vector2(0,148);key_art.size_flags_horizontal=Control.SIZE_EXPAND_FILL;key_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;key_art.mouse_filter=Control.MOUSE_FILTER_IGNORE;column.add_child(key_art)
	_text("QUIETUS · PHOTOGRAPHIC RECONNAISSANCE", 11, Color("82916c"))
	if not profile_message.is_empty():
		var notice := _text(profile_message, 16, Color("efc28d")); notice.name = "ProfileNotice"
	if profile == Profile.NONE:
		# First launch: there is nothing to continue and nothing to erase.
		_button("START GAME", _mode_select, "frontend_new_campaign")
	else:
		_button("CONTINUE", _continue, "frontend_continue", profile == Profile.UNREADABLE)
		_button("GAME MODES", _mode_select, "frontend_modes")
	if profile_picker.available():_button("PROFILES", profile_picker.show_picker, "frontend_profiles")
	_button("SETTINGS", _settings_screen, "frontend_settings")
	_button("CHALLENGES", func():load("res://src/presentation/frontend/challenges_frontend.gd").show(self), "frontend_challenges", profile==Profile.UNREADABLE)
	_button("CREDITS", _credits_screen, "frontend_credits")
func _mode_select() -> void:
	load("res://src/presentation/runs/modes_frontend.gd").show(self)
# CHALLENGES opened from GAME MODES goes back to GAME MODES; from the title or Operations it goes back where it came from.
var challenges_origin := ""
func leave_challenges() -> void:
	if challenges_origin == "modes": _mode_select()
	else: _return()
func _dismiss() -> void:
	_flush_pending()
	set_process(false)
	if get_parent() != null: get_parent().remove_child(self)
	queue_free()
func _continue() -> void:
	_dismiss()
func _new_campaign() -> void:
	if profile == Profile.UNREADABLE:
		var kept := preserve_unreadable(host.store.path, int(Time.get_unix_time_from_system()))
		if kept.is_empty():
			_title_screen()
			var warn := _text("Could not copy the unreadable archive aside, so no new campaign was started. Check device storage.", 16, Color("efc28d")); warn.name = "ProfileNotice"
			return
		_dismiss(); host._show_campaign()
	elif profile == Profile.NONE:
		_dismiss(); host._show_campaign()
	else:
		_dismiss(); host._confirm_new_campaign()
# Settings pages share one values store and stable ui_action ids.
var settings_page := "audio"
func _settings_screen() -> void:
	_reset("settings")
	_button("BACK TO OPERATIONS" if embedded_settings else "BACK", _return, "frontend_back")
	_text("SETTINGS", 32, Color("80d9cf"))
	_text("Saved on this device, separate from your campaign.", 14)
	if not settings_store.warning.is_empty(): _text(settings_store.warning, 15, Color("efc28d"))
	if not settings_page in Depth.PAGES: settings_page = "audio"
	var tabs := _choice_row()
	for page in Depth.PAGES:
		var id: String = page
		var tab := _choice_button(tabs, Depth.PAGE_LABELS[id], "settings_page_" + id, settings_page == id)
		tab.pressed.connect(func(): settings_page = id; _settings_screen(), CONNECT_DEFERRED)
	# Wide: the page's independent rows go in two columns and the page buttons close the right one.
	var boxes := _split(_settings_screen)
	if not embedded_settings and wide_built and size.y >= size.x * 0.8:
		row_scale = 1.3
		for box in boxes: box.add_theme_constant_override("separation", 30)
	if settings_page == "audio": _audio_page(boxes)
	if settings_page == "display": _display_page(boxes)
	if settings_page == "controls": _controls_page(boxes)
	if settings_page == "balance": _into(boxes[0], _balance_rows) # Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7)
	_into(boxes[1], _settings_actions)
	if embedded_settings:host.call_deferred("_layout")
func _settings_actions() -> void:
	if host.has_method("_save_archive"):
		_button("SHOW FIRST-DIVE TIPS AGAIN",func():host.hints_seen=[];host._save_archive();_settings_screen(),"reset_tips")
	_button("RESET TO DEFAULTS", func(): values = SettingsStore.DEFAULTS.duplicate(); _set_value("master", 1.0); _settings_screen(), "settings_reset")
	if profile != Profile.NONE:
		UiStyle.apply(_button("ERASE PROGRESS · NEW CAMPAIGN", _new_campaign, "frontend_new_campaign"), UiStyle.DANGER)
	if OS.is_debug_build() and host.get("debug_console")!=null:
		_button("DEVELOPER",func():host.debug_console.open(),"developer")
func _choice_row() -> HBoxContainer:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8); column.add_child(row)
	return row
func _choice_button(row: Container, text: String, id: String, selected: bool) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(0, touch_height() * row_scale); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_ALL; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.set_meta("ui_action", id); b.toggle_mode = true; b.button_pressed = selected
	row.add_child(b)
	return b
# One labelled row of exclusive choices storing an index or value under `key`.
func _choice_setting(title: String, key: String, id_prefix: String, labels: Array, first: int) -> void:
	_text(title, 17)
	var row := _choice_row()
	for n in labels.size():
		var picked: int = n + first
		var b := _choice_button(row, labels[n], "%s_%d" % [id_prefix, picked], int(values[key]) == picked)
		b.pressed.connect(func(): _set_value(key, picked); _settings_screen(), CONNECT_DEFERRED)
func _audio_page(boxes: Array) -> void:
	_into(boxes[0], _volume_rows)
	_into(boxes[1], _audio_modes_rows)
func _volume_rows() -> void:
	var rows: Array = Depth.MIXER
	for row in rows:
		var key: String = row[0]
		var caption := _text("%s  %d%%" % [row[1], roundi(values[key] * 100)], 17)
		var slider := HSlider.new(); slider.min_value = 0; slider.max_value = 1; slider.step = 0.05; slider.value = values[key]
		slider.custom_minimum_size.y = touch_height(); slider.set_meta("ui_action", ("volume_" if embedded_settings else "setting_") + key); column.add_child(slider)
		slider.value_changed.connect(func(v: float): _set_value(key, v); caption.text = "%s  %d%%" % [row[1], roundi(v * 100)])
func _audio_modes_rows() -> void:
	var audio_modes := _choice_row()
	var mute_button := _button("MUTE: %s" % ("ON" if values.master<=0 else "OFF"),_toggle_mute,"mute")
	var night_button := _button("NIGHT MODE: %s" % ("ON" if values.night_mode else "OFF"), func(): _set_value("night_mode", not values.night_mode); _settings_screen(), "setting_night_mode")
	for button in [mute_button, night_button]:
		button.reparent(audio_modes); button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(Depth.NIGHT_NOTE, 14)
func _display_page(boxes: Array) -> void:
	_into(boxes[0], _display_choices)
	_into(boxes[1], _display_toggles)
func _display_choices() -> void:
	_quality_row()
	_text("TEXT SIZE", 17)
	var sizes := _choice_row()
	for s in SettingsStore.TEXT_SCALES:
		var scale: float = s
		var b := _choice_button(sizes, "%d%%" % roundi(scale * 100), "text_scale_%d" % roundi(scale * 100), is_equal_approx(values.text_scale, scale))
		b.pressed.connect(func(): _set_value("text_scale", scale); _settings_screen(), CONNECT_DEFERRED)
	_text("FRAME RATE", 17) # WP-116: the cap row had no caption, so it read as part of the text-size row
	var caps := _choice_row()
	for cap in [30, 60]:
		var selected_cap: int = cap
		var cap_button := _choice_button(caps, "CAP %d FPS" % selected_cap, "frame_cap_%d" % selected_cap, values.frame_cap == selected_cap)
		cap_button.pressed.connect(func(): _set_value("frame_cap", selected_cap); _settings_screen(), CONNECT_DEFERRED)
func _display_toggles() -> void:
	var rows := [["high_contrast", "HIGH CONTRAST"], ["reduced_motion", "REDUCED MOTION"], ["safe_palette", "SAFE PALETTE"], ["audio_captions", "AUDIO CAPTIONS"]]
	for row in rows: _toggle_row(row[0], row[1])
func _quality_row() -> void:
	_text("QUALITY · decorative water effects", 17)
	var choices := _choice_row()
	for tier in ["STANDARD", "LOW_EFFECTS"]:
		var picked: String = tier
		var b := _choice_button(choices, picked.replace("_", " "), "quality_" + picked.to_lower(), values.quality == picked)
		b.pressed.connect(func(): _set_value("quality", picked); _settings_screen(), CONNECT_DEFERRED)
func _controls_page(boxes: Array) -> void:
	_into(boxes[0], _control_aids)
	_into(boxes[1], _control_touch)
func _control_aids() -> void:
	_toggle_row("mirrored_hud", "MIRRORED HUD")
	_text("Swap left and right controls for one-handed play.", 14)
	_toggle_row("auto_pause_notice", "TACTICAL AID: PAUSE ON FIRST NOTICE")
	_toggle_row("auto_pause_lock", "TACTICAL AID: PAUSE ON LOCK WARNING")
	# THREAT READ seam: optional craft-loss pause, hidden when the module is off.
	if preload("res://src/presentation/threat_read/threat_read_table.gd").enabled: _toggle_row("auto_pause_loss", "TACTICAL AID: PAUSE ON CRAFT LOSS")
	_text("Optional Accessible aids for any preset. Resume when ready; warning time freezes during pause.", 14)
func _control_touch() -> void:
	_toggle_row("haptics", "HAPTICS")
	_choice_setting("HAPTIC STRENGTH · pulse length", "haptic_strength", "haptic_strength", Depth.HAPTIC_LABELS.slice(1), 1)
	_text("Pulses cover lock, sweeper warning, film empty, loss, impact, torpedo launch, recovery and shutter.", 14)
	_choice_setting("DRAG SENSITIVITY · distance before a touch counts as a drag", "drag_preset", "drag_preset", Depth.DRAG_LABELS, 0)
	_choice_setting("LONG-PRESS DELAY · hold a tool for its help", "hold_preset", "hold_preset", Depth.HOLD_LABELS, 0)
# Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7): BALANCE TESTS, each toggle with its hint.
func _balance_rows() -> void:
	_text(Depth.PAGE_LABELS.balance, 17)
	_text(Depth.BALANCE_NOTE, 14)
	for row in Depth.BALANCE_TOGGLES:
		_toggle_row(row[0], row[1])
		_text(row[2], 14)
	# Pat, 14 Dec 2026: the two trial version choices (Shelf maps, dive layout). A new Shelf map applies from the next launch.
	for row in Depth.BALANCE_CHOICES:
		var names: Array = preload("res://src/simulation/balance_toggles.gd").CHOICES[row[0]]
		var pick := clampi(int(values.get(row[0], 0)), 0, names.size() - 1)
		_button("%s: %s" % [row[1], names[pick]], func(): _set_value(row[0], (pick + 1) % names.size()); _settings_screen(), "setting_" + row[0])
		_text(row[2][pick], 14)
	# Pat, 14 Dec 2026, 10:16 PM ET ("All four", option 3): the Dec 10 review's design calls.
	_text(Depth.DESIGN_NOTE, 14)
	for row in Depth.DESIGN_TOGGLES:
		_toggle_row(row[0], row[1])
		_text(row[2], 14)
func _toggle_row(key: String, label: String) -> void:
	_button("%s: %s" % [label, "ON" if values[key] else "OFF"], func(): _set_value(key, not values[key]); _settings_screen(), "setting_" + key)
func _toggle_mute()->void:
	var remembered=float(host.get_meta(ReachTable.UNMUTE_META,SettingsStore.DEFAULTS.master))
	_set_value("master",0. if values.master>0 else remembered)
	_settings_screen()
func _return()->void:
	if embedded_settings or (not operations_entry.is_empty() and screen==operations_entry):
		_dismiss();host._show_campaign()
	else:_title_screen()
func _set_value(key: String, v: Variant) -> void:
	var previous_master=float(values.master)
	values[key] = v
	values = SettingsStore.sanitize(values)
	settings_dirty=true
	# Keep the last audible level across renderer recreation in this session.
	# No settings/save key: master remains the only persisted volume source.
	if key=="master":
		var remembered=float(values.master) if values.master>0 else previous_master
		if remembered>0:host.set_meta(ReachTable.UNMUTE_META,remembered)
	FrontendSettings.apply(values, host)
	if save_timer.is_inside_tree(): save_timer.start()
	else: _persist()
func _persist() -> void:
	settings_dirty=not settings_store.save_settings(values)
func _flush_pending()->void:
	if not settings_dirty:return
	if is_instance_valid(save_timer):save_timer.stop()
	_persist()
func _exit_tree()->void:
	# Timers stop as their parent exits; keep the last visible choice on disk.
	_flush_pending()
func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:_flush_pending()
func _credits_screen() -> void:
	_reset("credits")
	_button("BACK", _return, "frontend_back")
	_text("CREDITS", 32, Color("80d9cf"))
	for line in CreditsText.credits(Soundscape.ATTRIBUTION):
		_text(line.text, 20 if line.heading else 15, Color("80d9cf") if line.heading else Color(0, 0, 0, 0))
# Main routes Android Back and Escape here before changing the campaign underneath.
func back() -> void:
	if screen.begins_with("profile"):profile_picker.back();return
	if screen in ["run_seed","run_record","run_end"]:load("res://src/presentation/runs/modes_frontend.gd").expeditions(self);return
	if screen=="expeditions":_mode_select();return
	if screen=="career":_mode_select();return # same as the on-screen BACK; it used to fall through to the title
	if screen == "challenges": leave_challenges()
	elif screen == "challenge_details":
		load("res://src/presentation/frontend/challenges_frontend.gd").show(self)
	elif screen != "title" or not operations_entry.is_empty():
		_return()
