extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 2 und 3.4): die Seelenernte im
# Boss. Bei 70 % beginnt Ernte I, bei 40 % Ernte II; Schaden über die Schwelle verfällt. Opferseelen
# lösen sich auf. Der Boss teleportiert in die Mitte (900, 506,5), ist immun, die Anker sind Ziele.
# Nach dem letzten Anker ist er 6 s erschöpft (× 1,5 Schaden, kein Angriff), dann beginnt Phase 2
# bzw. 3. Während der Ernte kommt das Grabfeld alle 4 s. Anker-Leben und Blitz-Schaden wachsen mit
# der Ausrüstung (8 × 1,7 = 13,6; 10 × 1,966 = 19,66).

const STEP_MS: float = 100.0
const FAR_PLAYER: Vector2 = Vector2(100.0, 950.0)
const CENTER: Vector2 = Vector2(900.0, 506.5)

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _steps(state: SoulShepherdState, count: int, point: Vector2 = FAR_PLAYER) -> float:
	var damage := 0.0
	for step in count:
		damage += state.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE, _rng
		)
	return damage


func _harvest_state(gameplay: SoulShepherdGameplayConfig = null) -> SoulShepherdState:
	var config := gameplay if gameplay != null else SoulShepherdFixture.harvest_gameplay_config()
	return SoulShepherdFixture.build(config)


## Bringt den Boss in die nächste Ernte (Leben auf die Schwelle, 70 % bzw. 40 %) und bis zu den
## Ankern.
func _channel(state: SoulShepherdState, hp_ratio: float = 0.7) -> void:
	state.take_damage(maxf(0.0, state.get_hp() - hp_ratio * state.get_max_hp()))
	for step in 30:
		_steps(state, 1)
		if state.get_harvest() != null:
			if state.get_harvest().get_state() == SoulHarvest.State.CHANNELING:
				return


func _break_all_anchors(state: SoulShepherdState) -> void:
	for target in state.get_targets(BossCharacter.BOSS_TARGET_ID):
		if target.kind == CombatTarget.Kind.ANCHOR:
			state.take_damage_on(target.target_id, 100.0, BossCharacter.BOSS_TARGET_ID)


func test_the_harvest_begins_at_seventy_percent_and_the_life_stays_there() -> void:
	var state := _harvest_state()

	state.take_damage(250.0)

	assert_eq(state.get_hp(), 210.0, "Schaden über die Schwelle verfällt")
	_steps(state, 1)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)
	assert_eq(state.get_phase(), BossPhase.Phase.ONE)


func test_living_souls_dissolve_when_the_harvest_begins() -> void:
	var config := SoulShepherdFixture.fast_soul_gameplay_config()
	config.soul_harvest.enabled = true
	var state := SoulShepherdFixture.build(config)
	_steps(state, 1)
	assert_true(state.get_souls().has_soul())

	state.take_damage(90.0)
	_steps(state, 1)

	assert_false(state.get_souls().has_soul())


func test_the_boss_teleports_to_the_middle_and_is_immune() -> void:
	var state := _harvest_state()

	_channel(state)
	state.take_damage(50.0)

	assert_eq(state.get_position(), CENTER)
	assert_true(state.is_immune())
	assert_eq(state.get_hp(), 210.0)


func test_the_anchors_are_targets_next_to_the_boss() -> void:
	var state := _harvest_state()
	_channel(state)

	var kinds: Array[CombatTarget.Kind] = []
	for target in state.get_targets(BossCharacter.BOSS_TARGET_ID):
		kinds.append(target.kind)

	assert_eq(kinds.count(CombatTarget.Kind.BOSS), 1)
	assert_eq(kinds.count(CombatTarget.Kind.ANCHOR), 3)


func test_while_vanishing_the_boss_is_no_target() -> void:
	var state := _harvest_state()
	state.take_damage(90.0)
	_steps(state, 1)

	assert_false(state.is_targetable())
	assert_eq(state.get_targets(BossCharacter.BOSS_TARGET_ID).size(), 0)


func test_a_full_cast_is_lethal() -> void:
	var state := _harvest_state()
	_channel(state)

	var damage := _steps(state, 241, Vector2(1790.0, 10.0))

	assert_eq(damage, INF)


func test_breaking_all_anchors_exhausts_the_boss_who_takes_more_damage() -> void:
	var state := _harvest_state()
	_channel(state)

	_break_all_anchors(state)
	_steps(state, 1)
	state.take_damage(10.0)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.EXHAUSTED)
	assert_almost_eq(state.get_hp(), 195.0, 0.0001, "10 × 1,5")
	assert_eq(state.get_damage_taken_multiplier(), 1.5, "die Arena zeigt 15 statt 10")


func test_after_exhaustion_phase_two_begins() -> void:
	var state := _harvest_state()
	_channel(state)
	_break_all_anchors(state)

	_steps(state, 61)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.FIGHTING)
	assert_eq(state.get_phase(), BossPhase.Phase.TWO)
	assert_null(state.get_harvest())


func test_the_second_harvest_begins_at_forty_percent_and_leads_to_phase_three() -> void:
	var state := _harvest_state()
	_channel(state)
	_break_all_anchors(state)
	_steps(state, 61)

	state.take_damage(200.0)
	assert_eq(state.get_hp(), 120.0)
	_channel(state, 0.4)
	assert_eq(state.get_harvest().get_anchors().size(), 4)
	_break_all_anchors(state)
	_steps(state, 61)

	assert_eq(state.get_phase(), BossPhase.Phase.THREE)
	state.take_damage(500.0)
	assert_true(state.is_defeated(), "nach beiden Ernten gibt es keine Schwelle mehr")


func test_the_spears_rest_while_the_boss_is_exhausted() -> void:
	# Ohne Pause würfe er in 5,9 s (Abklingzeit 2,4 s) mindestens zweimal.
	var config := SoulShepherdFixture.harvest_gameplay_config()
	config.bone_spear[0].enabled = true
	var state := _harvest_state(config)
	_channel(state)
	_break_all_anchors(state)
	var spear := state.get_spears()[0]
	var highest_id := 0
	for orb in spear.get_orbs():
		highest_id = maxi(highest_id, orb.id)

	for step in 59:
		_steps(state, 1)
		for orb in spear.get_orbs():
			assert_lte(orb.id, highest_id, "kein neuer Speer im Schritt %d" % step)


func test_the_spears_keep_coming_while_the_boss_channels() -> void:
	var config := SoulShepherdFixture.harvest_gameplay_config()
	config.bone_spear[0].enabled = true
	var state := _harvest_state(config)
	_channel(state)

	var thrown := 0
	for step in 60:
		_steps(state, 1)
		thrown = maxi(thrown, state.get_spears()[0].get_orbs().size())

	assert_gt(thrown, 0)


func test_during_the_harvest_the_grave_field_comes_every_four_seconds() -> void:
	# Der Takt der Phase (hier 100 s) gilt in der Ernte nicht: Die erste Zone kommt 4 s nach ihrem
	# Beginn, die nächste 4 s später.
	var config := SoulShepherdFixture.harvest_gameplay_config()
	config.grave_field.enabled = true
	config.grave_field.cooldown_s_by_phase = [100.0, 100.0, 100.0] as Array[float]
	var state := _harvest_state(config)
	state.take_damage(90.0)
	var grave_field := state.get_grave_field()

	_steps(state, 39)
	assert_eq(grave_field.get_zones().size(), 0)
	_steps(state, 1)
	assert_eq(grave_field.get_zones().size(), 1)
	_steps(state, 39)
	assert_eq(grave_field.get_zones().size(), 1)
	_steps(state, 1)

	assert_eq(grave_field.get_zones().size(), 2)


func test_anchor_life_and_bolt_damage_grow_with_the_equipment() -> void:
	var state := SoulShepherdFixture.build(
		SoulShepherdFixture.harvest_gameplay_config(), SoulShepherdFixture.strong_profile()
	)

	_channel(state)

	var harvest := state.get_harvest()
	assert_almost_eq(harvest.get_anchors()[0].max_hp, 13.6, 0.0001)
	assert_almost_eq(harvest.get_bolt_damage(), 12.0 * 1.966, 0.0001)
