extends RefCounted
# Photograph and archive review extracted from main. Main keeps its existing
# entry points as forwarders; host owns state, callbacks and deferred layout.
# Revert this PR to restore the bodies in main. No rules, text or save changes.
# The one name of the button that opens evidence_gallery, everywhere it is offered. It was REVIEW FIELD RECORDS,
# beside the hub's FIELD RECORDS (the archive by region): two names for two screens read as one (13 Nov).
const GALLERY_BUTTON="PHOTO GALLERY"
const ShutterTable=preload("res://src/presentation/photo_shutter/shutter_table.gd") # WP-113: the words for UNUSABLE and why
static func show_photo_grade(host, records:Array)->void:
	var grade=host.Recon.grade(records)
	if grade.photos>0:host._menu_text("INTEL PHOTO GRADE %s · %d %s · average %d%% of each record's best frame%s"%[grade.grade,grade.photos,"record" if grade.photos==1 else "records",roundi(grade.quality*100),"" if grade.photos==1 else " · sharpest record %d%%"%roundi(grade.best*100)],20)

# WP-97: a result with an INTEL PHOTO line shows the sharpest frame the dive filed, drawn by the same Plate the photo
# gallery uses, small under the line. Nothing is drawn when the dive filed no frame.
const BEST_FRAME_NODE="ResultBestFrame"
static func best_shot(mission:Dictionary)->Dictionary:
	var best:Dictionary={}
	for shot in mission.get("photo",{}).get("shots",[]):
		if best.is_empty() or float(shot.q)>float(best.q):best=shot
	return best
static func show_best_frame(host)->void:
	var shot:=best_shot(host.sim.mission)
	if shot.is_empty() or host.sim.outcome!="won":return
	var plate=host.PhotoView.Plate.new();plate.name=BEST_FRAME_NODE;plate.vm=host.PhotoView.from_shot(shot)
	plate.title="BEST SINGLE FRAME · %d%%"%roundi(float(shot.q)*100)
	plate.custom_minimum_size=Vector2(minf(420.0,host.size.x*0.7),minf(190.0,host.size.y*0.22));plate.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	host.panel_box.add_child(plate)
# The grade and pay stay in reading order; place the same photograph beside
# them on square/wide debriefs and stack them on narrow windows.
static func debrief_photo_pair(host)->void:
	var column=host.panel_box
	var start:int=column.get_child_count()
	show_photo_grade(host,host.sim.mission.objectives)
	show_best_frame(host)
	preload("res://src/presentation/photo_pay/photo_pay.gd").debrief(host)
	var frame=column.get_node_or_null(BEST_FRAME_NODE)
	if frame==null:return
	var pair:=BoxContainer.new();pair.name="DebriefPhotoPair";pair.vertical=host.size.x<host.size.y
	pair.add_theme_constant_override("separation",16)
	var lines:=VBoxContainer.new();lines.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation",8);pair.add_child(lines)
	var entries:Array=column.get_children().slice(start)
	column.add_child(pair)
	for node in entries:
		if node==frame:continue
		node.custom_minimum_size.x=0.;node.size_flags_horizontal=Control.SIZE_EXPAND_FILL;node.reparent(lines,false)
	frame.custom_minimum_size.x=minf(340.,host.size.x*.28)
	frame.reparent(pair,false)
static func merge_shots(host, key:String) -> void:
	var entry:Dictionary=host.recovered_evidence[key]
	var shots:Array=entry.get("shots",[]).duplicate(true)
	for shot in host.PhotoCapture.shots_for(host.sim.mission,key):
		if not shots.has(shot):shots.append(shot.duplicate(true))
	while shots.size()>6:
		var worst:=0
		for i in shots.size():
			if float(shots[i].q)+float(i)*0.002<float(shots[worst].q)+float(worst)*0.002:worst=i
		shots.remove_at(worst)
	if not shots.is_empty():entry["shots"]=shots

static func evidence_is_text(host, entry:Dictionary) -> bool:
	return entry.optical in preload("res://src/campaign/operation_catalog.gd").record_keys(true) or entry.optical in ["well_pattern","well_signature"]

# WP-34 rule, in one place: a lost or abandoned dive keeps its photographs as field records
# only on the easiest preset (the last of EASIER_ORDER); on every other preset they are lost
# with the dive. A won dive keeps them as always.
static func keeps_photos_after_loss(host) -> bool:
	var order:Array=preload("res://src/campaign/economy_table.gd").EASIER_ORDER
	return str(host.economy.get("preset","")) == str(order[order.size()-1])

# Callers (a live-dive capture, the gallery, either debrief) all land here. A dive still in
# progress retains nothing yet, so a later loss cannot have kept frames by accident; a
# lost dive retains only its photographs, and only when the rule says so.
static func retain_evidence(host) -> void:
	var outcome:String=host.sim.outcome
	if outcome=="won":collect(host,false)
	elif not outcome.is_empty() and keeps_photos_after_loss(host):collect(host,true)

# An abandoned dive (replaced by a new launch) never reaches a debrief; the launch guard calls this.
static func retain_abandoned(host) -> void:
	if host.active_started and host.sim.outcome.is_empty() and keeps_photos_after_loss(host):collect(host,true)

static func collect(host,photos_only:bool) -> void:
	for objective in host.sim.mission.objectives+host.PhotoCapture.peek(host.sim).get("studies",[]):
		if photos_only and not objective.has("photo_quality"):continue
		if objective.captured and objective.has("photo_quality"):
			var key="%d:%d"%[host.sim.mission.id,host.PhotoCapture.index_of(host.sim,objective)]
			if objective.photo_quality>=host.photo_records.get(key,{}).get("photo_quality",0):host.photo_records[key]={"photo_quality":objective.photo_quality,"photo_craft":objective.photo_craft,"photo_distance":objective.photo_distance}
		if objective.captured and objective.has("optical"):
			var previous:Dictionary=host.recovered_evidence.get(objective.optical,{})
			var earlier:Array=previous.get("shots",[])
			host.recovered_evidence[objective.optical]={"name":objective.name,"caption":objective.evidence,"optical":objective.optical}
			if not earlier.is_empty():host.recovered_evidence[objective.optical]["shots"]=earlier
			var best:Dictionary=previous if float(previous.get("photo_quality",-1))>float(objective.get("photo_quality",-1)) else objective
			for field in ["photo_quality","photo_craft","photo_distance"]:
				if best.has(field):host.recovered_evidence[objective.optical][field]=best[field]
			host._merge_shots(objective.optical)
	if photos_only:return
	var signature=host.sim.well_signature_evidence()
	if not signature.is_empty():host.recovered_evidence[signature.optical]=signature

# Lost-screen text. The photographs taken this dive, one line each, then their fate.
static func loss_photo_lines(host) -> String:
	var Pay=preload("res://src/presentation/photo_pay/photo_pay.gd")
	var rows:PackedStringArray=[]
	for r in Pay.records(host.sim.mission):
		var q:float=float(r.o.photo_quality)
		rows.append("%s · frame %d%% · grade %s"%[Pay.Photo.label(r.o).to_upper().substr(0,Pay.Table.RECORD_NAME_CHARS),roundi(q*100),Pay.Grade.letter(q)])
	if rows.is_empty():return ""
	return "PHOTOGRAPHS TAKEN THIS DIVE\n"+"\n".join(rows)
static func loss_note(host,photos:bool) -> String:
	var keep:=keeps_photos_after_loss(host)
	if photos:return ("Kept as field records on this difficulty." if keep else "Lost with the dive. Only the easiest difficulty keeps photographs after a loss.")+" Only successful extraction advances the campaign."
	return "Field records remain reviewable after loss or abandonment. Only successful extraction advances the campaign." if keep else "Photographs from a lost or abandoned dive are lost with it. Only successful extraction advances the campaign."

static func evidence_gallery(host, index: int,shot_index:int=-1,compare:bool=false) -> void:
	host._retain_evidence()
	if host.recovered_evidence.is_empty(): host._show_campaign(); return
	host.sim.paused=true; host.screen="evidence"; host._clear_menu()
	var keys=host.recovered_evidence.keys(); var entry=host.recovered_evidence[keys[index%keys.size()]]
	var shots:Array=entry.get("shots",[])
	var kind="PHOTOGRAPH" if not shots.is_empty() else ("ACOUSTIC" if host._evidence_is_text(entry) else ("HYDROPHONE" if entry.optical in ["blackwater_request","blackwater_reply"] else "OPTICAL"))
	host._menu_text("FIELD %s RECORDS / %d OF %d"%[kind,index+1,keys.size()],18)
	# Audit 091 F9: record navigation sits above the plate so it never needs a scroll;
	# NEWEST reaches the latest record in one tap instead of stepping through every older one.
	if keys.size()>1:
		var at_index:int=index%keys.size()
		var nav=HFlowContainer.new();nav.add_theme_constant_override("h_separation",8);nav.add_theme_constant_override("v_separation",8);host.panel_box.add_child(nav)
		for b in [host._button(nav,"PREVIOUS RECORD",func(): host._evidence_gallery((at_index-1+keys.size())%keys.size()),"previous_record"),
			host._button(nav,"NEXT RECORD",func(): host._evidence_gallery((at_index+1)%keys.size()),"next_record"),
			host._button(nav,"NEWEST RECORD",func(): host._evidence_gallery(keys.size()-1),"newest_record")]:
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		nav.get_child(2).disabled=at_index==keys.size()-1
	host._menu_text(entry.name,28)
	if not shots.is_empty():
		var best:=0
		for i in shots.size():
			if float(shots[i].q)>float(shots[best].q):best=i
		var at:int=best if shot_index<0 else clampi(shot_index,0,shots.size()-1)
		var plate_height:float=minf(300.0,host.size.y*(0.42 if not compare else 0.34))
		var row=HBoxContainer.new();row.add_theme_constant_override("separation",8);host.panel_box.add_child(row)
		var other:int=(at+1)%shots.size()
		for n in (2 if compare and shots.size()>1 else 1):
			var plate=host.PhotoView.Plate.new();plate.vm=host.PhotoView.from_shot(shots[at if n==0 else other]);plate.title="FRAME %d"%((at if n==0 else other)+1)
			plate.size_flags_horizontal=Control.SIZE_EXPAND_FILL;plate.custom_minimum_size=Vector2(0,plate_height);row.add_child(plate)
		host._menu_text(host._shot_report(shots[at],at,shots.size()),16)
		var learned:String=host._shot_findings(shots[at])
		if not learned.is_empty():host._menu_text(learned,17)
		if compare and shots.size()>1:host._menu_text(host._shot_difference(shots[at],shots[other],at,other),16)
		if shots.size()>1:
			host._button(host.panel_box,"NEXT FRAME",func(): host._evidence_gallery(index,(at+1)%shots.size(),compare),"next_shot")
			host._button(host.panel_box,"SINGLE FRAME" if compare else "COMPARE FRAMES",func(): host._evidence_gallery(index,at,not compare),"compare_shots")
	elif not host._evidence_is_text(entry) and preload("res://src/presentation/evidence_catalog.gd").IMAGES.has(entry.optical):
		var image=TextureRect.new(); image.texture=preload("res://src/presentation/evidence_catalog.gd").IMAGES[entry.optical]
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.custom_minimum_size=Vector2(0,minf(320,host.size.y*0.4)); host.panel_box.add_child(image)
	host._menu_text(entry.caption,19)
	host._show_photo_grade([entry])
	host._button(host.panel_box,"INTEL AND RESEARCH",host._intel_screen,"intel")
	host._button(host.menu_footer,"BACK TO OPERATIONS",host._show_campaign,"back"); host.menu_footer.show()
	host.call_deferred("_layout")

static func shot_report(host, shot:Dictionary,at:int,total:int) -> String:
	var seen:PackedStringArray=[]
	for mark in shot.frame.marks:
		if float(mark.q)>0:seen.append("%s %d%%"%[mark.label,roundi(float(mark.q)*100)])
	var how:="%s · %dm · aspect %d° · %s%s"%[shot.craft,roundi(float(shot.dist)),roundi(rad_to_deg(float(shot.aspect))),str(shot.mode).to_upper()," · flash" if shot.flash else ""]
	var water:="light %d%% · clarity %d%% · sharp %d%%"%[roundi(float(shot.light)*100),roundi(float(shot.clarity)*100),roundi(float(shot.sharp)*100)]
	return "FRAME %d OF %d · SINGLE-FRAME QUALITY %d%%%s\n%s\n%s\nRESOLVED: %s"%[at+1,total,roundi(float(shot.q)*100),"" if shot.get("usable",true) else ShutterTable.TEXT.unusable_review%str(shot.get("why",ShutterTable.TEXT.unusable_old)),how,water,", ".join(seen) if not seen.is_empty() else "nothing identifiable"]

static func shot_findings(host, shot:Dictionary) -> String:
	var lines:PackedStringArray=[]
	for f in shot.get("findings",[]):
		lines.append("%s · %s"%[str(f.kind).to_upper(),f.text])
	if lines.is_empty():return ""
	return "OBSERVED IN THIS FRAME · MARKED ON THE CHART\n"+"\n".join(lines)

static func shot_difference(host, a:Dictionary,b:Dictionary,ia:int,ib:int) -> String:
	var only_a:PackedStringArray=[];var only_b:PackedStringArray=[]
	for id in a.features:
		if id not in b.features:only_a.append(str(id))
	for id in b.features:
		if id not in a.features:only_b.append(str(id))
	var lines:PackedStringArray=["FRAME %d vs %d"%[ia+1,ib+1]]
	lines.append("QUALITY frame %d %d%% / frame %d %d%% · distance %dm / %dm · light %d%% / %d%% · clarity %d%% / %d%%"%[ia+1,roundi(float(a.q)*100),ib+1,roundi(float(b.q)*100),roundi(float(a.dist)),roundi(float(b.dist)),roundi(float(a.light)*100),roundi(float(b.light)*100),roundi(float(a.clarity)*100),roundi(float(b.clarity)*100)])
	lines.append("Better frame: %s"%("frame %d"%(ia+1) if float(a.q)>=float(b.q) else "frame %d"%(ib+1)))
	lines.append("Only in frame %d: %s"%[ia+1,", ".join(only_a) if not only_a.is_empty() else "none"])
	lines.append("Only in frame %d: %s"%[ib+1,", ".join(only_b) if not only_b.is_empty() else "none"])
	return "\n".join(lines)

static func intel_screen(host) -> void:
	host.sim.paused=true;host.screen="intel";host._clear_menu()
	host._menu_text("PHOTOGRAPHIC INTELLIGENCE",28)
	host._menu_text("Only film that comes home counts. Each entry is the best frame of that feature.",16)
	host._menu_text(host.PhotoIntel.detail(host.photo_intel),18)
	var pending:PackedStringArray=[]
	for item in host.PhotoIntel.PROJECTS:
		var p=host.PhotoIntel.PROJECTS[item]
		var have:=float(host.photo_intel.get(p.intel,{}).get("q",0.0))
		pending.append("%s %s · needs %s at %d%% (best %d%%)"%["CUT" if have>=p.q else "OPEN",preload("res://src/equipment/equipment_catalog.gd").ITEMS[item].name.to_upper(),host.PhotoIntel.label(p.intel),roundi(float(p.q)*100),roundi(have*100)])
	host._menu_text("CAMERA RESEARCH\n"+"\n".join(pending),17)
	host._button(host.menu_footer,"BACK TO FIELD RECORDS",func(): host._evidence_gallery(0),"back");host.menu_footer.show()
	host.call_deferred("_layout")
