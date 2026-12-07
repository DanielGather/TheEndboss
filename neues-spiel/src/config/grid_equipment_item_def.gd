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
	FRAME,
}

@export_group("Ausrüstung")
## Art der Ausrüstung (Kopf, Schultern, ...). Pflicht.
@export var equipment_slot: EquipmentSlot = EquipmentSlot.UNSET
## Form im Raster. Pflicht, siehe `ItemShape`.
@export var shape: ItemShape
## Flache Stat-Boni, solange das Item im aktiven Raster liegt. Pflicht. Alle acht Werte stehen
## einzeln im Block, 0 = kein Effekt.
@export var stats: StatBlock
## Nur bei einem Rahmen (Juwelier): seine Boni. Dann muss die Form Bonusfelder (O) haben, und ohne
## Rahmen darf sie keine haben. Leer = normale Ausrüstung.
@export var frame: FrameDef
## Feste Zahl der Sockel für Relikte (PRD_Sockel_Praegen 5.1); -1 = die Regel der
## `SocketConfig` (nach Art und Qualität).
@export var socket_override: int = -1
## Nur bei einem Unikat (PRD Boss-Ressourcen und Unikate 5.1): sein fester Effekt und Preis. Das
## Stück würfelt dann nur den Grundwert, keine Affixe. Leer = gewöhnliche Ausrüstung.
@export var unique: UniqueItemDef


func get_shape() -> ItemShape:
	return shape


func validate() -> Array[String]:
	var problems := super.validate()
	if equipment_slot == EquipmentSlot.UNSET:
		problems.append("equipment_slot fehlt.")

	if shape == null:
		problems.append("shape fehlt.")
	else:
		for shape_problem in shape.validate():
			problems.append("shape: %s" % shape_problem)
		if shape.validate().is_empty():
			problems.append_array(_find_frame_problems())

	if stats == null:
		problems.append("stats fehlt.")
	else:
		for stats_problem in stats.validate():
			problems.append("stats: %s" % stats_problem)
	if unique != null:
		for unique_problem in unique.validate():
			problems.append("unique: %s" % unique_problem)
	return problems


## Ist das ein Unikat (PRD Boss-Ressourcen und Unikate 5.1)?
func is_unique() -> bool:
	return unique != null


## Rahmen und Form gehören zusammen: Ein Rahmen braucht Bonusfelder, eine normale Ausrüstung hat
## keine.
func _find_frame_problems() -> Array[String]:
	var problems: Array[String] = []
	if frame == null:
		if shape.has_bonus_cells():
			problems.append("shape hat Bonusfelder (O), aber frame fehlt.")
		return problems

	if not shape.has_bonus_cells():
		problems.append("frame ist gesetzt, aber shape hat keine Bonusfelder (O).")
	for frame_problem in frame.validate():
		problems.append("frame: %s" % frame_problem)
	return problems
