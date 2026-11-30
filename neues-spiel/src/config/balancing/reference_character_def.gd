class_name ReferenceCharacterDef
extends Resource
## Eine fest beschriebene Beispielfigur für die Balancing-Leiter (PRD Balancing-Leiter 10):
## Ausrüstung, vergebene Knoten des Passivbaums und gewählte Talente des Feuerballs. Aus ihr rechnet
## `ReferenceCharacterCalc` Endwerte, Spielerstärke und die Aufteilung nach Quelle, ohne
## Spielstand. Rahmen haben eine Lage im aktiven Raster, die Teile dann auch (ihr Bonus hängt davon
## ab, PRD_Rahmen_Umrandung 6).

@export_group("Anzeige")
## Name in der Dev-Tabelle. Beispiel: "Mittleres Gear".
@export var display_name: String = ""

@export_group("Ausrüstung")
## Die angelegten Teile (leer = ohne Ausrüstung).
@export var gear: Array[ReferenceGearDef] = []

@export_group("Rahmen")
## Die Rahmen im aktiven Raster mit Typ und Lage (leer = keine Rahmen).
@export var frames: Array[ReferenceFrameDef] = []

@export_group("Stab und Runen")
## Der Stab im aktiven Raster (`ItemDef.id`). Leer = die Figur trägt keinen Stab und zählt ohne
## die Quelle „Stab und Runen“. Beispiel: "deathknight_staff".
@export var staff_item_id: String = ""
## Die Qualität des Stabs (`ItemQuality.Tier`, 0 = Normal); ab Meisterwerk ein Runenplatz mehr.
@export var staff_quality: int = 0
## Die Fertigkeits-Rune im Stab. Leer = die Starter-Rune der `StaffConfig`.
@export var skill_rune_id: StringName = &""
## Die Unterstützungs-Runen in der Reihenfolge der Runenplätze (höchstens so viele, wie der Stab
## Plätze hat).
@export var support_runes: Array[ReferenceRuneDef] = []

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
	for frame_index in frames.size():
		if frames[frame_index] == null:
			problems.append("frames[%d] fehlt." % frame_index)
			continue
		for frame_problem in frames[frame_index].validate():
			problems.append("frames[%d]: %s" % [frame_index, frame_problem])
	for rune_index in support_runes.size():
		if support_runes[rune_index] == null:
			problems.append("support_runes[%d] fehlt." % rune_index)
			continue
		for rune_problem in support_runes[rune_index].validate():
			problems.append("support_runes[%d]: %s" % [rune_index, rune_problem])
	return problems
