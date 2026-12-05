extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 9): Krit-Glut (jeder Krit verkürzt die
# Abklingzeiten um 150 ms, höchstens alle 100 ms) und Schmelzpunkt (je Treffer auf dasselbe Ziel
# +3 % Schaden, bis 10 Stapel, Verfall nach 3 s ohne Treffer). Erwartet aus den Startwerten der
# Effekt-Configs.

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/artwork_effect_pool.tres") as ArtworkEffectPool


func _offense_with(effect_ids: Array[String]) -> ArtworkOffense:
	var grid: Array[GridItemEntry] = []
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		grid.append(GridItemEntry.create(instance_id, "copper_ring", 0, 0, 0))
		assigned[instance_id] = effect_ids[index]
	return ArtworkOffense.create(ArtworkEffectSet.from_grid(grid, assigned, _pool))


func test_without_effects_nothing_changes() -> void:
	var offense := _offense_with([] as Array[String])

	assert_false(offense.has_any())
	assert_eq(offense.amplify("a", 10.0, true), 10.0)
	assert_eq(offense.consume_cooldown_reduction_ms(), 0.0)


func test_a_crit_shortens_the_cooldowns_by_150_ms() -> void:
	var offense := _offense_with(["crit_ember"] as Array[String])

	offense.amplify("a", 10.0, true)

	assert_eq(offense.consume_cooldown_reduction_ms(), 150.0)
	assert_eq(offense.consume_cooldown_reduction_ms(), 0.0, "abgeholt ist abgeholt")


func test_a_normal_hit_does_not_shorten() -> void:
	var offense := _offense_with(["crit_ember"] as Array[String])

	offense.amplify("a", 10.0, false)

	assert_eq(offense.consume_cooldown_reduction_ms(), 0.0)


func test_crits_inside_the_internal_cooldown_count_once() -> void:
	var offense := _offense_with(["crit_ember"] as Array[String])

	offense.amplify("a", 10.0, true)
	offense.amplify("b", 10.0, true)
	offense.tick(99.0)
	offense.amplify("c", 10.0, true)

	assert_eq(offense.consume_cooldown_reduction_ms(), 150.0)
	offense.tick(1.0)
	offense.amplify("d", 10.0, true)
	assert_eq(offense.consume_cooldown_reduction_ms(), 150.0)


func test_each_hit_on_the_same_target_adds_3_percent() -> void:
	var offense := _offense_with(["melting_point"] as Array[String])

	assert_almost_eq(offense.amplify("boss", 100.0, false), 100.0, 0.0001)
	assert_almost_eq(offense.amplify("boss", 100.0, false), 103.0, 0.0001)
	assert_almost_eq(offense.amplify("boss", 100.0, false), 106.0, 0.0001)
	assert_eq(offense.get_melting_stacks("boss"), 3)


func test_other_targets_have_their_own_stacks() -> void:
	var offense := _offense_with(["melting_point"] as Array[String])
	offense.amplify("a", 100.0, false)
	offense.amplify("a", 100.0, false)

	assert_almost_eq(offense.amplify("b", 100.0, false), 100.0, 0.0001)


func test_the_stacks_stop_at_ten() -> void:
	var offense := _offense_with(["melting_point"] as Array[String])
	for hit in 15:
		offense.amplify("a", 100.0, false)

	assert_eq(offense.get_melting_stacks("a"), 10)
	assert_almost_eq(offense.amplify("a", 100.0, false), 130.0, 0.0001)


func test_the_stacks_decay_after_3_seconds_without_a_hit() -> void:
	var offense := _offense_with(["melting_point"] as Array[String])
	offense.amplify("a", 100.0, false)
	offense.amplify("a", 100.0, false)

	offense.tick(2999.0)
	assert_eq(offense.get_melting_stacks("a"), 2)
	offense.tick(1.0)

	assert_eq(offense.get_melting_stacks("a"), 0)
	assert_almost_eq(offense.amplify("a", 100.0, false), 100.0, 0.0001)


func test_a_hit_renews_the_decay() -> void:
	var offense := _offense_with(["melting_point"] as Array[String])
	offense.amplify("a", 100.0, false)
	offense.tick(2000.0)
	offense.amplify("a", 100.0, false)
	offense.tick(2000.0)

	assert_eq(offense.get_melting_stacks("a"), 2)


func test_the_cooldown_shortens_to_ready_at_most() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start_ms(1000.0)

	cooldown.shorten(150.0)
	assert_eq(cooldown.get_remaining_ms(), 850.0)
	cooldown.shorten(5000.0)

	assert_true(cooldown.is_ready())
	assert_eq(cooldown.get_remaining_ms(), 0.0)


# Nachbesserung 2 (PRD Zauber, Auslöser, Runenwörter): Ein Takt des Glutstrahls, der nicht zählt,
# bekommt den Zuschlag des Schmelzpunkts, legt aber keinen Stapel und löst keine Krit-Glut aus.
func test_a_minor_tick_neither_stacks_nor_shortens() -> void:
	var offense := _offense_with(["crit_ember", "melting_point"] as Array[String])
	offense.amplify_roll("boss", DamageRoll.create(100.0, false))

	var minor := DamageRoll.create(100.0, true).as_minor_tick()
	assert_almost_eq(offense.amplify_roll("boss", minor), 103.0, 0.0001)

	assert_eq(offense.get_melting_stacks("boss"), 1)
	assert_eq(offense.consume_cooldown_reduction_ms(), 0.0)
	assert_eq(minor.with_damage(5.0).is_minor_tick, true)
