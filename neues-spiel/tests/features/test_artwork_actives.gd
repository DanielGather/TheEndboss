extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3): Der Baustein `ArtworkActives` liefert die Treffer von Glutorbit
# und Rachefeuer als `AbilityHit` mit dem Anteil am Treffer-Schaden des Feuerballs und dem
# Lebensraub-Anteil der Config; ein Treffer gegen die Figur startet den Ring.

var _pool: ArtworkEffectPool


func before_all() -> void:
	_pool = load("res://src/config/crafting/forge_artwork_effect_pool.tres") as ArtworkEffectPool


func _actives(effect_ids: Array[String]) -> ArtworkActives:
	var grid: Array[GridItemEntry] = []
	var effects: Dictionary[String, String] = {}
	for index in effect_ids.size():
		grid.append(GridItemEntry.create("i%d" % index, "copper_gloves", index * 3, 0, 0))
		effects["i%d" % index] = effect_ids[index]
	var effect_set := ArtworkEffectSet.from_grid(grid, effects, ArtworkEffectPool.new(), _pool)
	var offense := ArtworkOffense.create(effect_set)
	return add_child_autofree(ArtworkActives.create(effect_set, offense)) as ArtworkActives


func _enemy_at(position: Vector2) -> Array[TargetCandidate]:
	return [TargetCandidate.create("e", position, 10.0)] as Array[TargetCandidate]


func test_without_a_forge_effect_nothing_happens() -> void:
	var actives := _actives([] as Array[String])

	assert_false(actives.has_any())
	assert_eq(actives.advance(16.0, Vector2.ZERO, _enemy_at(Vector2(140.0, 0.0)), 10.0).size(), 0)


func test_an_orbit_hit_is_a_share_of_the_fireball_damage() -> void:
	var actives := _actives(["ember_orbit"] as Array[String])

	var hits := actives.advance(0.0, Vector2.ZERO, _enemy_at(Vector2(140.0, 0.0)), 10.0)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "e")
	assert_almost_eq(hits[0].amount, 3.5, 0.0001, "35 % von 10")
	assert_eq(hits[0].lifesteal_coefficient, 0.25)
	assert_eq(actives.get_target_position("e"), Vector2(140.0, 0.0))


func test_falling_below_a_threshold_starts_the_ring_with_burst_and_shake() -> void:
	var actives := _actives(["retaliation_ring"] as Array[String])
	watch_signals(actives)
	actives.advance(0.0, Vector2.ZERO, _enemy_at(Vector2(100.0, 0.0)), 10.0)

	actives.on_player_damaged(0.9)
	assert_false(actives.is_ring_active(), "über 70 % kein Ring")
	actives.on_player_damaged(0.6)
	var hits := actives.advance(450.0, Vector2.ZERO, _enemy_at(Vector2(100.0, 0.0)), 10.0)

	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].amount, 50.0, 0.0001, "500 % von 10")
	assert_signal_emitted_with_parameters(actives, "shake_requested", [10.0, 250.0])


func test_the_effects_bring_their_particles_along() -> void:
	var actives := _actives(["heat_build_up", "ember_orbit"] as Array[String])

	var particles := actives.find_children("*", "CPUParticles2D", false, false)

	assert_eq(particles.size(), 1 + 3, "Funken der Hitze und eine Spur je Stein")
	assert_true(actives.material is CanvasItemMaterial, "additiv")


func test_combat_targets_become_candidates_with_their_id_as_text() -> void:
	var targets: Array[CombatTarget] = [
		CombatTarget.create(7, CircleHitbox.create(Vector2(5.0, 6.0), 30.0), CombatTarget.Kind.ADD)
	]

	var candidates := ArtworkActives.to_candidates(targets)

	assert_eq(candidates[0].id, "7")
	assert_eq(candidates[0].position, Vector2(5.0, 6.0))
	assert_eq(candidates[0].radius, 30.0)
