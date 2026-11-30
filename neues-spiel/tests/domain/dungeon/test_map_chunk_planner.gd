extends GutTest

# PRD_Dungeon2_Friedhof 3.2: Die Planung der unendlichen Karte. Chunks bedecken einen Bereich, jede
# Zelle zeigt eine Kachel des Grundmusters (oder eine Variante), die Deko eines Chunks hängt nur am
# Seed des Laufs und an der Chunk-Koordinate.


func _map() -> InfiniteMapDef:
	var map := InfiniteMapDef.new()
	map.tile_size_px = 128
	map.base_period_cells = Vector2i(8, 8)
	map.variant_count = 3
	map.variant_chance_percent = 50.0
	map.chunk_size_px = 1024
	var grave := MapDecorationDef.new()
	grave.min_per_chunk = 4
	grave.max_per_chunk = 6
	grave.min_spacing_px = 150.0
	grave.upright = true
	var tuft := MapDecorationDef.new()
	tuft.min_per_chunk = 10
	tuft.max_per_chunk = 10
	tuft.upright = false
	map.decorations = [grave, tuft] as Array[MapDecorationDef]
	return map


func test_the_chunks_cover_the_area_also_at_negative_coordinates() -> void:
	var chunks := MapChunkPlanner.chunks_covering(Rect2(-100.0, -100.0, 1200.0, 200.0), 1024)

	assert_eq(
		chunks,
		(
			[
				Vector2i(-1, -1),
				Vector2i(0, -1),
				Vector2i(1, -1),
				Vector2i(-1, 0),
				Vector2i(0, 0),
				Vector2i(1, 0)
			]
			as Array[Vector2i]
		)
	)


func test_a_cell_shows_its_place_in_the_base_pattern_or_a_variant_below_it() -> void:
	var map := _map()
	var variants := 0
	for cell_x in range(-20, 20):
		for cell_y in range(-20, 20):
			var cell := Vector2i(cell_x, cell_y)
			var coords := MapChunkPlanner.ground_atlas_coords(cell, map, 7)
			assert_eq(coords.x, posmod(cell_x, 8))
			assert_eq(posmod(coords.y, 8), posmod(cell_y, 8))
			assert_between(coords.y, 0, 23)
			if coords.y >= 8:
				variants += 1
			assert_eq(
				MapChunkPlanner.ground_atlas_coords(cell, map, 7),
				coords,
				"gleich beim Zurücklaufen"
			)
	assert_between(variants, 600, 1000, "etwa die Hälfte von 1600 Zellen")


func test_without_variants_every_cell_shows_the_base_pattern() -> void:
	var map := _map()
	map.variant_count = 1
	assert_eq(MapChunkPlanner.ground_atlas_coords(Vector2i(-3, 11), map, 7), Vector2i(5, 3))


func test_a_chunk_looks_the_same_when_revisited_and_differs_between_runs() -> void:
	var map := _map()
	var first := MapChunkPlanner.plan_decorations(Vector2i(3, -2), map, 11)
	var again := MapChunkPlanner.plan_decorations(Vector2i(3, -2), map, 11)
	var other_run := MapChunkPlanner.plan_decorations(Vector2i(3, -2), map, 12)

	assert_eq(_positions(first), _positions(again))
	assert_ne(_positions(first), _positions(other_run))


func test_decorations_stay_in_their_chunk_and_upright_ones_keep_their_distance() -> void:
	var map := _map()
	for chunk_x in range(-3, 3):
		var chunk := Vector2i(chunk_x, 1)
		var placed := MapChunkPlanner.plan_decorations(chunk, map, 5)
		var chunk_rect := Rect2(Vector2(chunk) * 1024.0, Vector2(1024.0, 1024.0))
		var upright: Array[Vector2] = []
		var flat_count := 0
		for piece in placed:
			assert_true(chunk_rect.has_point(piece.position), str(piece.position))
			if piece.def_index == 0:
				assert_true(
					chunk_rect.grow(-75.0).has_point(piece.position), "halber Abstand zum Rand"
				)
				for other in upright:
					assert_gte(other.distance_to(piece.position), 150.0)
				upright.append(piece.position)
			else:
				flat_count += 1
		assert_between(upright.size(), 4, 6)
		assert_eq(flat_count, 10)


func test_the_map_config_checks_itself() -> void:
	var map := _map()
	map.chunk_size_px = 1000
	map.variant_count = 0
	map.decorations[0].max_per_chunk = 1
	var problems := "\n".join(map.validate())

	assert_string_contains(problems, "tile_set fehlt")
	assert_string_contains(problems, "Vielfaches")
	assert_string_contains(problems, "variant_count")
	assert_string_contains(problems, "rules_text")
	assert_string_contains(problems, "decorations[0]: texture fehlt")
	assert_string_contains(problems, "max_per_chunk")


func _positions(placed: Array[PlacedDecoration]) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for piece in placed:
		positions.append(piece.position)
	return positions
