extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 8): Funkenschild (5 Ladungen, jeder
# Treffer nimmt eine Ladung statt Schaden, danach 400 ms unverwundbar, ohne Nachladen) und
# Phönixfeder (einmal pro Lauf mit 30 % Leben zurück, 2 s unverwundbar, Explosion Radius 150 mit
# doppeltem Angriffsschaden). Erwartet aus den Startwerten der Effekt-Configs.

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _defense_with(effect_ids: Array[String]) -> ArtworkDefense:
	var grid: Array[GridItemEntry] = []
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		grid.append(GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0))
		assigned[instance_id] = effect_ids[index]
	return ArtworkDefense.create(ArtworkEffectSet.from_grid(grid, assigned, _pool))


func test_without_effects_nothing_is_absorbed_or_revived() -> void:
	var defense := _defense_with([] as Array[String])
	var vitals := PlayerVitals.create(100.0)
	vitals.take_damage(100.0)

	assert_false(defense.has_shield())
	assert_false(defense.has_feather())
	assert_false(defense.absorb_hit())
	assert_null(defense.try_revive(vitals, 10.0))


func test_the_shield_starts_with_five_charges() -> void:
	var defense := _defense_with(["spark_shield"] as Array[String])

	assert_true(defense.has_shield())
	assert_eq(defense.get_charges(), 5)
	assert_eq(defense.get_max_charges(), 5)


func test_each_hit_uses_one_charge_after_the_window() -> void:
	var defense := _defense_with(["spark_shield"] as Array[String])

	for hit in 5:
		assert_true(defense.absorb_hit(), "Treffer %d" % (hit + 1))
		defense.tick(400.0)

	assert_eq(defense.get_charges(), 0)
	assert_false(defense.absorb_hit(), "ohne Ladung gilt der Schaden")


func test_hits_inside_the_window_cost_no_charge() -> void:
	var defense := _defense_with(["spark_shield"] as Array[String])
	defense.absorb_hit()

	defense.tick(399.0)

	assert_true(defense.absorb_hit(), "noch im Fenster")
	assert_eq(defense.get_charges(), 4)
	defense.tick(401.0)
	assert_true(defense.absorb_hit())
	assert_eq(defense.get_charges(), 3)


func test_without_recharge_the_charges_stay_used() -> void:
	var defense := _defense_with(["spark_shield"] as Array[String])
	defense.absorb_hit()

	defense.tick(600000.0)

	assert_eq(defense.get_charges(), 4)


func test_the_feather_revives_once_with_the_config_values() -> void:
	var defense := _defense_with(["phoenix_feather"] as Array[String])
	var vitals := PlayerVitals.create(200.0)
	vitals.take_damage(200.0)

	var revive := defense.try_revive(vitals, 10.0)

	assert_not_null(revive)
	assert_eq(vitals.hp, 60.0, "30 % von 200")
	assert_eq(vitals.get_invulnerability_remaining_ms(), 2000.0)
	assert_eq(revive.explosion_radius_px, 150.0)
	assert_eq(revive.explosion_damage, 20.0, "2,0 mal Angriffsschaden 10")
	assert_eq(revive.lifesteal_coefficient, 0.3)
	assert_true(defense.is_feather_used())
	assert_false(defense.is_feather_ready())


func test_the_feather_works_only_once() -> void:
	var defense := _defense_with(["phoenix_feather"] as Array[String])
	var vitals := PlayerVitals.create(200.0)
	vitals.take_damage(200.0)
	defense.try_revive(vitals, 10.0)
	vitals.take_damage(200.0)

	assert_null(defense.try_revive(vitals, 10.0))
	assert_false(vitals.is_alive())


func test_the_feather_does_nothing_for_a_living_figure() -> void:
	var defense := _defense_with(["phoenix_feather"] as Array[String])
	var vitals := PlayerVitals.create(200.0)

	assert_null(defense.try_revive(vitals, 10.0))
	assert_true(defense.is_feather_ready(), "nicht verbraucht")


func test_the_explosion_hits_enemies_in_the_radius_with_lifesteal() -> void:
	var revive := PhoenixFeatherRevive.create_feather(150.0, 20.0, 0.3)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("near", Vector2(100.0, 0.0), 10.0),
		TargetCandidate.create("far", Vector2(400.0, 0.0), 10.0),
	]

	var hits := revive.create_hits(Vector2.ZERO, enemies)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "near")
	assert_eq(hits[0].amount, 20.0)
	assert_eq(hits[0].lifesteal_coefficient, 0.3)


func test_the_explosion_reaches_a_circle_by_its_radius() -> void:
	var revive := PhoenixFeatherRevive.create_feather(150.0, 20.0, 0.3)

	assert_true(revive.reaches(Vector2.ZERO, CircleHitbox.create(Vector2(200.0, 0.0), 60.0)))
	assert_false(revive.reaches(Vector2.ZERO, CircleHitbox.create(Vector2(300.0, 0.0), 60.0)))


func test_both_effects_work_together() -> void:
	var defense := _defense_with(["spark_shield", "phoenix_feather"] as Array[String])

	assert_true(defense.has_shield())
	assert_true(defense.has_feather())
