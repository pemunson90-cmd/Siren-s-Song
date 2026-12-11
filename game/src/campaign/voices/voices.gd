extends RefCounted
# RECURRING VOICES: short received lines per operation (briefing radio, one mid-dive message,
# one debrief line) from the recurring characters, and the log of lines the player received.
# Seam: presentation/archive/voice_feed.gd shows lines at briefing, HUD log row and debrief and
# persists the log as the optional archive field "voices" (registered in persistence/save_checks.gd).
# Pure rules, no simulation writes. Fair information: a mid-dive line fires only on the player's
# own progress (a captured objective, a retrieved carrier or a finished site job).
const Table=preload("res://src/campaign/voices/voices_table.gd")
const FIELD="voices"
const MAX_ENTRIES=240
static func key(op:int,slot:String)->String:
	return "%d:%s"%[op,slot]
# {"speaker","text"} for one slot, or {} when the operation has no line there.
# WP-121 (Pat, 14 Nov 2026: "just make the amount of time a variable"): Okafor says the real time left, to the nearest
# half minute up to ten minutes and the nearest minute above. A line's text may hold {margin}; seconds<0 (the archive
# replay, or a dive with no air drain) has no figure, so it says "Some margin".
const MARGIN_TOKEN="{margin}"
const NUMBER_WORDS=["zero","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen"]
const TENS_WORDS=["","","twenty","thirty","forty","fifty","sixty","seventy","eighty","ninety"]
static func _number_word(n:int)->String:
	if n<20:return NUMBER_WORDS[n]
	if n>=100:return str(n)
	return TENS_WORDS[n/10]+("" if n%10==0 else "-"+NUMBER_WORDS[n%10])
static func margin_phrase(seconds:int)->String:
	if seconds<0:return "Some margin"
	return _minutes_phrase(seconds)+" of margin"
# Pat, 10 Dec 2026 ("Start those fixes", briefing times): Okafor's briefing names the dive's real air, not a fixed
# figure. A briefing line may hold {air}; the briefing passes the life-support time the launch will use (fitted gear
# and tank included). With no figure (the archive replay) it reads the operation's base air from operation_meta.gd.
const AIR_TOKEN="{air}"
static func air_phrase(op:int,seconds:int)->String:
	if seconds<0:seconds=int(preload("res://src/campaign/operation_meta.gd").endurance(op).oxygen_seconds)
	return _minutes_phrase(seconds)+" of air"
static func _minutes_phrase(seconds:int)->String:
	if seconds<60:return "Under a minute"
	var minutes:float=seconds/60.0
	var steps:int=roundi(minutes*2.0) if minutes<10.0 else roundi(minutes)*2
	var whole:int=steps/2;var half:bool=steps%2==1
	var number:String=_number_word(whole)
	var text:String
	if half:text="A minute and a half" if whole==1 else "%s and a half minutes"%number
	else:text="One minute" if whole==1 else "%s minutes"%number
	return text[0].to_upper()+text.substr(1)
static func row(op:int,slot:String,seconds:int=-1)->Dictionary:
	if op==41 and not preload("res://src/campaign/sorley_rescue.gd").enabled:return {}
	var slot_index=Table.SLOTS.find(slot)
	if slot_index<0:return {}
	var set:Array=Table.LINES.get(op,Table.GENERIC if op in Table.GENERIC_IDS else [])
	if slot_index>=set.size():return {}
	return {"speaker":Table.SPEAKERS[set[slot_index][0]],"text":_fill(str(set[slot_index][1]),op,seconds)}
static func _fill(text:String,op:int,seconds:int)->String:
	if text.contains(AIR_TOKEN):text=text.replace(AIR_TOKEN,air_phrase(op,seconds))
	return text.replace(MARGIN_TOKEN,margin_phrase(seconds))
static func line(op:int,slot:String,seconds:int=-1)->String:
	var r=row(op,slot,seconds)
	return "" if r.is_empty() else "%s: %s"%[r.speaker,r.text]
static func heard(received:Array,op:int,slot:String)->bool:
	return key(op,slot) in received
# Marks a line received. Returns true when the log changed.
static func hear(received:Array,op:int,slot:String)->bool:
	if row(op,slot).is_empty() or heard(received,op,slot) or received.size()>=MAX_ENTRIES:return false
	received.append(key(op,slot))
	return true
# True once the player has made progress this dive that a command voice could legitimately hear.
static func progress(mission:Dictionary)->bool:
	for objective in mission.get("objectives",[]):
		if objective is Dictionary and objective.get("captured",false):return true
	if mission.get("recovered",false):return true
	var state=mission.get("iron_choir",{})
	if state is Dictionary:
		if state.get("receipt",false) or state.get("arrived",false):return true
		for site in state.get("sites",[]):
			if site is Dictionary and site.get("done",false):return true
	return mission.get("glass_reach",{}).get("retrieved",false) if mission.get("glass_reach",{}) is Dictionary else false
# Operations with at least one received line, in operation order.
static func operations(received:Array)->Array:
	var ids=[]
	for entry in received:
		var id=int(str(entry).split(":")[0])
		if id not in ids:ids.append(id)
	ids.sort()
	return ids
# ---- save validation ---------------------------------------------------------
# Registered in persistence/save_checks.gd (archive phase); an absent field is valid.
static func valid_archive(data:Dictionary)->bool:
	return not data.has(FIELD) or valid(data[FIELD])
static func valid(value)->bool:
	if not value is Array or value.size()>MAX_ENTRIES:return false
	var seen=[]
	for entry in value:
		if not entry is String or entry in seen:return false
		var parts=entry.split(":")
		if parts.size()!=2 or not parts[0].is_valid_int() or int(parts[0])<0 or int(parts[0])>99 or parts[0]!=str(int(parts[0])):return false
		if parts[1] not in Table.SLOTS:return false
		seen.append(entry)
	return true
