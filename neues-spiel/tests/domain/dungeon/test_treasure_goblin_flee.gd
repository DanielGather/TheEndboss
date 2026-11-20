extends GutTest

# PRD_Beute_Fortschrittskette 7.3 und 16 ("Fluchtziel liegt immer innerhalb Arena minus
# edge_margin_px"): die Ecke des inneren Rechtecks am weitesten von der Figur, plus Zufall je Achse,
# begrenzt. Welt 3000 × 1688, Rand 80, Zufall 120; erwartete Werte von Hand.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const MARGIN: float = 80.0
const JITTER: float = 120.0
const NO_JITTER: Vector2 = Vector2(0.5, 0.5)


func _pick(player: Vector2, rolls: Vector2) -> Vector2:
	return TreasureGoblinFlee.pick_target_from_rolls(player, WORLD, MARGIN, JITTER, rolls)


func test_the_target_is_the_corner_farthest_from_the_player() -> void:
	assert_eq(_pick(Vector2(100.0, 100.0), NO_JITTER), Vector2(2920.0, 1608.0))
	assert_eq(_pick(Vector2(2900.0, 1600.0), NO_JITTER), Vector2(80.0, 80.0))
	assert_eq(_pick(Vector2(2900.0, 100.0), NO_JITTER), Vector2(80.0, 1608.0))


func test_the_jitter_moves_the_target_but_never_out_of_the_inner_area() -> void:
	# Ecke (80, 80) + (120, -120) = (200, -40), begrenzt auf (200, 80).
	assert_eq(_pick(Vector2(2900.0, 1600.0), Vector2(1.0, 0.0)), Vector2(200.0, 80.0))
	var rng := LootFixture.seeded(3)
	for attempt in 300:
		var player := Vector2(rng.randf() * WORLD.x, rng.randf() * WORLD.y)
		var target := TreasureGoblinFlee.pick_target(player, WORLD, MARGIN, JITTER, rng)
		assert_between(target.x, MARGIN, WORLD.x - MARGIN)
		assert_between(target.y, MARGIN, WORLD.y - MARGIN)


func test_a_target_uses_two_rolls() -> void:
	var rng := LootFixture.seeded(4)
	var twin := LootFixture.seeded(4)

	TreasureGoblinFlee.pick_target(Vector2.ZERO, WORLD, MARGIN, JITTER, rng)
	twin.randf()
	twin.randf()

	assert_eq(rng.randf(), twin.randf())
