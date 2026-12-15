extends RefCounted
const Names=preload("res://src/names.gd")
# Campaign economy data and master switch (AI-DESIGNED numbers, Pat to tune).
# Seam: economy.gd reads every price, income and preset here; glass_research.gd reads only
# `enabled`. Revert: set enabled=false. Launches become free, research is automatic again,
# hulls and chassis are all offered, and the panel hides. Saved economy fields are ignored.
static var enabled=true
const RES=["scrap","cells","alloy"]
const NAMES={"scrap":"SCRAP","cells":"CELLS","alloy":"ALLOY"}
# WP-109 (root): the name for an amount of one ("1 CELL", not "1 CELLS"); scrap and alloy read the same either way.
const NAMES_ONE={"cells":"CELL"}
const ORDER=["standard","accessible","survival"]
# cost: price multiplier; income: salvage multiplier; floor: lowest condition a dive can leave
# a craft at; replenish: supplies refill and craft mend between operations.
const PRESETS={
 "standard":{"name":"STANDARD","cost":1.0,"income":1.0,"floor":60,"replenish":false,"note":"Costs persist. Wear and wrecks are recoverable."},
 "accessible":{"name":"ACCESSIBLE","cost":0.5,"income":1.0,"floor":100,"replenish":true,"note":"Supplies refill and craft mend between operations."},
 "survival":{"name":"SURVIVAL","cost":1.5,"income":0.6,"floor":30,"replenish":false,"note":"Heavy attrition. Lean income, dear repairs."}
}
const START={"scrap":8,"cells":10,"alloy":0}
const REFILL={"scrap":8,"cells":8,"alloy":2}
const CAP=99
# Salvage after a dive. Recovered modules add scrap each; a new alien artifact adds alloy.
# Pat, 11 Dec 2026 9:12 PM ET ("Yes to all", review item 2): a first-time win pays 1 alloy.
const INCOME={"first":{"scrap":3,"cells":2,"alloy":1},"replay":{"scrap":1,"cells":1,"alloy":0},"lost":{"scrap":0,"cells":1,"alloy":0},
 "module_scrap":2,"artifact_alloy":3}
# Gemini, 12 Dec 2026, each behind its Settings > BALANCE TESTS switch (Pat, 14 Dec 2026, "toggles in options where
# they differ"; off is the game as it was): bonus salvage for grade A/B photos on first wins, and free refits on
# Standard and Accessible (Survival and Ironman keep refit costs).
const PHOTO_GRADE_BONUS={"A":{"scrap":2,"alloy":1},"B":{"scrap":1,"alloy":0},"C":{"scrap":0,"alloy":0}}
static func photo_grade_bonus()->bool:return preload("res://src/simulation/balance_toggles.gd").on("test_photo_grade_bonus")
static func standard_free_refit()->bool:return preload("res://src/simulation/balance_toggles.gd").on("test_free_refits")
# Manufacturing: scrap = BASE + power of the fitting; alien-derived fittings also take alloy.
const ITEM_BASE_SCRAP=2
# AI-DESIGNED standard drone manufacturing price; same price for either bay/chassis.
const DRONE_PRICE={"scrap":4,"cells":2}
const ALIEN=["quietus_pressure_sleeve","drone_traction_yoke","quietus_prism","quietus_decoder","quietus_wellhead_seal","drone_choir_tuner"]
# Per-item price overrides keyed by item id, e.g. {"photo_flash":{"scrap":3}}.
const RESEARCH_COST={"alloy":2}
const REFINE={"scrap":6,"alloy":1}
# Hull and chassis entitlements: bought with alloy, or granted by research of a recipe target.
const UNLOCK_PRICE={"hull:quiet":{"alloy":4},"hull:fast":{"alloy":4},"chassis:scout":{"alloy":2},"chassis:heavy":{"alloy":2},
 "chassis:endurance":{"alloy":2}}
const REPAIR_HULL_PER_STEP=25
const TARGETS=Names.CRAFT_IDS
const LABELS={Names.CRAFT_QUIETUS:"QUIETUS HULL",Names.CRAFT_DRONE_A:"DRONE A",Names.CRAFT_DRONE_B:"DRONE B"}

# 110 AI-DESIGNED bounded setup controls. Starting stock scales START (alloy stays zero).
# Preset price applies first; repair is an additional multiplier for repairs ONLY.
const ADVANCED={"repair":{"min":0.5,"max":2.0,"step":0.25,"default":1.0},
 "income":{"min":0.5,"max":2.0,"step":0.25,"default":1.0},
 "start":{"min":0.0,"max":3.0,"step":0.5,"default":1.0}}
const EASIER_ORDER=["survival","standard","accessible"]
