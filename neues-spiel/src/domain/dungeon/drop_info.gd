class_name DropInfo
extends RefCounted
## Ein Drop für die Info-Box: das Item, die höchste Chance, die kleinste und größte Menge und die
## Gegner, die es fallen lassen. Gleiche Items mehrerer Gegner werden hier zusammengefasst. Nur
## während des Bauens von `DungeonInfoBuilder` verändert.

## ID des Items.
var item_id: String
## Die höchste Chance unter den Quellen, 0 bis 1.
var chance: float = 0.0
## Die kleinste Menge unter den Quellen.
var quantity_min: int = 0
## Die größte Menge unter den Quellen.
var quantity_max: int = 0
## Die Namen der Gegner, die es fallen lassen (jeder einmal).
var source_names: Array[String] = []


static func create(drop_item_id: String) -> DropInfo:
	var info := DropInfo.new()
	info.item_id = drop_item_id
	return info


## Nimmt einen Drop eines Gegners auf; `boost` ist der Zuschlag der Stufe (`null` = keiner).
func add_source(enemy: EnemyDef, drop: ItemDropDef, boost: DropChanceBoost = null) -> void:
	var is_first := source_names.is_empty()
	chance = maxf(chance, EnemyDrops.get_chance_percent(drop, boost) / 100.0)
	quantity_min = drop.quantity_min if is_first else mini(quantity_min, drop.quantity_min)
	quantity_max = drop.quantity_max if is_first else maxi(quantity_max, drop.quantity_max)
	if not source_names.has(enemy.display_name):
		source_names.append(enemy.display_name)
