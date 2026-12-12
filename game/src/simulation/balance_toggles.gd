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
const KEYS=[SIGHT_BY_SPEED,SLOW_SILENT,NO_LOCK_SILENT,MERGE_PAUSES]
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
