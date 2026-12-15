extends RefCounted
const Names=preload("res://src/names.gd")
# AI-DESIGNED expedition budgets. Revert enabled=false and remove the mode entry.
# Reuse the six standalone recon operations; never rewrite enemies or campaign data.
static var enabled=true
const POOL=[0,1,2,3,4,5]
# Gemini, 12 Dec 2026, behind Settings > BALANCE TESTS "EXPEDITIONS IN 4 REGIONS" (Pat, 14 Dec 2026, toggles where they
# differ): Shelf (0-5), Glass Reach (14-16), Iron Choir (22-23), Calder Trench (32-33).
const WIDE_POOL=[0,1,2,3,4,5,14,15,16,22,23,32,33]
static func wide()->bool:return preload("res://src/simulation/balance_toggles.gd").on("test_wide_expeditions")
const LOADOUTS=[Names.LOADOUT_ENDURANCE,Names.LOADOUT_SURVEY,Names.LOADOUT_EMP]
const SCARCITY=["supplied","limited","scarce"]
const TOOLS=["emp","decoy","recon","knock","sonobuoy","silt_screen","hull_patch","relay_buoy"]
const RESUPPLY=[2,1,0]
const MAX_SEED=2147483647
const FieldTools=preload("res://src/equipment/field_tools.gd")
static func stock(loadout:String,scarcity:int)->Dictionary:
	var counts={}
	for key in TOOLS:counts[key]=maxi(0,FieldTools.loadout_count(key,loadout)-scarcity)
	return counts
