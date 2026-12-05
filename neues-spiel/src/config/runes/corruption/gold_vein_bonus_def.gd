class_name GoldVeinBonusDef
extends CorruptionBonusDef
## Goldader (PRD Barriere/Schwarzglut/Verderben 6.4 und 6.5): Krits des Zaubers lassen mit einer
## Chance eine Gold-Kugel fallen (`RuneCorruptionConfig.gold_orb`), nur im Dungeon. Das
## eingesammelte Gold wird am Ende des Laufs gebucht.

@export_group("Goldader")
## Chance je Krit auf eine Gold-Kugel in Prozent (über 0, höchstens 100). Beispiel: 5.
@export var drop_chance_percent: float = 5.0


func add_to(shape: CorruptionShape, _element: Element.Kind) -> void:
	shape.gold_chance = minf(1.0, shape.gold_chance + drop_chance_percent / 100.0)


func get_placeholder_values() -> Dictionary[String, String]:
	return {"percent": _format(drop_chance_percent)}


func validate() -> Array[String]:
	var problems := super()
	problems.append_array(
		_find_positive_percent_problems("drop_chance_percent", drop_chance_percent)
	)
	if drop_chance_percent > 100.0:
		problems.append(
			"drop_chance_percent darf höchstens 100 sein (ist %s)." % drop_chance_percent
		)
	return problems
