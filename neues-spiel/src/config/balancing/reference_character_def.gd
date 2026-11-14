class_name ReferenceCharacterDef
extends Resource
## Eine fest beschriebene Beispielfigur für die Balancing-Leiter (PRD Balancing-Leiter 10):
## Ausrüstung, verteilte Meilenstein-Punkte und gewählte Talente des Feuerballs. Aus ihr rechnet
## `ReferenceCharacterCalc` Endwerte, Spielerstärke und die Aufteilung nach Quelle, ohne
## Spielstand. Rahmen (Juwelier) gehören nicht hinein: Ihr Bonus hängt von der Lage im Raster ab.

@export_group("Anzeige")
## Name in der Dev-Tabelle. Beispiel: "Warlock-Set".
@export var display_name: String = ""

@export_group("Ausrüstung")
## Die angelegten Teile (leer = ohne Ausrüstung).
@export var gear: Array[ReferenceGearDef] = []

@export_group("Meilensteine")
## Verteilte Meilenstein-Punkte je Charakterwert (fehlend = 0). Beispiel: Angriffsschaden 2,
## Leben 1.
@export var milestone_points: Dictionary[Stats.StatKey, int] = {}

@export_group("Talente")
## IDs der gewählten Talent-Knoten des Feuerballs (höchstens einer je Rang). Beispiel:
## [&"fireball_glutkraft", &"fireball_brand"].
@export var talent_node_ids: Array[StringName] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob Items und Knoten existieren, prüft
## `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if display_name.strip_edges().is_empty():
		problems.append("display_name fehlt.")
	for gear_index in gear.size():
		if gear[gear_index] == null:
			problems.append("gear[%d] fehlt." % gear_index)
			continue
		for gear_problem in gear[gear_index].validate():
			problems.append("gear[%d]: %s" % [gear_index, gear_problem])
	for stat in milestone_points:
		if milestone_points[stat] < 0:
			problems.append(
				(
					"milestone_points[%s] muss mindestens 0 sein (ist %d)."
					% [Stats.StatKey.keys()[stat], milestone_points[stat]]
				)
			)
	return problems


## Die Summe der verteilten Meilenstein-Punkte.
func get_milestone_point_total() -> int:
	var total := 0
	for stat in milestone_points:
		total += milestone_points[stat]
	return total
