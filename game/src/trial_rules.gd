extends RefCounted
# The six trial rules Pat approved on 2026-11-13 with the words "Yes for testing" (docs/USER_DIRECTIVES.md,
# "2026-11-13: six trial rules from the blind critic rounds"). They are TRIALS: each one is put to Pat again
# after he has played, and each is listed in docs/V7_TO_GODOT_PARITY.md as a difference from the prototype.
# This is the only table. Every site reads a rule through the functions below; no rule is hard-wired where
# it acts. To switch a rule back, change its one constant here. With the rule switched back the game behaves
# exactly as it did before the rules were added.
#
# 1. Dive time stands still while the command wheel, one of its pages, the status sheet, the PAST PINGS sheet,
#    the contact card or the FLEET panel is open. Switch back: WHEEL_HOLDS_TIME=false.
const WHEEL_HOLDS_TIME=true
# 2. The first dive of the Campaign (operation 01, not an Expedition or Career run of it) gives a longer warning
#    before a Siren's lock fires. Every other operation keeps STANDARD_LOCK_SECONDS. Switch back: set
#    FIRST_DIVE_LOCK_SECONDS to the same figure as STANDARD_LOCK_SECONDS (4.0).
const STANDARD_LOCK_SECONDS=4.0
const FIRST_DIVE_LOCK_SECONDS=6.0
# 3. The game pauses when a craft that was moving reaches the end of its route. Intermediate stop points do not
#    count: the craft carries on by itself after them. Switch back: PAUSE_AT_ROUTE_END=false.
# WP-121: Pat, 14 Nov 2026, "why would you add artificial stoppages?": switched off by default; the switch stays so it can return.
const PAUSE_AT_ROUTE_END=false
# 4. The game pauses whenever a new lock by a Siren starts on any of the player's craft, whatever the
#    accessibility setting says. Switch back: PAUSE_ON_EVERY_LOCK=false (the accessibility settings still work).
const PAUSE_ON_EVERY_LOCK=true
# 5. The game pauses once when a craft holds because rock blocks its leg. Switch back: PAUSE_WHEN_BLOCKED=false.
const PAUSE_WHEN_BLOCKED=true
# 6. (WP-122, Pat 14 Nov) Riders are always on: every offered rider is a bonus challenge with no accept or decline
#    control, in Naval Career and Expeditions. This constant no longer applies and nothing reads it; it stays only as a record.
const EXPEDITION_RIDER_DEFAULT_ON=false

# WP-120 (Pat, 14 Nov): the dive's time speeds, in every build: the control next to the pause plate cycles through
# these in order and wraps (1x, 2x, 4x, 1x). It is not one of the six trial rules and is not in DEFAULTS. It is
# available only while no Siren is hunting the player's craft (time_speed.gd). The debug console may go further (to 16x).
const TIME_SPEEDS=[1.0,2.0,4.0]
const DEBUG_TIME_MAX=16.0

const DEFAULTS={
	"WHEEL_HOLDS_TIME": WHEEL_HOLDS_TIME,
	"FIRST_DIVE_LOCK_SECONDS": FIRST_DIVE_LOCK_SECONDS,
	"PAUSE_AT_ROUTE_END": PAUSE_AT_ROUTE_END,
	"PAUSE_ON_EVERY_LOCK": PAUSE_ON_EVERY_LOCK,
	"PAUSE_WHEN_BLOCKED": PAUSE_WHEN_BLOCKED,
}
# Test seam. Only test suites call override() and reset(); the game never does.
static var _overrides:Dictionary={}
static func override(rule:String,value)->void:
	assert(DEFAULTS.has(rule),"unknown trial rule "+rule)
	_overrides[rule]=value
static func reset()->void:
	_overrides.clear()
static func _read(rule:String):
	return _overrides.get(rule,DEFAULTS[rule])

# Pat, 14 Dec 2026, 10:16 PM ET ("All four", option 3): Settings > BALANCE TESTS can switch rules 1 and 2 off so he
# decides them by playing (review 10 Dec, Part 1 item 1). Off (the default) keeps them as above.
static func wheel_holds_time()->bool:return bool(_read("WHEEL_HOLDS_TIME")) and not _toggle("test_wheel_runs_time")
static func first_dive_lock_seconds()->float:return STANDARD_LOCK_SECONDS if _toggle("test_first_dive_4s") else float(_read("FIRST_DIVE_LOCK_SECONDS"))
static func _toggle(key:String)->bool:return preload("res://src/simulation/balance_toggles.gd").on(key)
static func pause_at_route_end()->bool:return bool(_read("PAUSE_AT_ROUTE_END"))
# Gemini, 12 Dec 2026, brought in on Pat's 14 Dec 2026 9:17 PM ET ask ("toggles in options where they differ"): Settings >
# BALANCE TESTS "NO FORCED PAUSES" turns rules 4 and 5 off. Off (the default) keeps them as above.
static func pause_on_every_lock()->bool:return bool(_read("PAUSE_ON_EVERY_LOCK")) and not _no_forced_pauses()
static func pause_when_blocked()->bool:return bool(_read("PAUSE_WHEN_BLOCKED")) and not _no_forced_pauses()
static func _no_forced_pauses()->bool:return preload("res://src/simulation/balance_toggles.gd").on("test_no_forced_pauses")
static func time_speeds()->Array:return TIME_SPEEDS
