extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2 und 5.3, Etappe 7): Welche Schüsse sind Zwilling
# oder Glutkern? Erwartet aus den Startwerten der Effekt-Configs: Zwillingsfeuer jeder 3. Schuss
# (3, 6, 9 ...), Glutkern jeder 10. (10, 20 ...). Beide am selben Schuss (30., 60. ...) sind
# möglich. Ohne den Effekt gibt es nie einen Zwilling bzw. Glutkern. Der Zähler läuft pro Lauf.

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _effects_with(effect_ids: Array[String]) -> FireballEffects:
	var grid: Array[GridItemEntry] = []
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		grid.append(GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0))
		assigned[instance_id] = effect_ids[index]
	return FireballEffects.create(ArtworkEffectSet.from_grid(grid, assigned, _pool))


func _new_flight() -> FireballFlight:
	return FireballFlight.launch(Vector2.ZERO, 0.0, 700.0, DamageRoll.create(10.0, false))


func _shots_where(effects: FireballEffects, count: int, is_twin: bool) -> Array[int]:
	var found: Array[int] = []
	for shot_number in range(1, count + 1):
		var plan := effects.plan_next_shot()
		if plan.fires_twin if is_twin else plan.is_ember_core:
			found.append(shot_number)
	return found


func test_without_effects_no_shot_is_special() -> void:
	var effects := _effects_with([] as Array[String])

	assert_false(effects.has_any())
	assert_eq(_shots_where(effects, 30, true), [] as Array[int])
	assert_eq(_shots_where(effects, 30, false), [] as Array[int])


func test_twin_fire_fires_every_third_shot() -> void:
	var effects := _effects_with(["twin_fire"] as Array[String])

	assert_eq(_shots_where(effects, 10, true), [3, 6, 9] as Array[int])


func test_ember_core_marks_every_tenth_shot() -> void:
	var effects := _effects_with(["ember_core"] as Array[String])

	assert_eq(_shots_where(effects, 30, false), [10, 20, 30] as Array[int])


func test_twin_fire_alone_never_makes_an_ember_core() -> void:
	var effects := _effects_with(["twin_fire"] as Array[String])

	assert_eq(_shots_where(effects, 30, false), [] as Array[int])


func test_both_effects_can_hit_the_same_shot() -> void:
	var effects := _effects_with(["twin_fire", "ember_core"] as Array[String])

	var both_at: Array[int] = []
	for shot_number in range(1, 61):
		var plan := effects.plan_next_shot()
		if plan.fires_twin and plan.is_ember_core:
			both_at.append(shot_number)

	assert_eq(both_at, [30, 60] as Array[int])


func test_another_effect_does_not_change_the_shots() -> void:
	var effects := _effects_with(["spark_shield"] as Array[String])

	assert_false(effects.has_any())
	assert_eq(_shots_where(effects, 30, true), [] as Array[int])


func test_the_twin_values_come_from_the_config() -> void:
	var effects := _effects_with(["twin_fire"] as Array[String])

	assert_almost_eq(effects.get_twin_angle_offset_rad(), deg_to_rad(8.0), 0.00001)
	assert_eq(effects.get_twin_delay_ms(), 80.0)


func test_marking_a_flight_as_ember_core_adds_the_explosion() -> void:
	var effects := _effects_with(["ember_core"] as Array[String])
	var flight := _new_flight()

	effects.mark_ember_core(flight)

	assert_true(flight.is_ember_core)
	assert_eq(flight.explosion_radius, 90.0)
	assert_eq(flight.explosion_damage_multiplier, 1.0)
	assert_eq(flight.explosion_lifesteal_coefficient, 0.3)


func test_an_existing_bigger_explosion_is_kept() -> void:
	var effects := _effects_with(["ember_core"] as Array[String])
	var flight := _new_flight()
	flight.explosion_radius = 150.0
	flight.explosion_damage_multiplier = 2.0

	effects.mark_ember_core(flight)

	assert_eq(flight.explosion_radius, 150.0)
	assert_eq(flight.explosion_damage_multiplier, 2.0)


func test_marking_a_flight_as_twin_sets_the_lifesteal_coefficient() -> void:
	var effects := _effects_with(["twin_fire"] as Array[String])
	var flight := _new_flight()

	effects.mark_twin(flight)

	assert_true(flight.is_twin)
	assert_eq(flight.lifesteal_coefficient, 0.3)


func test_an_ember_core_looks_bigger_and_brighter() -> void:
	var effects := _effects_with(["ember_core"] as Array[String])
	var flight := _new_flight()

	effects.mark_ember_core(flight)

	assert_eq(flight.visual_scale, 1.6)
	assert_eq(flight.visual_brightness, 1.5)


func test_a_normal_flight_looks_normal() -> void:
	var flight := _new_flight()

	assert_eq(flight.visual_scale, 1.0)
	assert_eq(flight.visual_brightness, 1.0)
