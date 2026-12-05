class_name MasteryGlyphLayout
extends Resource
## Die Optik eines Talentbaums als Glyphe (PRD Feuerball-Talentbaum 8.2): wo jeder Knoten sitzt,
## frei im Inspector verschiebbar. Die Positionen sind Anteile der Fläche der Glyphe (0 bis 1).
## Der Baum wächst von oben (Startknoten) nach unten. Die Pfeile zwischen Talenten folgen aus
## `MasteryNodeDef.required_node_ids`; hier stehen nur die vom Startknoten und zu leeren Plätzen.
##
## Nummern der Knoten in `connections`: 0 = Startknoten, danach alle Optionen Rang für Rang, danach
## die leeren Plätze.

@export_group("Knoten")
## Der Startknoten (die Fähigkeit selbst), als Anteil der Glyphe. Beispiel: Vector2(0.5, 0.05).
@export var root_position: Vector2 = Vector2(0.5, 0.05)
## Position je Rang und Option, als Anteil der Glyphe: `positions[2][1]` = Rang 3, Option B. Je Rang
## so viele Einträge wie Optionen. Beispiel: Vector2(0.5, 0.9) = mittig, unten.
@export var positions: Array[PackedVector2Array] = []
## Leere Plätze für künftige Talente, als Anteil der Glyphe.
@export var placeholder_positions: PackedVector2Array = PackedVector2Array()

@export_group("Verbindungen")
## Pfeile von Knoten x zu Knoten y (Nummern siehe oben). Beispiel: Vector2i(0, 1) = vom Startknoten
## zur ersten Option von Rang 1.
@export var connections: Array[Vector2i] = []

@export_group("Farben")
## Rahmen und Leuchten eines gewählten Knotens (Akzentfarbe des Zaubers, Regel 14). Der Feuerball:
## Feuerfarbe.
@export var chosen_color: Color = Color(1.0, 0.45, 0.1, 1.0)
## Rahmen eines wählbaren (pulsierenden) Knotens.
@export var available_color: Color = Color(1.0, 0.82, 0.4, 1.0)
## Pfeil von einem gewählten zu einem wählbaren Knoten.
@export var line_open_color: Color = Color(0.85, 0.66, 0.3, 1.0)
## Pfeil zwischen gewählten Knoten.
@export var line_active_color: Color = Color(1.0, 0.55, 0.15, 1.0)

@export_group("Hintergrund")
## Hintergrundbild der Glyphe (z. B. eine Flammenform); leer = nur Linien und Kreise.
@export var background_texture: Texture2D
## Material für den Hintergrund des ganzen Fensters (Glut-Shader); leer = kein Hintergrund.
@export var background_material: Material


## Alle Positionen in der Reihenfolge der Nummern in `connections`.
func get_all_positions() -> PackedVector2Array:
	var all_positions := PackedVector2Array([root_position])
	for rank_positions in positions:
		all_positions.append_array(rank_positions)
	all_positions.append_array(placeholder_positions)
	return all_positions


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob die Zahl der Positionen zu den Rängen
## passt, prüft der Baum (`AbilityMasteryTreeDef`).
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_find_position_problems("root_position", root_position))
	for rank_index in positions.size():
		for option_index in positions[rank_index].size():
			problems.append_array(
				_find_position_problems(
					"positions[%d][%d]" % [rank_index, option_index],
					positions[rank_index][option_index]
				)
			)
	for slot_index in placeholder_positions.size():
		problems.append_array(
			_find_position_problems(
				"placeholder_positions[%d]" % slot_index, placeholder_positions[slot_index]
			)
		)
	var node_count := get_all_positions().size()
	for connection in connections:
		var is_known := (
			mini(connection.x, connection.y) >= 0 and maxi(connection.x, connection.y) < node_count
		)
		if not is_known or connection.x == connection.y:
			problems.append(
				"connections: %s verbindet nicht zwei der %d Knoten." % [connection, node_count]
			)
	return problems


func _find_position_problems(property_name: String, position: Vector2) -> Array[String]:
	if Rect2(0.0, 0.0, 1.0, 1.0).grow(0.00001).has_point(position):
		return [] as Array[String]
	return ["%s muss zwischen (0, 0) und (1, 1) liegen." % property_name] as Array[String]
