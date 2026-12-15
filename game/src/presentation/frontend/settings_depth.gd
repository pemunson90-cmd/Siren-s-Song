extends RefCounted
# SETDEPTH (handoff 072): settings pages, mixer split, haptic strength and coverage, gesture timing.
# Seams: SettingsStore.sanitize (new keys), FrontendSettings.apply/vibrate, Frontend._settings_screen,
# Soundscape.play (bus category), CueObserver._emit (haptic coverage), MapGesture and ToolHelp (presets).
# AI-DESIGNED numbers below are tunable; the owner ratifies them.
const PAGES := ["audio", "display", "controls", "balance"] # Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7): BALANCE TESTS page
const PAGE_LABELS := {"audio": "AUDIO", "display": "DISPLAY", "controls": "CONTROLS", "balance": "BALANCE TESTS"}
# Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7): balance test toggles, each [settings key, label, one-line hint]. All off is today's game.
const BALANCE_NOTE := "Trial changes to try one at a time. All off, and ORIGINAL on the two choices, is the normal game."
const BALANCE_TOGGLES := [
	["test_sight_by_speed", "SIREN SIGHT FOLLOWS REAL SPEED", "Seen from 180 m when slow up to 290 m at cruise, not by the silent button."],
	["test_slow_silent", "SLOWER SILENT RUNNING", "Silent running moves at 32 m/s instead of 42 m/s."],
	["test_no_lock_silent", "NO GO SILENT ON THE LOCK CARD", "The lock card stops offering GO SILENT as a way out."],
	["test_merge_pauses", "MERGE BACK-TO-BACK PAUSES", "An automatic pause within 2 s of the last one shows its message and keeps the dive running."], # Pat, 11 Dec 2026 ("Add it")
	# Pat, 14 Dec 2026, 9:17 PM ET ("toggles in options where they differ"): Gemini's 12 Dec balance changes.
	["test_no_forced_pauses", "NO FORCED PAUSES (GEMINI)", "A new lock or a blocked leg no longer pauses the dive by itself. Tactical aids in Controls still can."],
	["test_photo_grade_bonus", "PHOTO GRADE BONUS SALVAGE (GEMINI)", "On a first win, a grade A photo pays 2 scrap and 1 alloy, grade B 1 scrap."],
	["test_starter_drone_array", "STARTER DRONE ARRAY (GEMINI)", "Winning Op 1 also grants the drone survey array (drone reach 330 m to 460 m)."],
	["test_free_refits", "FREE REFITS (GEMINI)", "Swapping owned fittings costs nothing on Standard and Accessible. Survival and Ironman still pay."],
	["test_wide_expeditions", "EXPEDITIONS IN 4 REGIONS (GEMINI)", "Expeditions draw from Shelf, Glass Reach, Iron Choir and Calder Trench, not the Shelf only."],
	["test_loud_siren_cues", "LOUDER SIREN CUES (GEMINI)", "Siren role cues play about 14 dB louder, fade with distance, and up to 8 play at once."],
]
# Pat, 14 Dec 2026, 10:16 PM ET ("All four", option 3): the Dec 10 review's waiting design calls, so each is decided by playing.
const DESIGN_NOTE := "DESIGN CALLS FROM THE DEC 10 REVIEW. All off is the game as it is."
const DESIGN_TOGGLES := [
	["test_wheel_runs_time", "OPEN WHEEL KEEPS TIME RUNNING", "Trial rule 1 off: the dive clock keeps running while the wheel, a sheet, the contact card or FLEET is open."],
	["test_first_dive_4s", "FIRST DIVE LOCK WARNING 4 S", "Trial rule 2 off: the first Campaign dive gives the same 4 s lock warning as every other dive, not 6 s."],
	["test_survey_hunt", "SURVEY SWEEP RAISES HUNT", "A survey sweep raises Hunt by 2 instead of making a loud 1100 m noise that Sirens go and check."],
	["test_arc5_fork", "ARC 5 FORK FROM CONFLUENCE", "Open channel at Confluence opens Cold Hammer and Spare Lung; quiet channel opens Counterweight Grave and Names in the Bell. The other two stay shut."],
	["test_rill_line", "RILL'S SHIFT IN THE ENDING", "The ending says whether Rill's whole shift was counted, from the people landed in Names in the Bell and the Spare Lung plant choice."],
	["test_sorley_known_line", "SORLEY LINE ONLY IF YOU HEARD OF HIM", "The ending names Sorley's boy only after a recorder log, the rescue or the boy came up in your run."],
	["test_sorley_later_charts", "SORLEY CHARTS REACH LATER OPS", "Rescuing the boy also charts MIDDLE water toward the target in Glass Reach ops 17, 18 and 19."],
	["test_rock_buzz", "ROCK WARNING VIBRATES", "The rock ahead and ramming speed warnings also pulse the phone, at your haptic strength."],
	["test_emp_card_depth", "LOCK CARD EMP COUNTS DEPTH", "The lock card offers EMP only when the pulse would reach that Siren across depth, so it never offers one that gets refused."],
	["test_op5_vary", "OP 05 SIRENS VARY EACH DIVE", "Each dive of Op 05 starts every Siren's patrol circuit at a random point, so retries play out differently."],
]
# Pat, 14 Dec 2026: [settings key, label, one-line hint per choice]. Each press steps to the next choice.
const BALANCE_CHOICES := [
	["test_shelf_maps", "SHELF MAPS", ["The six Shelf operations at their original size.",
		"Codex: all six Shelf maps enlarged to fill the Fold 7 inner screen, with more air and drone time.",
		"Gemini: Ops 1 and 3 to 6 enlarged for the Fold 7, Op 6 Siren patrols staggered, more air and drone time."]],
	["test_dive_layout", "DIVE SCREEN LAYOUT", ["The dive screen as it was.",
		"Codex: on the Fold 7 inner screen the chart fills the screen and the controls sit on fixed rails top and bottom.",
		"Gemini: one bottom dock with craft tabs, DEPTH, TOOLS, RECALL, PHOTO, GO SILENT and PING SONAR."]],
]
# Mixer rows: key, label, slider id suffix. "music" keeps its key (ambience and tension bed) so old files load.
const MIXER := [["master", "MASTER VOLUME"], ["music", "AMBIENCE VOLUME"], ["alerts", "ALERTS AND THREAT CUES VOLUME"],
	["effects", "EFFECTS AND EQUIPMENT VOLUME"], ["messages", "MESSAGES AND VOICE VOLUME"]]
const NIGHT_NOTE := "Night mode evens out loud and quiet sounds so nothing jumps out. Master keeps its peak guard."
# Cue categories for the bus split; anything not listed stays on the effects bus.
const ALERT_CUES := ["alert", "heartbeat", "hunt_stage", "sweep_received", "beam"]
const MESSAGE_CUES := ["carrier_received", "return_received"]
# Haptics: index 0 is off. Pulse length scales the base pulse; coverage adds cues beyond the original four.
const HAPTIC_LABELS := ["OFF", "LIGHT", "NORMAL", "STRONG"]
const HAPTIC_SCALE := [0.0, 0.55, 1.0, 1.8]
const HAPTIC_BASE_CUES := ["lock", "sweep_received", "film_empty", "loss"]
const HAPTIC_EXTRA_CUES := ["hull_light", "hull_medium", "hull_heavy", "snare", "knock", "extraction", "camera"]
# Gesture presets (index stored in settings; 1 is today's behavior).
const DRAG_LABELS := ["PRECISE", "NORMAL", "RELAXED"]
const DRAG_PX := [9.0, 14.0, 24.0]
const HOLD_LABELS := ["SHORT", "NORMAL", "LONG"]
const HOLD_SECONDS := [0.3, 0.5, 0.85]
static func haptic_cue(cue: String) -> bool:
	# Pat, 14 Dec 2026, 10:16 PM ET (option 3; review item 9 "whether the rock warning should also vibrate"): the rock
	# warning he asked for on 14 Nov buzzes too when ROCK WARNING VIBRATES is on. Terrain only; no enemy tell.
	if cue in ["rock_ahead","ramming"] and preload("res://src/simulation/balance_toggles.gd").on("test_rock_buzz"):return true
	return cue in HAPTIC_BASE_CUES or cue in HAPTIC_EXTRA_CUES
static func pulse_ms(ms: int, values: Dictionary) -> int:
	return roundi(float(ms) * HAPTIC_SCALE[clampi(int(values.get("haptic_strength", 2)), 1, 3)])
static func bus_category(cue: String) -> String:
	return "alerts" if cue in ALERT_CUES else ("messages" if cue in MESSAGE_CUES else "effects")
static func drag_threshold(values: Dictionary) -> float:
	return DRAG_PX[clampi(int(values.get("drag_preset", 1)), 0, 2)]
static func hold_seconds(values: Dictionary) -> float:
	return HOLD_SECONDS[clampi(int(values.get("hold_preset", 1)), 0, 2)]
