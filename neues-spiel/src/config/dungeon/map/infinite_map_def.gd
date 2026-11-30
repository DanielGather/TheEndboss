class_name InfiniteMapDef
extends Resource
## Eine unendliche Karte (PRD_Dungeon2_Friedhof 3.2, Wunsch von Daniel vom 29.11.2026: „man kann
## permanent in eine Richtung laufen“). Ein Dungeon mit Karte spielt in einem Spielbereich, der mit
## der Figur mitläuft (`PlayArea`); die Kamera folgt der Figur. Der Boden ist ein Kachelraster aus
## einem nahtlosen Grundmuster mit Varianten (gleiche Ränder, anderes Inneres), die Deko wird je
## Chunk aus dem Seed des Laufs gewürfelt (`MapChunkPlanner`): gleich, wenn man zurückläuft, in
## jedem Lauf anders. Ohne Karte (`DungeonDef.map` leer) ist der Dungeon eine feste Arena.

@export_group("Boden")
## Das Kachelset des Bodens (Quelle 0: Grundmuster in den ersten `base_period_cells.y` Zeilen, jede
## Variante als weiterer Block gleicher Höhe darunter).
@export var tile_set: TileSet
## Seitenlänge einer Kachel in Einheiten (wie im Kachelset).
@export var tile_size_px: int = 128
## Nach wie vielen Kacheln sich das Grundmuster wiederholt (Spalten, Zeilen).
@export var base_period_cells: Vector2i = Vector2i(8, 8)
## Wie viele Blöcke das Kachelset hat (1 = nur das Grundmuster).
@export var variant_count: int = 3
## Chance in Prozent, dass eine Kachel eine Variante statt des Grundmusters zeigt.
@export_range(0.0, 100.0, 0.1) var variant_chance_percent: float = 45.0
## Ebene des Bodens (unter Leichen und Deko).
@export var ground_z_index: int = -1000

@export_group("Deko")
## Seitenlänge eines Chunks in Einheiten: so groß ist das Feld, für das die Deko auf einmal
## gewürfelt wird.
@export var chunk_size_px: int = 1024
## Die Arten Deko.
@export var decorations: Array[MapDecorationDef] = []
## Ebene der flachen Deko (über dem Boden, unter Leichen und Leuchtkreisen).
@export var flat_z_index: int = -900
## Wie viele Versuche je Deko-Stück, einen Platz mit genug Abstand zu finden (Rechenbudget).
@export var placement_attempts: int = 12

@export_group("Ansicht")
## Glättet Boden und Deko beim Zeichnen (Filter "Linear"): HD-Bilder, keine Pixel-Art.
@export var smooth_filter: bool = true
## Wie weit über den sichtbaren Bereich hinaus Chunks geladen bleiben, in Einheiten.
@export var load_margin_px: float = 512.0

@export_group("Spielbereich")
## Wie weit ein Gegner hinter dem mitlaufenden Spielbereich zurückbleiben darf, bevor er an dessen
## Rand zurückkehrt (die Figur ist schneller als die meisten Gegner), in Einheiten.
@export var recycle_margin_px: float = 700.0

@export_group("Regeln")
## Die Zeile im Regeln-Fenster (Übersicht des Dungeons), die die unendliche Karte erklärt.
@export_multiline var rules_text: String = ""


## Der Block des Grundmusters plus Varianten: wie viele Kachel-Zeilen das Kachelset hat.
func get_atlas_rows() -> int:
	return base_period_cells.y * variant_count


func validate() -> Array[String]:
	var problems: Array[String] = []
	if tile_set == null:
		problems.append("tile_set fehlt.")
	elif tile_set.tile_size != Vector2i(tile_size_px, tile_size_px):
		problems.append(
			(
				"tile_set.tile_size (%s) passt nicht zu tile_size_px (%d)."
				% [tile_set.tile_size, tile_size_px]
			)
		)
	problems.append_array(ConfigChecks.find_positive_problems("tile_size_px", tile_size_px))
	if base_period_cells.x < 1 or base_period_cells.y < 1:
		problems.append("base_period_cells muss in beiden Achsen mindestens 1 sein.")
	if variant_count < 1:
		problems.append("variant_count muss mindestens 1 sein (ist %d)." % variant_count)
	problems.append_array(ConfigChecks.find_positive_problems("chunk_size_px", chunk_size_px))
	if tile_size_px > 0 and chunk_size_px % tile_size_px != 0:
		problems.append("chunk_size_px muss ein Vielfaches von tile_size_px sein.")
	if placement_attempts < 1:
		problems.append("placement_attempts muss mindestens 1 sein.")
	problems.append_array(ConfigChecks.find_non_negative_problems("load_margin_px", load_margin_px))
	problems.append_array(
		ConfigChecks.find_positive_problems("recycle_margin_px", recycle_margin_px)
	)
	if rules_text.strip_edges().is_empty():
		problems.append("rules_text fehlt (Regel 12).")
	for decoration_index in decorations.size():
		var decoration := decorations[decoration_index]
		if decoration == null:
			problems.append("decorations[%d] fehlt." % decoration_index)
			continue
		for decoration_problem in decoration.validate():
			problems.append("decorations[%d]: %s" % [decoration_index, decoration_problem])
	return problems
