class_name GridEquipmentItemDef
extends ItemDef
## Ausrüstung: liegt im Raster, deshalb sind Form (`shape`) und Stat-Boni (`stats`) Pflichtfelder
## (GridEquipmentItemDef in items.config.ts, Stats aus equipment.config.ts). Ein Item ohne Form
## ließe sich nicht platzieren; `validate()` meldet es, bevor es soweit kommt.

## Art der Ausrüstung, wie sie die Schmiede in der Rezeptkarte anzeigt. Reine Einteilung: Ob und
## wo ein Item wirkt, bestimmt seine Lage im aktiven Raster, nicht diese Art. `UNSET` ist nur der
## Ausgangswert einer neuen Ressource und wird von `validate()` abgelehnt.
enum EquipmentSlot {
	UNSET,
	HEAD,
	CHEST,
	LEGS,
	WEAPON,
	SHOULDERS,
	HANDS,
	FEET,
	NECK,
	RING,
}

@export_group("Ausrüstung")
## Art der Ausrüstung (Kopf, Schultern, ...). Pflicht.
@export var equipment_slot: EquipmentSlot = EquipmentSlot.UNSET
## Form im Raster. Pflicht, siehe `ItemShape`.
@export var shape: ItemShape
## Flache Stat-Boni, solange das Item im aktiven Raster liegt. Pflicht. Alle acht Werte stehen
## einzeln im Block, 0 = kein Effekt.
@export var stats: StatBlock


func validate() -> Array[String]:
	var problems := super.validate()
	if equipment_slot == EquipmentSlot.UNSET:
		problems.append("equipment_slot fehlt.")

	if shape == null:
		problems.append("shape fehlt.")
	else:
		for shape_problem in shape.validate():
			problems.append("shape: %s" % shape_problem)

	if stats == null:
		problems.append("stats fehlt.")
	else:
		for stats_problem in stats.validate():
			problems.append("stats: %s" % stats_problem)
	return problems
