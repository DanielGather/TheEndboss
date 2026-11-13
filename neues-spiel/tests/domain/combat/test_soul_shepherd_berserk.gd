extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.8 und 7): der Berserker im
# Boss. Hier beginnt er nach 2 s Kampfzeit (echt: 480 s), der Zauber dauert 8 s und ist dann
# tödlich. Der Boss steht dabei (Clip `channel`), wirft weiter Speere, ruft aber nichts Neues. Er
# wartet, bis eine Ernte vorbei ist; während er läuft, beginnt keine Ernte mehr (das Leben bleibt
# auf der Schwelle).

const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(400.0, 800.0)

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _steps(state: SoulShepherdState, count: int, point: Vector2 = PLAYER) -> float:
	var damage := 0.0
	for step in count:
		damage += state.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE, _rng
		)
	return damage


func test_after_its_time_the_boss_goes_berserk_and_kills() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.berserk_gameplay_config(2.0))

	_steps(state, 19)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.FIGHTING)
	_steps(state, 1)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)
	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.CHANNEL)

	assert_eq(_steps(state, 79), 0.0)
	assert_eq(_steps(state, 1), AreaCast.LETHAL_DAMAGE)


func test_the_berserk_boss_stands_and_is_not_immune() -> void:
	var config := SoulShepherdFixture.berserk_gameplay_config(2.0)
	config.movement.speed = 140.0
	var state := SoulShepherdFixture.build(config)
	_steps(state, 20)
	var position := state.get_position()

	_steps(state, 10)
	state.take_damage(10.0)

	assert_eq(state.get_position(), position)
	assert_eq(state.get_velocity(), Vector2.ZERO)
	assert_false(state.is_immune())
	assert_eq(state.get_hp(), 290.0)


func test_the_berserk_boss_still_throws_spears() -> void:
	var config := SoulShepherdFixture.berserk_gameplay_config(0.1)
	config.bone_spear[0].enabled = true
	var state := SoulShepherdFixture.build(config)

	_steps(state, 40)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)
	assert_gt(state.get_spears()[0].get_orbs().size(), 0)


func test_the_berserk_boss_calls_no_new_cage() -> void:
	# Phase 2 ab dem ersten Schritt; das Gefängnis käme nach 8 s.
	var config := SoulShepherdFixture.berserk_gameplay_config(1.0)
	config.bone_cage.enabled = true
	var state := SoulShepherdFixture.build(config)
	state.take_damage(90.0)

	_steps(state, 90)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)
	assert_null(state.get_bone_cage().get_cage())


func test_the_berserk_boss_calls_no_new_soul() -> void:
	# Das erste Portal ginge nach 12 s auf.
	var config := SoulShepherdFixture.berserk_gameplay_config(1.0)
	config.sacrifice_soul.enabled = true
	var state := SoulShepherdFixture.build(config)

	_steps(state, 150)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)
	assert_false(state.get_souls().has_soul())


func test_the_berserk_waits_until_the_harvest_is_over() -> void:
	var config := SoulShepherdFixture.berserk_gameplay_config(1.0)
	config.soul_harvest.enabled = true
	var state := SoulShepherdFixture.build(config)
	state.take_damage(90.0)
	_steps(state, 30)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)

	for target in state.get_targets(BossCharacter.BOSS_TARGET_ID):
		if target.kind == CombatTarget.Kind.ANCHOR:
			state.take_damage_on(target.target_id, 100.0, BossCharacter.BOSS_TARGET_ID)
	_steps(state, 59)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.EXHAUSTED)
	_steps(state, 2)

	assert_eq(state.get_phase(), BossPhase.Phase.TWO)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)


func test_during_the_berserk_no_harvest_begins() -> void:
	var config := SoulShepherdFixture.berserk_gameplay_config(1.0)
	config.soul_harvest.enabled = true
	var state := SoulShepherdFixture.build(config)
	_steps(state, 10)

	state.take_damage(200.0)
	_steps(state, 10)

	assert_eq(state.get_hp(), 210.0)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)
	assert_null(state.get_harvest())
