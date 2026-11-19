extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4, Daniel 19.11.2026: „lass dann in den
# Kreis vom Bildschirmrand Frostblitze reinfliegen, denen man dann ausweichen muss“): die
# Frostblitze des Winters. Werte der Config: 6 Blitze, der erste 0,3 s nach dem Einfrieren, dann
# alle 0,6 s, Tempo 800, Radius 14, Start mindestens 400 von der Figur, 10 % des vollen Lebens. Die
# Figur (Radius 18) hat 200 Leben, ein Blitz nimmt also 20. Arena 1800 × 1013. Im ersten Schritt mit
# Eis (`_freeze`) läuft die Uhr der Blitze noch nicht: Das Eis beginnt an seinem Ende.

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const MIDDLE: Vector2 = Vector2(900.0, 506.5)


func _barrage(config: FrostNovaConfig = FrostNovaConfig.new()) -> FrostBoltBarrage:
	return FrostBoltBarrage.create(config, 200.0)


func _seeded(seed_value: int = 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _player(center: Vector2 = MIDDLE) -> CircleHitbox:
	return CircleHitbox.create(center, 18.0)


func _step(
	barrage: FrostBoltBarrage,
	delta_ms: float,
	player: CircleHitbox = _player(),
	is_launching: bool = true,
	rng: RandomNumberGenerator = _seeded()
) -> float:
	return barrage.advance(delta_ms, player, ARENA_SIZE, rng, is_launching)


## Der Schritt, an dessen Ende das Eis beginnt.
func _freeze(barrage: FrostBoltBarrage, player: CircleHitbox = _player()) -> void:
	_step(barrage, 16.0, player)


## Läuft `total_ms` in Schritten von 50 ms und zählt den Schaden zusammen.
func _run(
	barrage: FrostBoltBarrage, total_ms: float, is_launching: bool, player: CircleHitbox = _player()
) -> float:
	var damage := 0.0
	var rng := _seeded()
	var elapsed := 0.0
	while elapsed < total_ms:
		damage += _step(barrage, 50.0, player, is_launching, rng)
		elapsed += 50.0
	return damage


func test_no_bolt_flies_while_there_is_no_ice() -> void:
	var barrage := _barrage()

	_run(barrage, 10000.0, false)

	assert_eq(barrage.get_bolts(), [] as Array[ArcaneOrb])


func test_the_first_bolt_flies_after_0_3_s_and_then_one_every_0_6_s() -> void:
	# Tempo 100, damit kein Blitz trifft, bevor gezählt ist.
	var config := FrostNovaConfig.new()
	config.bolt_speed = 100.0
	var barrage := _barrage(config)
	_freeze(barrage)
	_step(barrage, 299.0)
	assert_eq(barrage.get_bolts().size(), 0)

	_step(barrage, 1.0)
	assert_eq(barrage.get_bolts().size(), 1)
	_step(barrage, 599.0)
	assert_eq(barrage.get_bolts().size(), 1)
	_step(barrage, 1.0)

	assert_eq(barrage.get_bolts().size(), 2)


func test_six_bolts_per_ice_each_taking_ten_percent_of_the_life() -> void:
	var barrage := _barrage()

	var damage := _run(barrage, 4000.0, true) + _run(barrage, 3000.0, false)

	assert_eq(damage, 120.0, "6 × 20")
	assert_eq(barrage.get_bolts(), [] as Array[ArcaneOrb])


func test_each_new_ice_starts_a_new_series() -> void:
	var barrage := _barrage()
	_run(barrage, 4000.0, true)
	_run(barrage, 3000.0, false)

	_freeze(barrage)
	_step(barrage, 300.0)

	assert_eq(barrage.get_bolts()[0].id, 7)


func test_a_bolt_starts_on_the_edge_at_least_400_away_and_flies_at_the_player() -> void:
	for seed_value in 30:
		var barrage := _barrage()
		var player := _player(Vector2(30.0, 506.5))
		var rng := _seeded(seed_value)
		_step(barrage, 16.0, player, true, rng)
		_step(barrage, 299.0, player, true, rng)
		_step(barrage, 1.0, player, true, rng)
		var bolt := barrage.get_bolts()[0]
		var start := bolt.position - bolt.velocity * 0.001

		var on_edge := (
			is_zero_approx(start.x)
			or is_equal_approx(start.x, ARENA_SIZE.x)
			or is_zero_approx(start.y)
			or is_equal_approx(start.y, ARENA_SIZE.y)
		)
		assert_true(on_edge, "Seed %d: %s" % [seed_value, start])
		assert_gte(start.distance_to(player.center), 400.0, str(seed_value))
		var toward := (player.center - start).normalized() * 800.0
		assert_almost_eq(bolt.velocity, toward, Vector2(0.001, 0.001), str(seed_value))


func test_a_bolt_hits_once_even_in_one_big_step_and_disappears() -> void:
	var barrage := _barrage()
	_freeze(barrage)
	_step(barrage, 300.0)

	assert_eq(_step(barrage, 3000.0, _player(), false), 20.0)
	assert_eq(barrage.get_bolts(), [] as Array[ArcaneOrb])


func test_a_bolt_that_misses_leaves_the_arena_without_damage() -> void:
	var barrage := _barrage()
	_freeze(barrage)
	_step(barrage, 300.0)
	var aside := MIDDLE + barrage.get_bolts()[0].velocity.normalized().orthogonal() * 200.0

	var damage := _run(barrage, 4000.0, false, _player(aside))

	assert_eq(damage, 0.0)
	assert_eq(barrage.get_bolts(), [] as Array[ArcaneOrb])
