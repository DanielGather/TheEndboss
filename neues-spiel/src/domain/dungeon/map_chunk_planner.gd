class_name MapChunkPlanner
extends RefCounted
## Plant die unendliche Karte (PRD_Dungeon2_Friedhof 3.2): welche Chunks einen Bereich bedecken,
## welche Kachel eine Zelle zeigt und wo in einem Chunk die Deko steht. Reine Rechnung (Regel 5):
## Jeder Chunk und jede Zelle bekommt ihren Zufall aus dem Seed des Laufs und ihrer Koordinate,
## nicht aus der Reihenfolge des Besuchs. Deshalb sieht ein Ort gleich aus, wenn man zurückläuft,
## und jeder Lauf sieht anders aus.


## Die Chunks (Koordinaten in Chunk-Einheiten), die `area` berühren.
static func chunks_covering(area: Rect2, chunk_size_px: int) -> Array[Vector2i]:
	var size := float(chunk_size_px)
	var first := Vector2i(floori(area.position.x / size), floori(area.position.y / size))
	var last := Vector2i(floori(area.end.x / size), floori(area.end.y / size))
	var chunks: Array[Vector2i] = []
	for chunk_y in range(first.y, last.y + 1):
		for chunk_x in range(first.x, last.x + 1):
			chunks.append(Vector2i(chunk_x, chunk_y))
	return chunks


## Ein Seed aus dem Seed des Laufs und einer Koordinate (Zelle oder Chunk), mit `salt` für
## verschiedene Zwecke an derselben Koordinate.
static func seed_for(run_seed: int, coords: Vector2i, salt: int) -> int:
	return hash([run_seed, coords.x, coords.y, salt])


## Die Kachel im Kachelset für eine Zelle: Spalte und Zeile des Grundmusters (es wiederholt sich
## alle `base_period_cells`), mit `variant_chance_percent` aus einem der Varianten-Blöcke darunter.
static func ground_atlas_coords(cell: Vector2i, map: InfiniteMapDef, run_seed: int) -> Vector2i:
	var period := map.base_period_cells
	var base := Vector2i(posmod(cell.x, period.x), posmod(cell.y, period.y))
	if map.variant_count <= 1:
		return base
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_for(run_seed, cell, 1)
	if rng.randf() * 100.0 >= map.variant_chance_percent:
		return base
	var variant := rng.randi_range(1, map.variant_count - 1)
	return base + Vector2i(0, period.y * variant)


## Die Deko eines Chunks: je Art eine gewürfelte Anzahl zwischen `min_per_chunk` und
## `max_per_chunk`, jede an einem zufälligen Punkt im Chunk. Aufrechte halten Abstand
## (`min_spacing_px`, der größere von zweien gilt) und einen halben Abstand zum Chunk-Rand, damit
## sie auch über Chunk-Grenzen nicht zusammenstoßen; findet sich nach `placement_attempts` kein
## Platz, fällt das Stück weg. Flache Deko liegt überall, auch übereinander.
static func plan_decorations(
	chunk: Vector2i, map: InfiniteMapDef, run_seed: int
) -> Array[PlacedDecoration]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_for(run_seed, chunk, 2)
	var chunk_size := float(map.chunk_size_px)
	var chunk_origin := Vector2(chunk) * chunk_size
	var placed: Array[PlacedDecoration] = []
	var upright_spacings: Array[float] = []
	for def_index in map.decorations.size():
		var decoration := map.decorations[def_index]
		var count := rng.randi_range(decoration.min_per_chunk, decoration.max_per_chunk)
		for piece in count:
			var foot: Variant = _find_place(
				decoration, chunk_origin, chunk_size, placed, upright_spacings, map, rng
			)
			var is_flipped := decoration.random_flip and rng.randf() < 0.5
			if foot == null:
				continue
			placed.append(PlacedDecoration.create(def_index, foot, is_flipped))
			upright_spacings.append(decoration.min_spacing_px if decoration.upright else -1.0)
	return placed


## Ein Fußpunkt im Chunk (Weltkoordinaten) oder `null`, wenn keiner Abstand hält.
static func _find_place(
	decoration: MapDecorationDef,
	chunk_origin: Vector2,
	chunk_size: float,
	placed: Array[PlacedDecoration],
	upright_spacings: Array[float],
	map: InfiniteMapDef,
	rng: RandomNumberGenerator
) -> Variant:
	var inset := 0.0
	if decoration.upright:
		inset = minf(decoration.min_spacing_px / 2.0, chunk_size / 2.0)
	for attempt in map.placement_attempts:
		var foot := (
			chunk_origin
			+ Vector2(
				rng.randf_range(inset, chunk_size - inset),
				rng.randf_range(inset, chunk_size - inset)
			)
		)
		if not decoration.upright:
			return foot
		if _keeps_distance(foot, decoration.min_spacing_px, placed, upright_spacings):
			return foot
	return null


static func _keeps_distance(
	foot: Vector2, spacing: float, placed: Array[PlacedDecoration], upright_spacings: Array[float]
) -> bool:
	for placed_index in placed.size():
		var other_spacing := upright_spacings[placed_index]
		if other_spacing < 0.0:
			continue
		if placed[placed_index].position.distance_to(foot) < maxf(spacing, other_spacing):
			return false
	return true
