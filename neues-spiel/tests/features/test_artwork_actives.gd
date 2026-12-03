extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3): Der Baustein `ArtworkActives` liefert die Treffer von Glutorbit
# und Rachefeuer als `AbilityHit` mit dem Anteil am Treffer-Schaden des Feuerballs und dem
# Lebensraub-Anteil der Config; ein Treffer gegen die Figur startet den Ring. Runde 2: Kills des
# Feuerballs starten den Glutsprung, Treffer des Feuerballs den Aschenwirbel (Züge sind Treffer
# ohne Schaden), Kills lassen Funken des Glutherz fallen.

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


func test_a_fireball_kill_starts_an_ember_leap_with_a_share_of_the_damage() -> void:
	var actives := _actives(["ember_leap"] as Array[String])
	var targets := _enemy_at(Vector2(100.0, 0.0))
	var fireball_kill := EnemyDeath.create(Vector2.ZERO, null)
	fireball_kill.source_ability_id = AbilityHit.SOURCE_FIREBALL

	actives.on_deaths([EnemyDeath.create(Vector2.ZERO, null)] as Array[EnemyDeath])
	assert_eq(actives.advance(500.0, Vector2.ZERO, targets, 10.0).size(), 0, "kein Feuerball-Kill")
	actives.on_deaths([fireball_kill] as Array[EnemyDeath])
	var hits := actives.advance(500.0, Vector2.ZERO, targets, 10.0)

	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].amount, 8.0, 0.0001, "80 % von 10")
	assert_eq(hits[0].lifesteal_coefficient, 0.25)


func test_a_fireball_hit_starts_an_ash_vortex_that_pulls_without_damage() -> void:
	var actives := _actives(["ash_vortex"] as Array[String])
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("hit", Vector2(300.0, 0.0), 10.0),
		TargetCandidate.create("other", Vector2(400.0, 0.0), 10.0),
	]
	actives.advance(0.0, Vector2.ZERO, targets, 10.0)
	var fireball_hit := AbilityHit.create("hit", 5.0)
	fireball_hit.source_ability_id = AbilityHit.SOURCE_FIREBALL

	actives.on_hits([fireball_hit] as Array[AbilityHit])
	var pulls := actives.advance(100.0, Vector2.ZERO, targets, 10.0)

	assert_eq(pulls.size(), 1, "der getroffene Gegner steht schon in der Mitte")
	assert_eq(pulls[0].target_id, "other")
	assert_eq(pulls[0].amount, 0.0)
	assert_almost_eq(pulls[0].push.x, -42.0, 0.0001)


func test_ember_heart_sparks_heal_when_they_arrive() -> void:
	var actives := _actives(["ember_heart"] as Array[String])
	actives.rng.seed = 7
	var deaths: Array[EnemyDeath] = []
	for _kill in 40:
		deaths.append(EnemyDeath.create(Vector2(100.0, 0.0), null))

	actives.on_deaths(deaths)
	actives.advance(1000.0, Vector2.ZERO, [] as Array[TargetCandidate], 10.0)
	var fraction := actives.consume_heal_fraction()

	assert_gt(fraction, 0.0, "bei 40 Kills fällt mindestens ein Funke")
	assert_almost_eq(fraction / 0.03, roundf(fraction / 0.03), 0.0001, "3 % je Funke")
	assert_eq(actives.consume_heal_fraction(), 0.0, "abgeholt")


func test_the_twentieth_kill_starts_a_fire_nova_that_shakes_the_camera() -> void:
	var actives := _actives(["fire_nova"] as Array[String])
	var targets := _enemy_at(Vector2(200.0, 0.0))
	actives.advance(0.0, Vector2.ZERO, targets, 10.0)
	watch_signals(actives)
	var deaths: Array[EnemyDeath] = []
	for _kill in 19:
		deaths.append(EnemyDeath.create(Vector2(100.0, 0.0), null))

	actives.on_deaths(deaths)
	assert_eq(actives.advance(500.0, Vector2.ZERO, targets, 10.0).size(), 0, "19 Kills")
	actives.on_deaths([EnemyDeath.create(Vector2(100.0, 0.0), null)] as Array[EnemyDeath])
	var hits := actives.advance(500.0, Vector2.ZERO, targets, 10.0)

	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].amount, 20.0, 0.0001, "200 % von 10")
	assert_signal_emitted(actives, "shake_requested")


func test_the_last_spark_starts_below_a_quarter_and_shakes_the_camera() -> void:
	var actives := _actives(["last_spark"] as Array[String])
	watch_signals(actives)

	actives.on_player_damaged(0.3)
	assert_signal_not_emitted(actives, "shake_requested", "über 25 %")
	actives.on_player_damaged(0.2)

	assert_signal_emitted(actives, "shake_requested")
	assert_true(actives.has_any())


func test_a_blink_with_phase_ember_explodes_and_leaves_a_burning_trail() -> void:
	var actives := _actives(["phase_ember"] as Array[String])
	var targets := _enemy_at(Vector2(300.0, 0.0))

	actives.on_blink(Vector2.ZERO, Vector2(300.0, 0.0))
	var explosion := actives.advance(0.0, Vector2(300.0, 0.0), targets, 10.0)
	var trail := actives.advance(500.0, Vector2(300.0, 0.0), targets, 10.0)

	assert_eq(explosion.size(), 1)
	assert_almost_eq(explosion[0].amount, 12.0, 0.0001, "120 % von 10")
	assert_eq(trail.size(), 1)
	assert_almost_eq(trail[0].amount, 4.0, 0.0001, "40 % von 10")


func test_after_a_blink_the_mirror_image_shoots_along_from_the_start() -> void:
	var actives := _actives(["mirror_image"] as Array[String])
	var stats := FireballCombatStats.create(40.0, 0.0, 2.0, 0.0)
	watch_signals(actives)

	actives.on_fireball_launched(Vector2(500.0, 0.0), stats)
	assert_signal_not_emitted(actives, "mirror_shot_requested", "kein Blink, kein Abbild")
	actives.on_blink(Vector2(100.0, 100.0), Vector2(300.0, 100.0))
	actives.on_fireball_launched(Vector2(100.0, 500.0), stats)

	var shot: Array = get_signal_parameters(actives, "mirror_shot_requested")
	var figure := actives.get_node("MirrorFigure") as MirrorFigure
	var origin := shot[0] as Vector2
	assert_eq(origin, figure.get_muzzle_position(), "von der Stabspitze des Abbilds")
	assert_gt(origin.x, 100.0, "es schaut nach rechts, in Richtung des Blinks")
	assert_almost_eq(
		shot[1] as float, (Vector2(100.0, 500.0) - origin).angle(), 0.0001, "auf den Zielpunkt"
	)
	assert_eq((shot[2] as FireballCombatStats).damage, 20.0, "50 %")


func test_the_mirror_image_is_a_smaller_copy_of_the_figure_that_casts() -> void:
	var actives := _actives(["mirror_image"] as Array[String])
	var figure := actives.get_node("MirrorFigure") as MirrorFigure
	var look := load("res://src/config/wizard_sprite_config.tres") as WizardSpriteConfig
	assert_false(figure.visible, "erst nach einem Blink")

	actives.on_blink(Vector2(300.0, 100.0), Vector2(100.0, 100.0))
	assert_true(figure.visible)
	assert_eq(figure.position, Vector2(300.0, 100.0))
	assert_almost_eq(figure.get_figure_scale().y, look.scale * 0.7, 0.0001, "0,7 der Figur")
	assert_lt(figure.get_figure_scale().x, 0.0, "schaut nach links, in Richtung des Blinks")
	actives.on_fireball_launched(Vector2(900.0, 100.0), FireballCombatStats.create(1, 0, 2, 0))

	assert_eq(figure.get_animation_name(), &"cast")
	assert_gt(figure.get_figure_scale().x, 0.0, "dreht sich zum Ziel")
	actives.advance(3000.0, Vector2.ZERO, [] as Array[TargetCandidate], 10.0)
	assert_false(figure.visible, "nach 3 s weg")


func test_combat_targets_become_candidates_with_their_id_as_text() -> void:
	var targets: Array[CombatTarget] = [
		CombatTarget.create(7, CircleHitbox.create(Vector2(5.0, 6.0), 30.0), CombatTarget.Kind.ADD)
	]

	var candidates := ArtworkActives.to_candidates(targets)

	assert_eq(candidates[0].id, "7")
	assert_eq(candidates[0].position, Vector2(5.0, 6.0))
	assert_eq(candidates[0].radius, 30.0)


# Neu (PRD Elemente und Zustände 4.1, Etappe 1): Die Kunstwerk-Treffer sind Feuer, der Zug des
# Aschenwirbels (ohne Schaden) hat kein Element.


func test_artwork_hits_are_fire_and_a_pull_has_no_element() -> void:
	var orbit := _actives(["ember_orbit"] as Array[String])
	var orbit_hits := orbit.advance(0.0, Vector2.ZERO, _enemy_at(Vector2(140.0, 0.0)), 10.0)
	var vortex := _actives(["ash_vortex"] as Array[String])
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("hit", Vector2(300.0, 0.0), 10.0),
		TargetCandidate.create("other", Vector2(400.0, 0.0), 10.0),
	]
	vortex.advance(0.0, Vector2.ZERO, targets, 10.0)
	var fireball_hit := AbilityHit.create("hit", 5.0)
	fireball_hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	vortex.on_hits([fireball_hit] as Array[AbilityHit])
	var pulls := vortex.advance(100.0, Vector2.ZERO, targets, 10.0)

	assert_eq(orbit_hits.size(), 1)
	assert_eq(orbit_hits[0].element, Element.Kind.FIRE)
	assert_eq(pulls.size(), 1)
	assert_eq(pulls[0].element, Element.Kind.NONE)


func test_the_fire_nova_is_fire() -> void:
	var actives := _actives(["fire_nova"] as Array[String])
	var targets := _enemy_at(Vector2(200.0, 0.0))
	actives.advance(0.0, Vector2.ZERO, targets, 10.0)
	var deaths: Array[EnemyDeath] = []
	for _kill in 20:
		deaths.append(EnemyDeath.create(Vector2(100.0, 0.0), null))
	actives.on_deaths(deaths)

	var hits := actives.advance(500.0, Vector2.ZERO, targets, 10.0)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].element, Element.Kind.FIRE)
