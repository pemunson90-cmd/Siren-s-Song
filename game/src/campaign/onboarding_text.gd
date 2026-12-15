extends RefCounted
# Placeholder-quality first-play guidance. One verb per prompt, one or two lines.
# Prompts are shown once per campaign (ids are saved); warnings pause for reading.
const MAX_OPERATION := 4
const FIRST_USE_HINTS := ["first_depth", "first_emit", "first_research", "first_field_tool"]
# How long a tip's moment stays open (WP-51): a first-use tip queued behind a warning is dropped after this many
# seconds of play, the pause tip after the first twelve, and the noise tip while Quietus is making more than this noise radius.
const FIRST_USE_MOMENT := 6.0
const PAUSE_MOMENT := 12.0
const NOISE_RADIUS := 180.0
const Priced = preload("res://src/simulation/photo_pricing/photo_pricing_table.gd")
# Short briefing lines for the opening operations. The full rules stay in the field manual.
const GOALS := {
	0: "GOAL: photograph the signal spire, then bring Quietus home.\nDANGER: Sirens hunt by sound. Go slowly and keep rock between you and them.",
	1: "GOAL: photograph the WEST and EAST relays, then link them at the uplink.\nDANGER: patrol Sirens cover both approaches. Scout with a drone first.",
	2: "GOAL: DECODE the REQUEST and REPLY relays and bring both records home.\nDANGER: Sirens hear every sonar ping. Listen first.",
	3: "GOAL: photograph the heat source and the structure it feeds, then return home.\nDANGER: the open plant edge has little cover. Plan your way back before the second photo.",
	4: "GOAL: collect three records around the well, then return home.\nDANGER: a fast Siren follows noise. Break its view before its beam fires.",
	5: "GOAL: photograph the crown and wakes, then LISTEN at the lee receiver and return home.\nDANGER: Quietus must collect the six-second listening record. Use the southern rocks for cover."
}
const HINTS := {
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 3): op 01's first tip card is the ping (PING SONAR on the row above the status line).
	"ping": {"text": "Tap PING SONAR, above the status line, to send one sonar pulse. Its echoes show the rock and any Siren in reach. Sirens hear every ping.", "ops": [0]},
	"move": {"text": "Tap QUIETUS or a drone, then tap open water to plan a route: that water tap also closes the order wheel. Time starts stopped. Tap RUN (top left) to let it run, and || PAUSE to stop it again whenever you like.", "ops": [0]},
	"pause": {"text": "The control in the top left corner (top right when the HUD is mirrored) shows || PAUSE while time runs: tap it to stop time, then plan, inspect and change orders for as long as you like.", "ops": [0]},
	"drone": {"text": "Send a drone ahead to look. Drones are expendable. Quietus is not.", "ops": [0]},
	"sweep": {"text": "A Siren heard noise and is walking to that spot. The cue gives its bearing and seconds. Time is stopped. Slow down or tap GO SILENT, and keep rock between you and it.", "ops": [0, 1, 2, 3]},
	"warning": {"text": "A Siren has noticed you, so time is stopped. Its warning shows the bearing and seconds left. Break line of sight, slow down or GO SILENT.", "ops": [0, 1, 2, 3]},
	"noise": {"text": "Speed makes noise. Fast movement is heard from farther away. SILENT running is slower and quieter.", "ops": [0, 1, 2]},
	"priced_reach": Priced.HINTS.priced_reach,
	"priced_light": Priced.HINTS.priced_light,
	"priced_window": Priced.HINTS.priced_window,
	"priced_film": Priced.HINTS.priced_film,
	"first_depth": {"text": "Depth changes hold the craft still and expose it in both bands. A normal crossing takes four seconds; the pressure sleeve shortens it.", "ops": []},
	# Pat, 10 Dec 2026 ("Yes to all", side by side item 8b): Quietus's ping is free (advanced_sonar.gd pulse_cost); a drone's spends battery.
	"first_emit": {"text": "PING SONAR from Quietus uses no reserve; a drone's ping spends its battery. Every ping makes noise. Returns take time; PING ARC and PING POWER set the next ping's coverage and reach.", "ops": []},
	"first_research": {"text": "Recovered material and its regional account unlock research. Check RESEARCH or SUPPLIES for the project and its cost before choosing it.", "ops": []},
	"first_field_tool": {"text": "Field tools spend finite stock. Hold a tool button for its rules; SUPPLIES prepares the next launch, while RESUME keeps this dive's stock.", "ops": []}
}
# Keep the legacy priced-shots rollback marker for existing saves.
# The Hunt chip's one-line meaning is shown once per profile (hunt_meter.gd); it is not a queued tip, so it is not in HINTS.
const HUNT_METER_HINT := "hunt_meter"
static var SAVED_HINT_IDS=HINTS.keys()+["priced_gone",HUNT_METER_HINT]
static func goal(index: int) -> String:
	return GOALS.get(index, "")
# Operation 01 only, until it is recovered: what the opening briefing leaves out (drones, silent running, what kills you).
# Pat, 10 Dec 2026 ("Yes to all", side by side item 3): the primer names PING SONAR first.
const PRIMER := "PING SONAR shows the water around you. Sirens hear every ping.\nQuietus is slow and quiet when SILENT is on, fast and loud when it is off.\nDrones scout ahead for you. Once deployed they stay out.\nWhen a Siren notices you, time pauses: stop, or put rock between you."
# Lilith Dot, 13 Dec 2026: the primer with Settings > BALANCE TESTS > NO FORCED PAUSES on.
const PRIMER_NO_FORCED_PAUSES := "PING SONAR shows the water around you. Sirens hear every ping.\nQuietus is slow and quiet when SILENT is on, fast and loud when it is off.\nDrones scout ahead for you. Once deployed they stay out.\nIf a Siren notices you, tap PAUSE and put rock between you. For automatic pauses, turn on Tactical Aids under Settings > Controls."
static func primer(index: int, completed: Array) -> String:
	return (PRIMER_NO_FORCED_PAUSES if preload("res://src/simulation/balance_toggles.gd").on("test_no_forced_pauses") else PRIMER) if index == 0 and not 0 in completed else ""
static func hint_text(id: String) -> String:
	return HINTS.get(id, {}).get("text", "")
static func applies(id: String, operation: int) -> bool:
	if id in FIRST_USE_HINTS: return operation >= 0 and operation <= 40
	return HINTS.has(id) and operation in HINTS[id].ops
# Saved first-run flags: a short list of known hint ids. Anything else is rejected.
static func valid_seen(value: Variant) -> bool:
	if not value is Array or value.size() > SAVED_HINT_IDS.size(): return false
	var unique := []
	for id in value:
		if not id is String or not id in SAVED_HINT_IDS or id in unique: return false
		unique.append(id)
	return true
