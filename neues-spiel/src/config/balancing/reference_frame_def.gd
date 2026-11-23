class_name ReferenceFrameDef
extends Resource
## Ein Rahmen einer Referenzfigur (PRD_Rahmen_Umrandung 6, Daniel 23.11.2026): welcher Rahmen, mit
## welchem Typ und wo im aktiven Raster. Seine Fläche verstärkt die Teile der Figur, die ganz darin
## liegen. Ob Item und Typ existieren, prüft `GameContent`.

@export_group("Rahmen")
## ID des Rahmens. Beispiel: "copper_octagon_frame".
@export var item_id: String = ""
## ID des Typs aus `frame_types.tres`. Beispiel: "wucht".
@export var type_id: String = ""

@export_group("Lage im aktiven Raster")
## Spalte der linken oberen Ecke des Rahmens (darf negativ sein: der Rahmen ragt hinaus).
@export var column: int = 0
## Zeile der linken oberen Ecke des Rahmens (darf negativ sein).
@export var row: int = 0
## Drehung in Vierteldrehungen im Uhrzeigersinn (0 bis 3).
@export_range(0, 3) var rotation_quarter_turns: int = 0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if item_id.strip_edges().is_empty():
		problems.append("item_id fehlt.")
	if type_id.strip_edges().is_empty():
		problems.append("type_id fehlt.")
	if rotation_quarter_turns < 0 or rotation_quarter_turns > 3:
		problems.append(
			"rotation_quarter_turns muss 0 bis 3 sein (ist %d)." % rotation_quarter_turns
		)
	return problems
