class_name SpaceUpgradePlan
extends Outcome
## Erfolg von `SpaceUpgrade.plan_upgrade`: Dieser Container darf auf diese Stufe.

## `ContainerIds.STORAGE` oder die Instanz-ID der Tasche.
var container_id: String
## Die Stufe danach.
var level_after: int
## Was sie kostet.
var price: int


func _init() -> void:
	super(true, "", "")


static func create(upgraded_id: String, next_level: int, gold_price: int) -> SpaceUpgradePlan:
	var plan := SpaceUpgradePlan.new()
	plan.container_id = upgraded_id
	plan.level_after = next_level
	plan.price = gold_price
	return plan
