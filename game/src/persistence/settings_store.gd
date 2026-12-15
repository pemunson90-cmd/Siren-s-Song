extends RefCounted
# Player settings, stored apart from campaign archives so a damaged or replaced
# campaign never resets accessibility or audio choices, and vice versa.
const VERSION := 1
const TEXT_SCALES := [1.0, 1.15, 1.3, 1.5]
const DEFAULTS := {
	"version": VERSION, "master": 1.0, "music": 0.5, "effects": 0.8, "text_scale": 1.0, "frame_cap": 60,
	"high_contrast": false, "reduced_motion": false, "haptics": true, "safe_palette": false, "audio_captions": false,
	"night_mode": false,
	"auto_pause_notice": false, "auto_pause_lock": false, "mirrored_hud": false,
	"auto_pause_loss": false, # THREAT READ: optional pause when a craft is lost; off by default.
	"quality": "STANDARD", # QUALITY: optional draw-only tier; legacy settings retain all effects.
	# SETDEPTH: optional keys. Absent or invalid values load as these defaults (today's mix and feel).
	"alerts": 0.8, "messages": 0.8, "haptic_strength": 2, "drag_preset": 1, "hold_preset": 1,
	# Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7): balance test toggles (simulation/balance_toggles.gd), all off = today's game. Optional keys.
	"test_sight_by_speed": false, "test_slow_silent": false, "test_no_lock_silent": false, "test_merge_pauses": false,
	# Pat, 14 Dec 2026, 9:17 PM ET ("toggles in options where they differ"): Gemini and Codex trial versions, all off / 0 = main's game.
	"test_no_forced_pauses": false, "test_photo_grade_bonus": false, "test_starter_drone_array": false, "test_free_refits": false,
	"test_wide_expeditions": false, "test_loud_siren_cues": false, "test_shelf_maps": 0, "test_dive_layout": 0,
	# Pat, 14 Dec 2026, 10:16 PM ET ("All four", option 3): the Dec 10 review's design calls, all off = main's game.
	"test_wheel_runs_time": false, "test_first_dive_4s": false, "test_survey_hunt": false, "test_arc5_fork": false,
	"test_rill_line": false, "test_sorley_known_line": false, "test_sorley_later_charts": false, "test_rock_buzz": false,
	"test_emp_card_depth": false, "test_op5_vary": false,
}
var path := "user://settings.json"
var warning := ""
static func sanitize(raw: Variant) -> Dictionary:
	var out := DEFAULTS.duplicate()
	if not raw is Dictionary: return out
	out.quality = preload("res://src/presentation/quality/quality_table.gd").normalize(raw.get("quality"))
	for key in ["master", "music", "effects", "alerts", "messages"]:
		var v = raw.get(key, out[key])
		if (v is float or v is int) and is_finite(float(v)): out[key] = clampf(float(v), 0.0, 1.0)
	# Before split buses, these cues inherited Effects. Seed absent keys from the
	# sanitized legacy gain once; persisted split values remain independent.
	for key in ["alerts", "messages"]:
		if not raw.has(key): out[key] = out.effects
	var scale = raw.get("text_scale", 1.0)
	if scale is float or scale is int:
		var best := 1.0
		for s in TEXT_SCALES:
			if absf(s - float(scale)) < absf(best - float(scale)): best = s
		out.text_scale = best
	var frame_cap = raw.get("frame_cap", out.frame_cap)
	if (frame_cap is int or frame_cap is float) and float(frame_cap) in [30.0, 60.0]: out.frame_cap = roundi(float(frame_cap))
	for key in ["test_shelf_maps", "test_dive_layout"]: # Pat, 14 Dec 2026: trial version choices, 0..2
		var c = raw.get(key, 0)
		if (c is int or c is float) and is_finite(float(c)) and int(c) >= 0 and int(c) <= 2: out[key] = int(c)
	for key in ["haptic_strength", "drag_preset", "hold_preset"]:
		var v = raw.get(key, out[key])
		if (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v)):
			var lo := 1 if key == "haptic_strength" else 0
			var hi := 3 if key == "haptic_strength" else 2
			if int(v) >= lo and int(v) <= hi: out[key] = int(v)
	for key in ["high_contrast", "reduced_motion", "haptics", "safe_palette", "audio_captions", "night_mode", "auto_pause_notice", "auto_pause_lock", "mirrored_hud", "auto_pause_loss", "test_sight_by_speed", "test_slow_silent", "test_no_lock_silent", "test_merge_pauses", "test_no_forced_pauses", "test_photo_grade_bonus", "test_starter_drone_array", "test_free_refits", "test_wide_expeditions", "test_loud_siren_cues"] + preload("res://src/simulation/balance_toggles.gd").DESIGN_KEYS: # Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7: balance tests)
		if raw.get(key) is bool: out[key] = raw[key]
	return out
func load_settings() -> Dictionary:
	warning = ""
	if not FileAccess.file_exists(path): return DEFAULTS.duplicate()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() > 65536:
		warning = "Settings file could not be read. Defaults are in use."
		return DEFAULTS.duplicate()
	var json := JSON.new()
	var parsed = json.data if json.parse(f.get_as_text()) == OK else null
	if not parsed is Dictionary:
		warning = "Settings file was damaged. Defaults are in use; your campaign is unaffected."
		return DEFAULTS.duplicate()
	return sanitize(parsed)
func save_settings(values: Dictionary) -> bool:
	var clean := sanitize(values)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		warning = "Settings could not be saved. Check device storage."
		return false
	f.store_string(JSON.stringify(clean)); f.flush(); f.close()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		warning = "Settings could not be committed."
		return false
	warning = ""
	return true
