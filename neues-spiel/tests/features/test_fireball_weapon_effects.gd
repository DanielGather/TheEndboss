extends FireballWeaponTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 7): Im Boss-Kampf feuert jeder 3.
# Schuss mit Zwillingsfeuer einen zweiten Feuerball (8 Grad versetzt, 80 ms später, eigener Wurf,
# kein Fehlschuss-Heilen für den Boss), und jeder 10. Schuss mit Glutkern ist größer und gibt beim
# Treffer Zusatzschaden (Faktor 1,0 des Treffers, ohne Krit), wenn der Ziel-Kreis im Radius 90
# liegt. Beide Treffer melden sich über `effect_hit_registered` mit dem Lebensraub-Koeffizienten
# 0,3.

var _pool: ArtworkEffectPool
var _effect_hits: Array[Array] = []


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _use_effects(effect_ids: Array[String]) -> void:
	var grid: Array[GridItemEntry] = []
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		grid.append(GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0))
		assigned[instance_id] = effect_ids[index]
	weapon.effects = FireballEffects.create(ArtworkEffectSet.from_grid(grid, assigned, _pool))
	_effect_hits.clear()
	weapon.effect_hit_registered.connect(
		func(hit_position: Vector2, roll: DamageRoll, coefficient: float, target_id: int) -> void:
			_effect_hits.append([hit_position, roll, coefficient, target_id])
	)


func _shoot(count: int) -> void:
	for shot in count:
		weapon.launch(Vector2(100.0, 500.0), 0.0, stats())


func test_without_effects_nothing_changes() -> void:
	_shoot(10)

	assert_eq(weapon.get_projectiles().size(), 10)


func test_every_third_shot_with_twin_fire_adds_a_second_fireball_after_80_ms() -> void:
	_use_effects(["twin_fire"] as Array[String])

	_shoot(3)

	assert_eq(weapon.get_projectiles().size(), 3)
	weapon.advance(79.0, ARENA, far_target())
	assert_eq(weapon.get_projectiles().size(), 3)
	weapon.advance(1.0, ARENA, far_target())
	assert_eq(weapon.get_projectiles().size(), 4)


func test_the_twin_is_off_by_8_degrees_and_marked() -> void:
	_use_effects(["twin_fire"] as Array[String])
	_shoot(3)

	weapon.advance(80.0, ARENA, far_target())

	var twin := weapon.get_projectiles()[3].flight
	assert_true(twin.is_twin)
	assert_almost_eq(twin.velocity.angle(), deg_to_rad(8.0), 0.0001)


func test_a_twin_hit_is_an_effect_hit_with_the_lifesteal_coefficient() -> void:
	_use_effects(["twin_fire"] as Array[String])
	var hits_of_shots: Array[DamageRoll] = []
	weapon.hit_registered.connect(
		func(_hit_position: Vector2, roll: DamageRoll, _target_id: int) -> void:
			hits_of_shots.append(roll)
	)
	_shoot(3)
	var target := target_at(Vector2(500.0, 500.0), 200.0)

	for step in 100:
		weapon.advance(FRAME_MS, ARENA, target)

	assert_eq(hits_of_shots.size(), 3, "die drei Schüsse zählen normal")
	assert_eq(_effect_hits.size(), 1, "der Zwilling meldet sich als Effekt-Treffer")
	assert_eq(_effect_hits[0][2], 0.3)


func test_a_missing_twin_is_no_miss_for_the_boss() -> void:
	_use_effects(["twin_fire"] as Array[String])
	var misses: Array[Vector2] = []
	weapon.fireball_missed.connect(
		func(impact_position: Vector2) -> void: misses.append(impact_position)
	)
	_shoot(3)
	var target := target_at(Vector2(900.0, 900.0), 10.0)

	for step in 300:
		weapon.advance(FRAME_MS, ARENA, target)

	assert_eq(misses.size(), 3, "nur die drei echten Schüsse, nicht der Zwilling")


func test_every_tenth_shot_with_ember_core_is_bigger_and_brighter() -> void:
	_use_effects(["ember_core"] as Array[String])

	_shoot(10)

	var projectiles := weapon.get_projectiles()
	assert_false(projectiles[8].flight.is_ember_core)
	assert_true(projectiles[9].flight.is_ember_core)
	var normal_scale := sprite_of(projectiles[8]).scale
	var ember_scale := sprite_of(projectiles[9]).scale
	assert_almost_eq(ember_scale.x, normal_scale.x * 1.6, 0.0001)
	assert_gt(sprite_of(projectiles[9]).modulate.r, 1.0)


func test_an_ember_core_hit_adds_the_explosion_damage_without_crit() -> void:
	_use_effects(["ember_core"] as Array[String])
	_shoot(10)
	var target := target_at(Vector2(500.0, 500.0), 60.0)

	for step in 100:
		weapon.advance(FRAME_MS, ARENA, target)

	assert_eq(_effect_hits.size(), 1)
	var roll: DamageRoll = _effect_hits[0][1]
	assert_eq(roll.damage, 10.0, "Faktor 1,0 des Treffers von 10")
	assert_false(roll.is_crit)
	assert_eq(_effect_hits[0][2], 0.3)


func test_an_ember_core_explosion_hits_every_target_in_its_radius() -> void:
	# Der zehnte Schuss trifft Ziel 1 (500, 500) bei x = 424,8 (Frame 29). Ziel 2 (480, 560) liegt
	# neben der Bahn, aber 81,5 vom Einschlag: im Radius 90 plus 10. Ziel 3 (480, 700) ist zu weit.
	_use_effects(["ember_core"] as Array[String])
	_shoot(10)
	var targets: Array[CombatTarget] = [
		CombatTarget.create(
			1, CircleHitbox.create(Vector2(500.0, 500.0), 60.0), CombatTarget.Kind.BOSS
		),
		CombatTarget.create(
			2, CircleHitbox.create(Vector2(480.0, 560.0), 10.0), CombatTarget.Kind.ADD
		),
		CombatTarget.create(
			3, CircleHitbox.create(Vector2(480.0, 700.0), 10.0), CombatTarget.Kind.ADD
		),
	]

	for step in 100:
		weapon.advance(FRAME_MS, ARENA, targets)

	var hit_ids: Array[int] = []
	for effect_hit in _effect_hits:
		hit_ids.append(effect_hit[3])
	hit_ids.sort()
	assert_eq(hit_ids, [1, 2] as Array[int])


func test_an_ember_core_that_misses_does_not_explode() -> void:
	_use_effects(["ember_core"] as Array[String])
	_shoot(10)
	var target := target_at(Vector2(900.0, 900.0), 10.0)

	for step in 300:
		weapon.advance(FRAME_MS, ARENA, target)

	assert_eq(_effect_hits.size(), 0)
