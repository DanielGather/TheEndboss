extends GutTest

# Zur Feuerwand (PRD Warlock-Mechaniken, Abschnitt 10) gibt es keine Referenz in TheIdle: alle Tests
# sind neu, die Erwartung von Hand gerechnet. Fahrt, Rechtecke, Treffer und Blink. Arena 1800 x
# 1013, Wand 60 breit (halbe Breite 30) mit 700 pro Sekunde, also 70 pro Schritt zu 100 ms, Schaden
# 40, die Figur hat Radius 18. Kommt die Wand von links, steht sie beim Start bei x = -30 und ist im
# k-ten Schritt der Fahrt bei -30 + 70 k; von rechts bei 1830 - 70 k.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const STEP_MS: float = 100.0

var _config: WarlockSweepWallConfig


func before_each() -> void:
	_config = WarlockSweepWallConfig.new()
	_config.cooldown_s = 1.0
	_config.damage = 40.0
	_config.starts_ready = false
	_config.second_wall_in_phase_two = false


func _rng_for(side: SweepWallAbility.Origin) -> RandomNumberGenerator:
	for seed_value in 100:
		var probe := RandomNumberGenerator.new()
		probe.seed = seed_value
		if SweepWallAbility.pick_origin(probe) == side:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			return rng
	return null


func _player(x: float, y: float = 500.0) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), 18.0)


func _step(
	ability: SweepWallAbility, rng: RandomNumberGenerator, player: CircleHitbox
) -> WarlockAbilityTick:
	return ability.advance(STEP_MS, player, ARENA, 1.0, 1.0, true, true, rng)


## Bis die Wand losfährt: 10 Schritte bis zum Zauber, 12 bis zum Ende der Vorwarnung.
func _start_sweep(
	ability: SweepWallAbility, rng: RandomNumberGenerator, player: CircleHitbox
) -> void:
	for step in 22:
		_step(ability, rng, player)


## Fährt die Wand Schritte und gibt den Schaden in jedem Schritt zurück.
func _sweep(
	ability: SweepWallAbility, rng: RandomNumberGenerator, player: CircleHitbox, count: int
) -> Array[float]:
	var damages: Array[float] = []
	for step in count:
		damages.append(_step(ability, rng, player).damage_to_player)
	return damages


func _sum(values: Array[float]) -> float:
	var total := 0.0
	for value in values:
		total += value
	return total


# --- Fahrt ---


func test_a_wall_from_the_left_starts_outside_the_left_edge() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)

	_start_sweep(ability, rng, _player(900.0))

	assert_eq(ability.get_state(), SweepWallAbility.State.SWEEPING)
	assert_eq(ability.get_center_x(), -30.0)


func test_a_wall_from_the_right_starts_outside_the_right_edge() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.RIGHT)

	_start_sweep(ability, rng, _player(900.0))

	assert_eq(ability.get_center_x(), 1830.0)


func test_the_wall_moves_its_speed_per_second_towards_the_far_origin() -> void:
	var left := SweepWallAbility.create(_config)
	var left_rng := _rng_for(SweepWallAbility.Origin.LEFT)
	_start_sweep(left, left_rng, _player(900.0))
	var right := SweepWallAbility.create(_config)
	var right_rng := _rng_for(SweepWallAbility.Origin.RIGHT)
	_start_sweep(right, right_rng, _player(900.0))

	_step(left, left_rng, _player(900.0))
	_step(right, right_rng, _player(900.0))

	assert_almost_eq(left.get_center_x(), 40.0, 0.001)
	assert_almost_eq(right.get_center_x(), 1760.0, 0.001)


func test_the_wall_box_covers_the_full_height_of_the_arena() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	_start_sweep(ability, rng, _player(900.0))
	_step(ability, rng, _player(900.0))

	var box := ability.get_wall_box(ARENA)

	assert_almost_eq(box.center.x, 40.0, 0.001)
	assert_almost_eq(box.center.y, 506.5, 0.001)
	assert_almost_eq(box.half_thickness_px, 30.0, 0.001)
	assert_almost_eq(box.half_length_px, 506.5, 0.001)
	assert_eq(box.rotation_rad, 0.0)


func test_the_swept_box_reaches_from_the_old_to_the_new_place() -> void:
	# Alt 40, neu 110: von 40 - 30 = 10 bis 110 + 30 = 140, Mitte 75, halbe Breite 65.
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	_start_sweep(ability, rng, _player(900.0))
	_step(ability, rng, _player(900.0))
	_step(ability, rng, _player(900.0))

	var swept := ability.get_swept_box()

	assert_almost_eq(swept.center.x, 75.0, 0.001)
	assert_almost_eq(swept.half_thickness_px, 65.0, 0.001)


func test_there_is_no_wall_box_outside_the_sweep() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	assert_null(ability.get_wall_box(ARENA), "wartet")
	assert_null(ability.get_swept_box())

	for step in 10:
		_step(ability, rng, _player(900.0))

	assert_null(ability.get_wall_box(ARENA), "Vorwarnung")
	assert_null(ability.get_swept_box())


func test_the_wall_is_gone_after_it_has_left_behind_the_far_origin() -> void:
	# Von links: weg, sobald die Mitte über 1800 + 30 liegt: -30 + 70 k > 1830, also k = 27.
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	_start_sweep(ability, rng, _player(900.0, 50.0))

	_sweep(ability, rng, _player(900.0, 50.0), 26)
	assert_eq(ability.get_state(), SweepWallAbility.State.SWEEPING, "Mitte 1790")

	_sweep(ability, rng, _player(900.0, 50.0), 1)
	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE, "Mitte 1860")


func test_the_start_of_the_sweep_is_reported_once() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	assert_false(ability.consume_sweep_started())

	_start_sweep(ability, rng, _player(900.0))

	assert_true(ability.consume_sweep_started())
	assert_false(ability.consume_sweep_started())


# --- Treffer ---


func test_a_player_in_the_way_is_hit_when_the_wall_reaches_the_circle() -> void:
	# Figur bei x = 500, Radius 18: Treffer, sobald die Vorderkante (Mitte + 30) 482 erreicht, also
	# Mitte 452: -30 + 70 k >= 452, k = 7 (Mitte 460); im 6. Schritt (390, Kante 420) noch nicht.
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(500.0)
	_start_sweep(ability, rng, player)

	var damages := _sweep(ability, rng, player, 8)

	assert_eq(damages[5], 0.0, "6. Schritt")
	assert_eq(damages[6], 40.0, "7. Schritt")


func test_a_player_in_the_way_of_a_wall_from_the_right_is_hit_too() -> void:
	# Figur bei x = 1300: Treffer, sobald die Vorderkante (Mitte - 30) 1318 erreicht, Mitte 1348:
	# 1830 - 70 k <= 1348, k = 7 (Mitte 1340).
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.RIGHT)
	var player := _player(1300.0)
	_start_sweep(ability, rng, player)

	var damages := _sweep(ability, rng, player, 8)

	assert_eq(damages[5], 0.0, "6. Schritt")
	assert_eq(damages[6], 40.0, "7. Schritt")


func test_the_wall_hits_a_player_at_any_height() -> void:
	for height: float in [18.0, 500.0, 995.0]:
		var ability := SweepWallAbility.create(_config)
		var rng := _rng_for(SweepWallAbility.Origin.LEFT)
		var player := _player(500.0, height)
		_start_sweep(ability, rng, player)

		var damages := _sweep(ability, rng, player, 10)

		assert_eq(_sum(damages), 40.0, "Höhe %s" % height)


func test_the_damage_comes_from_the_config() -> void:
	_config.damage = 77.0
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(500.0)
	_start_sweep(ability, rng, player)

	assert_eq(_sum(_sweep(ability, rng, player, 10)), 77.0)


func test_a_wall_hits_only_once_even_if_the_player_stays_inside() -> void:
	# Die Figur steht fest, die Wand (60 breit) überlappt sie mehrere Schritte lang.
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(500.0)
	_start_sweep(ability, rng, player)

	var damages := _sweep(ability, rng, player, 30)

	assert_eq(_sum(damages), 40.0)


func test_a_fast_wall_does_not_skip_the_player() -> void:
	# 7000 pro Sekunde = 700 pro Schritt, mehr als die Breite. Figur bei x = 1000: Im zweiten Schritt
	# überstreicht die Wand von 640 bis 1400, in keinem Schritt steht die Wand selbst bei 1000.
	_config.speed_px_per_sec = 7000.0
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(1000.0)
	_start_sweep(ability, rng, player)

	var damages := _sweep(ability, rng, player, 4)

	assert_eq(_sum(damages), 40.0)


func test_a_player_who_blinks_through_the_wall_is_not_hit() -> void:
	# Im 5. Schritt steht die Wand bei 320 (Kante 350), die Figur bei 500 davor. Sie springt 250 nach
	# links auf 250 (hinter die Wand): Der Sprung selbst zählt nicht, nur ihr Ort im Schritt (rechte
	# Kante der Figur 268 < linke Kante des überstrichenen Bereichs 290).
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	_start_sweep(ability, rng, _player(500.0))
	var damages := _sweep(ability, rng, _player(500.0), 5)
	assert_almost_eq(ability.get_center_x(), 320.0, 0.001)

	damages.append_array(_sweep(ability, rng, _player(250.0), 20))

	assert_eq(_sum(damages), 0.0)


func test_no_damage_during_the_telegraph() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(10.0)
	var damage := 0.0

	for step in 21:
		damage += _step(ability, rng, player).damage_to_player

	assert_eq(damage, 0.0)


func test_the_next_wall_hits_again() -> void:
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(500.0)
	_start_sweep(ability, rng, player)
	var first := _sum(_sweep(ability, rng, player, 30))
	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE)

	ability.request_cast()
	var second := 0.0
	for step in 60:
		second += _step(ability, rng, player).damage_to_player

	assert_eq(first, 40.0)
	assert_eq(second, 40.0)


func test_a_cancelled_wall_ends_without_damage_and_keeps_its_cooldown() -> void:
	# Seelenflut (PRD Boss3_Seelenhirte, Abschnitt 3.4): Beginnt eine Ernte, endet die Wand.
	var ability := SweepWallAbility.create(_config)
	var rng := _rng_for(SweepWallAbility.Origin.LEFT)
	var player := _player(500.0)
	_start_sweep(ability, rng, player)
	var cooldown_ms := ability.get_ms_until_next_cast()

	ability.cancel()

	assert_eq(ability.get_state(), SweepWallAbility.State.IDLE)
	assert_null(ability.get_wall_box(ARENA))
	assert_eq(ability.get_ms_until_next_cast(), cooldown_ms)
	assert_false(ability.consume_sweep_started())
	assert_eq(_sum(_sweep(ability, rng, player, 5)), 0.0)
