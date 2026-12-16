extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.1 und 8.1): der Knochenspeer.
# Phase 1: 3 Speere im Fächer von 18°, alle 2,4 s; Phase 3: 5 Speere, 16°, alle 2,0 s. Der Boss
# wirft (`throw`), die Speere verlassen die Hand beim Bild 6 (357,14 ms nach dem Zauberbeginn) an
# der Mündung (+150, +40 beim Blick nach rechts) und fliegen auf die Figur. 12 Schaden, mit Leben
# × 2,38 der Figur 12 × 1,966 = 23,592.
#
# Der Boss steht bei (900, 506), die Mündung also bei (1050, 546); die Figur steht rechts auf
# derselben Höhe (1500, 546), der mittlere Speer fliegt genau waagerecht.

const STEP_MS: float = 100.0
const PLAYER_POINT: Vector2 = Vector2(1500.0, 546.0)
const MUZZLE: Vector2 = Vector2(1050.0, 546.0)

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _step(state: SoulShepherdState) -> float:
	return state.advance(
		STEP_MS, SoulShepherdFixture.player_at(PLAYER_POINT), SoulShepherdFixture.ARENA_SIZE, _rng
	)


## Schritte, bis die Speere dieser Phase fliegen (höchstens `limit`).
func _run_until_thrown(state: SoulShepherdState, spear_index: int, limit: int = 60) -> void:
	for step in limit:
		_step(state)
		if not state.get_spears()[spear_index].get_orbs().is_empty():
			return


func _angles_deg(spear: ArcaneOrbAbility) -> Array[float]:
	var angles: Array[float] = []
	for orb in spear.get_orbs():
		angles.append(rad_to_deg(orb.velocity.angle()))
	return angles


func test_there_is_one_spear_ability_per_phase() -> void:
	assert_eq(SoulShepherdFixture.build().get_spears().size(), 3)


func test_no_spear_flies_before_the_cooldown_of_phase_one() -> void:
	var state := SoulShepherdFixture.build()

	for step in 23:
		_step(state)

	assert_eq(state.get_spears()[0].get_orbs().size(), 0)
	assert_ne(state.get_animation().state, SoulShepherdAnimation.State.THROW)


func test_the_boss_throws_when_the_cooldown_is_over() -> void:
	var state := SoulShepherdFixture.build()

	for step in 24:
		_step(state)

	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.THROW)


func test_phase_one_throws_three_spears_in_a_fan_of_eighteen_degrees() -> void:
	var state := SoulShepherdFixture.build()

	_run_until_thrown(state, 0)

	var angles := _angles_deg(state.get_spears()[0])
	assert_eq(angles.size(), 3)
	assert_almost_eq(angles[0], -18.0, 0.01)
	assert_almost_eq(angles[1], 0.0, 0.01)
	assert_almost_eq(angles[2], 18.0, 0.01)


func test_the_spears_leave_from_the_muzzle() -> void:
	var state := SoulShepherdFixture.build()

	_run_until_thrown(state, 0)

	var origins := state.get_spears()[0].consume_shot_origins()
	assert_eq(origins.size(), 1)
	assert_almost_eq(origins[0].x, MUZZLE.x, 0.01)
	assert_almost_eq(origins[0].y, MUZZLE.y, 0.01)


func test_the_spears_leave_the_hand_at_the_release_frame() -> void:
	# Zauberbeginn im 24. Schritt (2,4 s), Bild 6 nach 357,14 ms: im 27. Schritt.
	var state := SoulShepherdFixture.build()

	for step in 26:
		_step(state)
	assert_eq(state.get_spears()[0].get_orbs().size(), 0)
	_step(state)
	assert_eq(state.get_spears()[0].get_orbs().size(), 3)


func test_phase_three_throws_five_spears_in_a_fan_of_sixteen_degrees() -> void:
	var state := SoulShepherdFixture.build()
	state.take_damage(180.0)

	_run_until_thrown(state, 2)

	var angles := _angles_deg(state.get_spears()[2])
	assert_eq(angles.size(), 5)
	for index in 5:
		assert_almost_eq(angles[index], (index - 2) * 16.0, 0.01)


func test_the_spear_of_a_new_phase_starts_with_its_full_cooldown() -> void:
	# 2,5 s in Phase 1, dann Phase 3: deren Speer wartet volle 2,0 s (+ Bild 6).
	var state := SoulShepherdFixture.build()
	for step in 25:
		_step(state)
	state.take_damage(180.0)

	for step in 20:
		_step(state)

	assert_eq(state.get_spears()[2].get_orbs().size(), 0)


func test_a_spear_does_fourteen_damage_without_equipment() -> void:
	var state := SoulShepherdFixture.build()

	var damage := 0.0
	for step in 80:
		damage = _step(state)
		if damage > 0.0:
			break

	assert_eq(damage, 14.0)


func test_a_spear_does_more_damage_with_more_life_of_the_player() -> void:
	var state := SoulShepherdFixture.build(null, SoulShepherdFixture.strong_profile())

	var damage := 0.0
	for step in 80:
		damage = _step(state)
		if damage > 0.0:
			break

	assert_almost_eq(damage, 14.0 * 1.966, 0.0001)
	assert_eq(state.get_player_healing_multiplier(), 0.25, "Seelenbrand nach dem Treffer")
