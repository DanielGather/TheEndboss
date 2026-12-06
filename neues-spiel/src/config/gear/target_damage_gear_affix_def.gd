class_name TargetDamageGearAffixDef
extends GearAffixDef
## Ein Affix, der den Schaden gegen eine Art von Ziel erhöht (gegen Elite und Bosse, gegen normale
## Gegner). Er wird zu einer `TargetKindDamageRule`. Die Bereiche stehen in Prozent (2 = 2 %).

@export_group("Ziele")
## Gilt gegen normale Gegner.
@export var applies_to_normal: bool = false
## Gilt gegen Elite-Gegner.
@export var applies_to_elite: bool = false
## Gilt gegen Bosse.
@export var applies_to_boss: bool = false


func validate() -> Array[String]:
	var problems := super.validate()
	if not (applies_to_normal or applies_to_elite or applies_to_boss):
		problems.append("Mindestens eine Zielart muss gewählt sein.")
	return problems
