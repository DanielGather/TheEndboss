class_name ReferenceCharacterDef
extends Resource
## Eine fest beschriebene Beispielfigur für die Balancing-Leiter (PRD Balancing-Leiter 10):
## Ausrüstung, vergebene Knoten des Passivbaums und gewählte Talente des Feuerballs. Aus ihr rechnet
## `ReferenceCharacterCalc` Endwerte, Spielerstärke und die Aufteilung nach Quelle, ohne
## Spielstand. Rahmen (Juwelier) gehören nicht hinein: Ihr Bonus hängt von der Lage im Raster ab.

@export_group("Anzeige")
## Name in der Dev-Tabelle. Beispiel: "Mittleres Gear".
@export var display_name: String = ""

@export_group("Ausrüstung")
## Die angelegten Teile (leer = ohne Ausrüstung).
@export var gear: Array[ReferenceGearDef] = []

@export_group("Passivbaum")
## Die vergebenen Knoten des Passivbaums (ohne den Start, zusammenhängend). Beispiel:
## ["glut:path:0", "glut:path:1"].
@export var passive_nodes: PackedStringArray = PackedStringArray()

@export_group("Talente")
## IDs der gewählten Talent-Knoten des Feuerballs (höchstens einer je Rang). Beispiel:
## [&"fireball_glutkraft", &"fireball_brand"].
@export var talent_node_ids: Array[StringName] = []


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob Items, Talente und Knoten des Baums
## existieren, prüft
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
	return problems
