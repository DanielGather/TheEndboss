extends GutTest

# Neu (die Referenz hat keine Tests zu DungeonWorld.ts): `randomEdgeSpawnPosition`. Eine Seite
# zufällig (oben, unten, links, rechts), dort ein zufälliger Punkt entlang der Kante, `margin`
# außerhalb der Welt. Der reine Kern bekommt die zwei Würfe (Seite, Ort entlang der Kante).

const WORLD: Vector2 = Vector2(3000.0, 1688.0)


func test_the_four_sides_are_top_bottom_left_right() -> void:
	assert_eq(EdgeSpawn.place_from_rolls(0.0, 0.5, WORLD, 80.0), Vector2(1500.0, -80.0))
	assert_eq(EdgeSpawn.place_from_rolls(0.25, 0.5, WORLD, 80.0), Vector2(1500.0, 1768.0))
	assert_eq(EdgeSpawn.place_from_rolls(0.5, 0.5, WORLD, 80.0), Vector2(-80.0, 844.0))
	assert_eq(EdgeSpawn.place_from_rolls(0.75, 0.5, WORLD, 80.0), Vector2(3080.0, 844.0))


func test_the_side_changes_exactly_at_the_quarters() -> void:
	assert_eq(EdgeSpawn.place_from_rolls(0.2499, 0.0, WORLD, 80.0).y, -80.0)
	assert_eq(EdgeSpawn.place_from_rolls(0.4999, 0.0, WORLD, 80.0).y, 1768.0)
	assert_eq(EdgeSpawn.place_from_rolls(0.7499, 0.0, WORLD, 80.0).x, -80.0)


func test_a_side_roll_of_one_is_still_the_last_side() -> void:
	# `randf()` liefert auch genau 1,0.
	assert_eq(EdgeSpawn.place_from_rolls(1.0, 0.5, WORLD, 80.0), Vector2(3080.0, 844.0))


func test_the_place_along_the_edge_spans_the_whole_side() -> void:
	assert_eq(EdgeSpawn.place_from_rolls(0.0, 0.0, WORLD, 80.0).x, 0.0)
	assert_eq(EdgeSpawn.place_from_rolls(0.0, 1.0, WORLD, 80.0).x, 3000.0)
	assert_eq(EdgeSpawn.place_from_rolls(0.5, 1.0, WORLD, 80.0).y, 1688.0)


func test_the_margin_comes_from_the_parameter() -> void:
	assert_eq(EdgeSpawn.place_from_rolls(0.0, 0.5, WORLD, 0.0), Vector2(1500.0, 0.0))


func test_with_a_generator_it_rolls_side_then_place() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var twin := RandomNumberGenerator.new()
	twin.seed = 11
	var side_roll := twin.randf()
	var along_roll := twin.randf()

	assert_eq(
		EdgeSpawn.pick(rng, WORLD, 80.0),
		EdgeSpawn.place_from_rolls(side_roll, along_roll, WORLD, 80.0)
	)
	assert_eq(rng.state, twin.state, "genau zwei Würfe")
