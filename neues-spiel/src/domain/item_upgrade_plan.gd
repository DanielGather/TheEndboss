class_name ItemUpgradePlan
extends Outcome
## Erfolg von `ItemUpgrade.plan_item_upgrade` (ItemUpgradePlan mit `ok: true` in itemUpgrade.ts):
## Diese Item-Instanz darf jetzt eine Stufe aufsteigen. Nur mit einem solchen Plan lässt sich
## `ItemUpgrade.apply_item_upgrade` aufrufen.

## Instanz-ID des Items, das verbessert wird.
var instance_id: String
## ID des Items (siehe `ItemDef.id`).
var item_id: String
## Die Stufe nach dem Verbessern (mindestens 1).
var new_level: int
## Der Schritt, der verbraucht wird: Kosten und Stärke.
var step: ItemUpgradeStepDef


func _init() -> void:
	super(true, "", "")


static func create(
	upgraded_instance_id: String,
	upgraded_item_id: String,
	level_after_upgrade: int,
	upgrade_step: ItemUpgradeStepDef
) -> ItemUpgradePlan:
	assert(
		level_after_upgrade >= 1, "Die neue Stufe muss mindestens 1 sein: %d" % level_after_upgrade
	)
	var plan := ItemUpgradePlan.new()
	plan.instance_id = upgraded_instance_id
	plan.item_id = upgraded_item_id
	plan.new_level = level_after_upgrade
	plan.step = upgrade_step
	return plan
