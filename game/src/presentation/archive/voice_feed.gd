extends RefCounted
# Shows recurring-voice lines through existing screens and the HUD log row, and keeps the
# received log in the archive. Presentation only; no simulation or rule writes.
# Seams (one line each): CampaignFlow.briefing and classic debrief, ExpeditionOperations.debrief,
# Main._refresh log row, Main._archive / _load_archive, CampaignFlow.new_campaign.
const Voices=preload("res://src/campaign/voices/voices.gd")
const Table=preload("res://src/campaign/voices/voices_table.gd")
const META="voice_log"
static func received(host)->Array:
	if not host.has_meta(META):host.set_meta(META,[])
	return host.get_meta(META)
# Briefing radio under the briefing text.
static func briefing(host,op:int)->void:
	if Voices.row(op,"brief").is_empty():return
	Voices.hear(received(host),op,"brief")
	# Okafor names the same air time as the briefing's life-support line (Pat, 10 Dec 2026).
	var seconds:int=-1
	if Voices.AIR_TOKEN in str(Voices.row(op,"brief").text):seconds=preload("res://src/presentation/truthful_commands.gd").life_support_seconds(host,op)
	var radio=Voices.row(op,"brief",seconds)
	host._menu_text("%s: %s"%[radio.speaker,Table.BRIEF_SUMMARIES.get(op,radio.text)],16)
# Debrief line after a recovered operation.
static func debrief(host)->void:
	var mission=host.sim.mission
	if mission==null or host.sim.outcome!="won" or Voices.row(int(mission.id),"debrief").is_empty():return
	if mission.has("expedition_revision") and not mission.get("recovered",false):return
	Voices.hear(received(host),int(mission.id),"debrief")
	# WP-121: the time Okafor names is the life-support time left shown in the result's stats line.
	host._menu_text(Voices.line(int(mission.id),"debrief",preload("res://src/presentation/oxygen_reading.gd").seconds_left(host.sim) if "oxygen" in host.sim else -1),17)
# HUD log row text. A mid-dive message fires once on the player's own progress and stays for HOLD seconds.
static func log_text(host,message:String)->String:
	if host.screen!="mission" or host.sim.mission==null or not host.sim.outcome.is_empty():return message
	var op=int(host.sim.mission.get("id",-1))
	var dive=host.sim.get_instance_id()
	var state:Dictionary=host.get_meta("voice_mid",{})
	if state.get("dive",-1)!=dive:
		state={"dive":dive,"at":-1.0}
		host.set_meta("voice_mid",state)
	var log=received(host)
	if state.at<0.0 and not Voices.heard(log,op,"mid") and Voices.progress(host.sim.mission) and Voices.hear(log,op,"mid"):
		state.at=host.sim.elapsed
	if state.at>=0.0 and host.sim.elapsed-state.at<=Table.HOLD and host.sim.elapsed>=state.at:
		return "%s | %s"%[Voices.line(op,"mid"),message]
	return message
# ---- the two-line status strip ---------------------------------------------------
# The strip is: head (craft, depth band, route mode) + newest message, then the standing depth hint.
# The standing hint gives up first: a "x -> y" instruction clause it shares with the message is said once, and when
# two lines still cannot hold it the whole standing hint is dropped. The message is never cut or ellipsised.
const SEP=" · "
const ARROW="→"
# Standing hint clauses without an instruction the message already gives.
static func standing_once(message:String,standing:String)->String:
	var kept:PackedStringArray=[]
	var said=message.to_lower()
	for clause in standing.split(SEP,false):
		var text=clause.strip_edges()
		if text.contains(ARROW):
			var target=text.get_slice(ARROW,1).strip_edges().trim_suffix(".").to_lower()
			if not target.is_empty() and said.contains(target):continue
		kept.append(text)
	return SEP.join(kept)
# fits(text) -> bool answers whether the strip's own label holds that text in two lines.
# body is the strip so far (craft, band, mode, message and any task lines); message is its newest part.
static func strip_text(body:String,message:String,standing:String,fits:Callable)->String:
	var tail=standing_once(message,standing)
	for candidate in [body+"\n"+tail if not tail.is_empty() else body,body]:
		if fits.call(candidate):return candidate
	# Task and held-dive lines (extra rows after the message) are warnings and stay. Otherwise the last resort is
	# the newest message alone, whole; a message longer than two lines is the writer's to shorten.
	return message if not message.is_empty() and body.contains(message) and not body.contains("\n") else body
# ---- archive ---------------------------------------------------------------
static func write(host,data:Dictionary)->void:
	if not received(host).is_empty():data[Voices.FIELD]=received(host).duplicate()
static func restore(host,saved:Dictionary)->void:
	var value=saved.get(Voices.FIELD,[])
	host.set_meta(META,value.duplicate() if Voices.valid(value) else [])
	if host.has_meta("voice_mid"):host.remove_meta("voice_mid")
static func clear(host)->void:
	host.set_meta(META,[])
