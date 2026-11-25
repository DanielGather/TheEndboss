class_name ArenaFloorTilesConfig
extends Resource
## Welche Kachel des Atlas zu welcher Zelle eines `ArenaFloor` gehört (PRD Boss4_Archivar,
## Abschnitt 8.2). Kacheln sind (Spalte, Zeile) im Atlas, 0-basiert.

@export_group("Boden")
## Varianten der Steinplatte.
@export var floor_tiles: Array[Vector2i] = []
## Platten mit Riss.
@export var crack_tiles: Array[Vector2i] = []
## Anteil der Platten mit Riss (0 bis 1).
@export var crack_share: float = 0.1
## Platten mit matter Rune.
@export var rune_tiles: Array[Vector2i] = []
## Anteil der Platten mit Rune (0 bis 1).
@export var rune_share: float = 0.03
## Zeile der ausgebrochenen Ränder; die Spalte ist die Maske (Nord 1, Ost 2, Süd 4, West 8).
@export var rim_row: int = 1

@export_group("Abgrund")
## Varianten der Leere.
@export var void_tiles: Array[Vector2i] = []
## Abgrund direkt unter einer Platte.
@export var void_edge_tiles: Array[Vector2i] = []

@export_group("Wände")
## Erste Zeile der Wände; Wand m beginnt bei ((m % 4) · 4, Zeile + m ÷ 4).
@export var wall_row: int = 3
## Erste Zeile der Wände, durch die man blinken kann.
@export var blink_wall_row: int = 7
## Obere Hälften der Regale; die untere liegt rechts daneben.
@export var shelf_tiles: Array[Vector2i] = [Vector2i(8, 2), Vector2i(10, 2), Vector2i(12, 2)]

@export_group("Auswahl")
## Startwert der Auswahl der Varianten; gleicher Wert, gleicher Boden.
@export var variant_seed: int = 1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var tiles: Dictionary[String, Array] = {
		"floor_tiles": floor_tiles,
		"crack_tiles": crack_tiles,
		"rune_tiles": rune_tiles,
		"void_tiles": void_tiles,
		"void_edge_tiles": void_edge_tiles,
	}
	for list_name in tiles:
		if tiles[list_name].is_empty():
			problems.append("%s ist leer." % list_name)
	problems.append_array(ConfigChecks.find_range_problems("crack_share", crack_share, 0.0, 1.0))
	problems.append_array(ConfigChecks.find_range_problems("rune_share", rune_share, 0.0, 1.0))
	if crack_share + rune_share > 1.0:
		problems.append("crack_share und rune_share sind zusammen größer als 1.")
	if shelf_tiles.is_empty():
		problems.append("shelf_tiles ist leer.")
	if mini(wall_row, blink_wall_row) < 0:
		problems.append("wall_row und blink_wall_row müssen mindestens 0 sein.")
	if rim_row < 0:
		problems.append("rim_row muss mindestens 0 sein (ist %d)." % rim_row)
	return problems
