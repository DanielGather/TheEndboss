extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.4, 3.5 und 3.7): Seelenflut und
# Abstandsregel im Boss. Ohne Ernte wechselt die Phase direkt; Phase 3 beginnt mit dem Treffer auf
# 40 % im nächsten Schritt. Die erste Flut kommt 18 s später (Vorwarnung 1,2 s, dann fährt die Wand
# mit 700 pro Sekunde einmal durch die Arena), danach alle 18 s. Der Schaden wächst mit dem Leben
# der Figur (35 × 1,966 = 68,81). In Ernte II fährt einmal eine Flut, sobald der Zauber die Hälfte
# erreicht; in Ernte I nie. Gefängnis und Flut starten nie innerhalb von 3 s zueinander.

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


## Ein Boss, der mit dem nächsten Schritt in Phase 3 wechselt (Leben auf 40 %).
func _phase_three(
	gameplay: SoulShepherdGameplayConfig, profile: PlayerCombatProfile = null
) -> SoulShepherdState:
	var state := SoulShepherdFixture.build(gameplay, profile)
	state.take_damage(180.0)
	return state


func _flood_state(state: SoulShepherdState) -> SweepWallAbility.State:
	return state.get_soul_flood().get_state()


# --- Phase 3 ---


func test_the_first_flood_comes_eighteen_seconds_into_phase_three() -> void:
	var state := _phase_three(SoulShepherdFixture.flood_gameplay_config())

	_steps(state, 179)
	assert_eq(state.get_phase(), BossPhase.Phase.THREE)
	assert_eq(_flood_state(state), SweepWallAbility.State.IDLE)
	_steps(state, 1)

	assert_eq(_flood_state(state), SweepWallAbility.State.TELEGRAPH)
	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.CAST)


func test_no_flood_before_phase_three() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.flood_gameplay_config())
	state.take_damage(90.0)

	_steps(state, 400)

	assert_eq(state.get_phase(), BossPhase.Phase.TWO)
	assert_eq(_flood_state(state), SweepWallAbility.State.IDLE)


func test_the_flood_hits_once_and_grows_with_the_life_of_the_player() -> void:
	var state := _phase_three(
		SoulShepherdFixture.flood_gameplay_config(), SoulShepherdFixture.strong_profile()
	)
	_steps(state, 180)

	var damage := _steps(state, 45)

	assert_almost_eq(damage, 42.0 * 1.966, 0.0001)
	assert_gt(state.get_soulburn().get_remaining_ms(), 0.0)


# --- Seelenernte ---


func _harvest_flood_config() -> SoulShepherdGameplayConfig:
	var config := SoulShepherdFixture.harvest_gameplay_config()
	config.soul_flood.enabled = true
	return config


## Ernte I: Leben auf 70 %, bis zu den Ankern, alle zerstören, erschöpft bis Phase 2.
func _finish_first_harvest(state: SoulShepherdState) -> void:
	state.take_damage(90.0)
	_steps(state, 20)
	for target in state.get_targets(BossCharacter.BOSS_TARGET_ID):
		if target.kind == CombatTarget.Kind.ANCHOR:
			state.take_damage_on(target.target_id, 100.0, BossCharacter.BOSS_TARGET_ID)
	for step in 100:
		_steps(state, 1)
		if state.get_phase() == BossPhase.Phase.TWO:
			return


func test_in_the_first_harvest_no_flood_comes() -> void:
	var state := SoulShepherdFixture.build(_harvest_flood_config())
	state.take_damage(90.0)
	var flood_steps := 0

	for step in 250:
		_steps(state, 1)
		if _flood_state(state) != SweepWallAbility.State.IDLE:
			flood_steps += 1

	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)
	assert_eq(flood_steps, 0)


func test_in_the_second_harvest_one_flood_comes_at_half_the_cast() -> void:
	var state := SoulShepherdFixture.build(_harvest_flood_config())
	_finish_first_harvest(state)
	state.take_damage(state.get_hp() - 120.0)
	_steps(state, 1)
	var starts := 0
	var progress_at_start := -1.0
	var was_idle := true

	for step in 300:
		var progress_before := state.get_harvest().get_cast_progress()
		_steps(state, 1)
		var is_idle := _flood_state(state) == SweepWallAbility.State.IDLE
		if was_idle and not is_idle:
			starts += 1
			assert_lt(progress_before, 0.5)
			progress_at_start = state.get_harvest().get_cast_progress()
		was_idle = is_idle

	assert_eq(starts, 1)
	assert_gte(progress_at_start, 0.5)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)


func test_the_harvest_ends_a_running_flood() -> void:
	var state := SoulShepherdFixture.build(_harvest_flood_config())
	_finish_first_harvest(state)
	state.get_soul_flood().request_cast()
	_steps(state, 13)
	assert_eq(_flood_state(state), SweepWallAbility.State.SWEEPING)

	state.take_damage(state.get_hp() - 120.0)
	_steps(state, 1)

	assert_eq(_flood_state(state), SweepWallAbility.State.IDLE)


# --- Abstandsregel ---


func _cage_and_flood_config(flood_cooldown_s: float) -> SoulShepherdGameplayConfig:
	var config := SoulShepherdFixture.cage_gameplay_config()
	config.soul_flood.enabled = true
	config.soul_flood.cooldown_s = flood_cooldown_s
	return config


func test_a_flood_waits_three_seconds_after_the_cage() -> void:
	# Das Gefängnis beginnt bei 8 s, die Flut wäre bei 8,5 s fällig.
	var state := _phase_three(_cage_and_flood_config(8.5))

	_steps(state, 80)
	assert_not_null(state.get_bone_cage().get_cage())
	_steps(state, 29)
	assert_eq(_flood_state(state), SweepWallAbility.State.IDLE)
	_steps(state, 1)

	assert_eq(_flood_state(state), SweepWallAbility.State.TELEGRAPH)


func test_a_cage_waits_three_seconds_after_the_flood() -> void:
	# Die Flut beginnt bei 7 s, das Gefängnis wäre bei 8 s fällig.
	var state := _phase_three(_cage_and_flood_config(7.0))

	_steps(state, 70)
	assert_eq(_flood_state(state), SweepWallAbility.State.TELEGRAPH)
	_steps(state, 29)
	assert_null(state.get_bone_cage().get_cage())
	_steps(state, 1)

	assert_not_null(state.get_bone_cage().get_cage())
