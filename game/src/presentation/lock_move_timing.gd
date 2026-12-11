extends RefCounted
# What each counter-move on the lock card does about THIS lock, from the simulation's own rules, so a move that
# cannot land before the lock completes is visible before it is tapped (critic 14 Nov: a decoy was launched with
# 0.1 s left on a lock and Quietus was lost). Presentation only: the moves stay allowed and nothing is changed.
#   silent  takes effect at once (the craft's sight radius shrinks the same step), and ends the lock only if the
#           Siren is beyond the silent sight distance (photo_pricing_table.gd SIREN_SIGHT_SILENT, widened by Hunt).
#   emp     takes effect at once: every Siren in range loses its lock (weapon_orders.gd; the card lists it only
#           when the Siren is in range).
#   decoy   WP-137 (Pat, 15 Nov 2026): a decoy dropped where the locking Siren hears it ends the lock at once and the
#           Siren turns to the decoy (weapon_orders.gd, simulation.gd decoy_lock_breakers). move_list offers it only
#           when such a drop point exists in reach.
const Words=preload("res://src/presentation/hud_words.gd")
const Pricing=preload("res://src/simulation/photo_pricing/photo_pricing_table.gd")
const HuntPressure=preload("res://src/simulation/hunt_pressure/hunt_pressure.gd")
const BalanceToggles=preload("res://src/simulation/balance_toggles.gd") # Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7)
# Seconds from the tap until the move takes effect, by order. A move not listed never ends a lock.
const DELAY={"silent": 0.0, "emp": 0.0, "decoy": 0.0}
# The moves worth offering against a lock that is running: a move not in DELAY cannot end it, so the card does not list it.
static func useful(moves:Array)->Array:
	return moves.filter(func(m):return DELAY.has(str(m.order)))
# {"line": the second line of the move's button, "in_time": whether the move can end the lock before it completes}.
# row is one of ThreatRead.lock_rows(); move is one of its "moves".
static func read(sim,row:Dictionary,move:Dictionary)->Dictionary:
	var order:String=str(move.order)
	if not DELAY.has(order):return {"line":Words.TEXT.move_decoy,"in_time":false}
	if order=="decoy":return {"line":Words.TEXT.move_decoy,"in_time":true} # WP-137: it ends the lock the step it lands
	if order=="silent":
		var near:float=Pricing.SIREN_SIGHT_SILENT*HuntPressure.scale(sim.mission)
		if sim.units[int(row.craft)].pos.distance_to(row.siren_pos)<near:
			return {"line":Words.TEXT.move_close%roundi(near),"in_time":false}
	var delay:float=float(DELAY[order])
	# Pat, 10 Dec 2026 ("Yes to all ... toggles in the menu", side by side item 7): with sight following real speed, silent only shrinks sight as the hull slows
	# from its present speed to silent speed (simulation.gd brakes at 42 m/s per second, AllStop.decel).
	if order=="silent" and BalanceToggles.on(BalanceToggles.SIGHT_BY_SPEED) and int(row.craft)==0:
		delay=maxf(0.0,sim.propulsion_speed(sim.units[0])-BalanceToggles.SILENT_SPEED)/42.0
	if delay>=float(row.remaining):return {"line":Words.TEXT.move_after%delay,"in_time":false}
	return {"line":Words.TEXT.move_now if delay<=0.0 else Words.TEXT.move_after%delay,"in_time":true}
