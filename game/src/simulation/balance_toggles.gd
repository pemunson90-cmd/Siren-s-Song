extends RefCounted
# Balance test toggles. Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7): silent running
# tuning ships as menu toggles so each change can be tried on its own. Every toggle defaults OFF, which is today's game.
# The settings menu (presentation/frontend) writes `values` through FrontendSettings.apply; the simulation only reads it.
# An absent key, a headless run or a test that never applies settings all read as off.
const Names=preload("res://src/names.gd")
const Pricing=preload("res://src/simulation/photo_pricing/photo_pricing_table.gd")
# Settings keys (persistence/settings_store.gd DEFAULTS).
const SIGHT_BY_SPEED="test_sight_by_speed"
const SLOW_SILENT="test_slow_silent"
const NO_LOCK_SILENT="test_no_lock_silent"
# Pat, 11 Dec 2026, 9:02 PM ET ("Add it"): automatic pauses that land within MERGE_SECONDS of dive time after the
# last one are merged into it (presentation/auto_pause.gd). Off is today's game.
const MERGE_PAUSES="test_merge_pauses"
const MERGE_SECONDS=2.0
# Pat, 14 Dec 2026, 9:17 PM ET ("Cant we do 1 and 2 with toggles in options where they differ?"): where Gemini's
# 12 Dec playthrough-branch changes or Codex's 11 Dec Fold 7 work take a different approach from the game, each one is
# a switch here. Off (or choice 0) is the game as it was on main; see docs/MODULES.md "Playtest and Fold 7 toggles".
const NO_FORCED_PAUSES="test_no_forced_pauses"   # Gemini: no forced pause on every new lock or on a blocked leg
const PHOTO_GRADE_BONUS="test_photo_grade_bonus" # Gemini: grade A/B photos pay salvage on a first win
const STARTER_DRONE_ARRAY="test_starter_drone_array" # Gemini: drone survey array granted after Op 1 (id 0)
const FREE_REFITS="test_free_refits"             # Gemini: refits free on Standard and Accessible
const WIDE_EXPEDITIONS="test_wide_expeditions"   # Gemini: expeditions draw from 4 regions
const LOUD_SIREN_CUES="test_loud_siren_cues"     # Gemini: Siren role cues louder, fade with distance, 8 voices
# Pat, 14 Dec 2026, 10:16 PM ET ("All four", option 3: the Dec 10 review's waiting design calls as Options switches).
# Each is a call from docs review SIRENS_SONG_REVIEW_20261210.md Part 1; off is the game as it was on main.
# See docs/MODULES.md "Design call toggles".
const WHEEL_RUNS_TIME="test_wheel_runs_time"       # Trial rule 1 off: an open wheel or panel no longer holds dive time
const FIRST_DIVE_4S="test_first_dive_4s"           # Trial rule 2 off: the first Campaign dive gets the same 4 s lock warning
const SURVEY_HUNT="test_survey_hunt"               # N-2: a survey sweep raises Hunt a little instead of a loud noise
const ARC5_FORK="test_arc5_fork"                   # Arc 5: the Confluence channel decides which optional Iron Choir ops open
const RILL_LINE="test_rill_line"                   # Endings: the Iron Choir people and plant choices say whether Rill's shift was counted
const SORLEY_KNOWN_LINE="test_sorley_known_line"   # Endings: the Sorley line only for a player who has heard of him
const SORLEY_LATER_CHARTS="test_sorley_later_charts" # Sorley's charts also cover Glass Reach ops 17 to 19
const ROCK_BUZZ="test_rock_buzz"                   # The rock and ramming warnings also vibrate
const EMP_CARD_DEPTH="test_emp_card_depth"         # The lock card offers EMP only when the pulse would reach across depth
const OP5_VARY="test_op5_vary"                     # Op 05 Sirens start their patrol circuits at a random point each dive
const DESIGN_KEYS=[WHEEL_RUNS_TIME,FIRST_DIVE_4S,SURVEY_HUNT,ARC5_FORK,RILL_LINE,SORLEY_KNOWN_LINE,SORLEY_LATER_CHARTS,ROCK_BUZZ,EMP_CARD_DEPTH,OP5_VARY]
const KEYS=[SIGHT_BY_SPEED,SLOW_SILENT,NO_LOCK_SILENT,MERGE_PAUSES,NO_FORCED_PAUSES,PHOTO_GRADE_BONUS,STARTER_DRONE_ARRAY,FREE_REFITS,WIDE_EXPEDITIONS,LOUD_SIREN_CUES,WHEEL_RUNS_TIME,FIRST_DIVE_4S,SURVEY_HUNT,ARC5_FORK,RILL_LINE,SORLEY_KNOWN_LINE,SORLEY_LATER_CHARTS,ROCK_BUZZ,EMP_CARD_DEPTH,OP5_VARY]
# Choices (int settings). 0 is the game as it was on main.
const SHELF_MAPS="test_shelf_maps"   # 0 original 1600x960 Shelf, 1 Codex (all six enlarged), 2 Gemini (ops 1, 3-6 enlarged)
const DIVE_LAYOUT="test_dive_layout" # 0 original, 1 Codex Fold 7 rails, 2 Gemini bottom dock
const CHOICES={SHELF_MAPS:["ORIGINAL","CODEX","GEMINI"],DIVE_LAYOUT:["ORIGINAL","CODEX FOLD RAILS","GEMINI BOTTOM DOCK"]}
static var choices:Dictionary={}
static func choice(key:String)->int:
	var v=choices.get(key,0)
	return int(v) if (v is int or v is float) and int(v)>=0 and int(v)<CHOICES.get(key,[]).size() else 0
# Quietus speeds the sight scale runs between (today's silent and cruise), and the slower silent speed.
const SILENT_SPEED=42.0
const CRUISE_SPEED=78.0
const SLOW_SILENT_SPEED=32.0
static var values:Dictionary={}
static func on(key:String)->bool:
	return values.get(key,false)==true
# True when the lock card should not offer GO SILENT.
static func no_lock_silent()->bool:
	return on(NO_LOCK_SILENT)
# Quietus silent running speed before hull multipliers.
static func silent_speed()->float:
	return SLOW_SILENT_SPEED if on(SLOW_SILENT) else SILENT_SPEED
# Base distance a Siren sees this craft from, before Hunt and readiness. With the toggle on, Quietus is seen from
# 180 m at silent speed or slower up to 290 m at cruise or faster, from its real speed through water; drones and the
# toggle off keep the silent button rule.
static func sight(u:Dictionary,speed:float)->float:
	if on(SIGHT_BY_SPEED) and str(u.get("name",""))==Names.UNIT_QUIETUS:
		return lerpf(Pricing.SIREN_SIGHT_SILENT,Pricing.SIREN_SIGHT,clampf((speed-SILENT_SPEED)/(CRUISE_SPEED-SILENT_SPEED),0.0,1.0))
	return Pricing.SIREN_SIGHT_SILENT if u.get("silent",false) else Pricing.SIREN_SIGHT
