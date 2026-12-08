extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 7, Etappe A3): Flächen- und Aura-Karten an den Treffern
# der Zusatz-Fähigkeiten: Wirbelsog zieht zur Mitte, Bebenecho wiederholt einmal, Zweite Schicht
# trifft den Ring außen, Vergeltung höchstens einmal je Abstand, Zähe Luft verlangsamt.


func _enemy(enemy_id: String, position: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, position, 10.0)


func _area_hit(target_id: String, center: Vector2, amount: float = 100.0) -> AbilityHit:
	var hit := AbilityHit.create(target_id, amount)
	hit.area_center = center
	hit.has_area_center = true
	return hit


func test_the_whirl_pull_drags_toward_the_center_but_not_past_it() -> void:
	var hits: Array[AbilityHit] = [_area_hit("1", Vector2.ZERO), _area_hit("2", Vector2.ZERO)]
	var enemies: Array[TargetCandidate] = [
		_enemy("1", Vector2(100.0, 0.0)), _enemy("2", Vector2(0.0, 10.0))
	]

	CardAreaHits.new().shape(hits, enemies, 30.0, 0.0, 0.0)

	assert_eq(hits[0].push, Vector2(-30.0, 0.0))
	assert_eq(hits[1].push, Vector2(0.0, -10.0), "nicht über die Mitte hinaus")


func test_the_quake_echo_repeats_once_after_the_delay() -> void:
	var area := CardAreaHits.new()
	var hits: Array[AbilityHit] = [_area_hit("1", Vector2.ZERO)]

	area.shape(hits, [] as Array[TargetCandidate], 0.0, 30.0, 500.0)

	assert_eq(area.advance(400.0).size(), 0)
	var echoes := area.advance(100.0)
	assert_eq(echoes.size(), 1)
	assert_almost_eq(echoes[0].amount, 30.0, 0.001)
	area.shape(echoes, [] as Array[TargetCandidate], 0.0, 30.0, 500.0)
	assert_eq(area.get_pending_count(), 0, "eine Wiederholung wiederholt sich nicht")


func test_hits_without_an_area_stay_untouched() -> void:
	var area := CardAreaHits.new()
	var hits: Array[AbilityHit] = [AbilityHit.create("1", 100.0)]

	area.shape(hits, [_enemy("1", Vector2(50.0, 0.0))] as Array[TargetCandidate], 30.0, 30.0, 500.0)

	assert_eq(hits[0].push, Vector2.ZERO)
	assert_eq(area.get_pending_count(), 0)


func test_the_second_layer_hits_only_the_outer_ring() -> void:
	var cards := CardMechanics.new()
	cards.second_layer_percent = 50.0
	cards.second_layer_radius_factor = 1.5
	var enemies: Array[TargetCandidate] = [
		_enemy("inside", Vector2(50.0, 0.0)),
		_enemy("ring", Vector2(130.0, 0.0)),
		_enemy("far", Vector2(300.0, 0.0)),
	]

	var hits := CardAuraEffects.second_layer_hits(cards, Vector2.ZERO, 100.0, enemies, 40.0)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "ring")
	assert_almost_eq(hits[0].amount, 20.0, 0.001)


func test_retaliation_fires_at_most_once_per_second() -> void:
	var cards := CardMechanics.new()
	cards.retaliation_cooldown_ms = 1000.0
	var aura := CardAuraEffects.new()

	assert_false(aura.should_retaliate(cards, 16.0, false), "ohne Treffer nichts")
	assert_true(aura.should_retaliate(cards, 16.0, true))
	assert_false(aura.should_retaliate(cards, 500.0, true))
	assert_true(aura.should_retaliate(cards, 500.0, true))


func test_thick_air_slows_until_after_the_next_tick() -> void:
	var cards := CardMechanics.new()
	cards.aura_slow_percent = 15.0
	var hits: Array[AbilityHit] = [AbilityHit.create("1", 10.0)]

	CardAuraEffects.slow(cards, hits, 500.0)

	assert_eq(hits[0].slow_percent, 15.0)
	assert_eq(hits[0].slow_ms, 750.0)
