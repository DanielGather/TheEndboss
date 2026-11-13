extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 13): die Debug-Anfragen des
# Seelenhirten. Wie beim Warlock übergehen sie Abklingzeit und Phase, aber nicht die Sperren: keine
# zweite Seele, solange eine lebt; kein Gefängnis, Schildträger oder keine Flut während der Ernte;
# der Berserker wartet auf das Ende einer Ernte. Eine abgeschaltete Mechanik bleibt aus. „Nächste
# Ernte“ setzt das Leben auf ihre Schwelle (ohne Ernte: die der nächsten Phase), „Phase 3“ springt
# ohne Ernte dorthin. Dazu die Restzeiten bis zur nächsten Mechanik für die Debug-Zeile.

const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(400.0, 800.0)

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = SoulShepherdFixture.seeded()


func _steps(state: SoulShepherdState, count: int) -> void:
	for step in count:
		state.advance(
			STEP_MS, SoulShepherdFixture.player_at(PLAYER), SoulShepherdFixture.ARENA_SIZE, _rng
		)


# --- Opferseele ---


func test_a_requested_soul_opens_its_portal_in_the_next_step() -> void:
	var state := SoulShepherdFixture.build()
	assert_eq(state.get_souls().get_ms_until_next_soul(), 12000.0)

	state.get_souls().request_spawn()
	_steps(state, 1)

	assert_eq(state.get_souls().get_souls().size(), 1)
	assert_eq(state.get_souls().get_ms_until_next_soul(), 30000.0, "der Takt beginnt neu")


func test_no_second_soul_while_one_lives() -> void:
	var state := SoulShepherdFixture.build()
	state.get_souls().request_spawn()
	_steps(state, 1)

	state.get_souls().request_spawn()
	_steps(state, 1)

	assert_eq(state.get_souls().get_souls().size(), 1)


func test_a_switched_off_soul_stays_off() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.quiet_gameplay_config())

	state.get_souls().request_spawn()
	_steps(state, 1)

	assert_false(state.get_souls().has_soul())


# --- Knochengefängnis ---


func test_a_requested_cage_comes_even_in_phase_one() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.cage_gameplay_config())
	assert_eq(state.get_bone_cage().get_ms_until_next_cast(), -1.0, "in Phase 1 nicht verfügbar")

	state.get_bone_cage().request_cast()
	_steps(state, 1)

	assert_eq(state.get_phase(), BossPhase.Phase.ONE)
	assert_eq(state.get_bone_cage().get_cage().state, BoneCage.State.CASTING)
	assert_eq(state.get_bone_cage().get_ms_until_next_cast(), -1.0, "der erste Takt bleibt")


func test_a_requested_cage_waits_for_the_running_one() -> void:
	# Ohne Abstandsregel: Nur das laufende Gefängnis hält den Wunsch auf.
	var config := SoulShepherdFixture.cage_gameplay_config()
	config.min_gap_between_big_mechanics_s = 0.0
	var state := SoulShepherdFixture.build(config)
	state.get_bone_cage().request_cast()
	_steps(state, 1)
	var first := state.get_bone_cage().get_cage()

	state.get_bone_cage().request_cast()
	_steps(state, 20)
	assert_same(state.get_bone_cage().get_cage(), first)
	_steps(state, 45)

	assert_ne(state.get_bone_cage().get_cage(), first, "nach dem Einschlag kommt der gewünschte")
	assert_not_null(state.get_bone_cage().get_cage())


# --- Schildträger ---


func test_a_requested_bearer_comes_even_in_phase_one_but_only_one() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.bearer_gameplay_config())

	state.get_shield_bearers().request_call()
	_steps(state, 1)
	state.get_shield_bearers().request_call()
	_steps(state, 1)

	assert_eq(state.get_shield_bearers().get_bearers().size(), 1)


func test_the_bearer_rhythm_is_readable() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.bearer_gameplay_config())
	assert_eq(state.get_shield_bearers().get_ms_until_next_call(), -1.0)
	state.take_damage(90.0)

	_steps(state, 1)

	assert_eq(state.get_shield_bearers().get_ms_until_next_call(), 4900.0)


# --- Seelenflut ---


func test_a_requested_flood_comes_in_phase_one_after_the_gap() -> void:
	# Das Gefängnis beginnt im ersten Schritt; die Flut wartet die 3 s der Abstandsregel ab.
	var config := SoulShepherdFixture.cage_gameplay_config()
	config.soul_flood.enabled = true
	var state := SoulShepherdFixture.build(config)
	state.get_bone_cage().request_cast()
	_steps(state, 1)

	state.request_flood()
	_steps(state, 29)
	assert_eq(state.get_soul_flood().get_state(), SweepWallAbility.State.IDLE)
	_steps(state, 1)

	assert_eq(state.get_soul_flood().get_state(), SweepWallAbility.State.TELEGRAPH)
	_steps(state, 200)
	assert_eq(state.get_soul_flood().get_state(), SweepWallAbility.State.IDLE, "nur einmal")


func test_a_switched_off_flood_stays_off() -> void:
	var state := SoulShepherdFixture.build()

	state.request_flood()
	_steps(state, 1)

	assert_eq(state.get_soul_flood().get_state(), SweepWallAbility.State.IDLE)


# --- Seelenernte und Phasen ---


func test_the_next_harvest_begins_with_its_threshold() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.harvest_gameplay_config())

	state.force_next_harvest()
	_steps(state, 1)

	assert_eq(state.get_hp(), 210.0)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)


func test_without_harvest_the_next_threshold_changes_the_phase() -> void:
	var state := SoulShepherdFixture.build()
	state.force_next_harvest()
	_steps(state, 1)
	assert_eq(state.get_phase(), BossPhase.Phase.TWO)

	state.force_next_harvest()
	_steps(state, 1)

	assert_eq(state.get_hp(), 120.0)
	assert_eq(state.get_phase(), BossPhase.Phase.THREE)


func test_in_phase_three_the_next_harvest_changes_nothing() -> void:
	var state := SoulShepherdFixture.build()
	state.take_damage(200.0)
	_steps(state, 1)

	state.force_next_harvest()

	assert_eq(state.get_hp(), 100.0)


func test_phase_three_skips_both_harvests() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.harvest_gameplay_config())

	state.force_phase_three()
	assert_eq(state.get_phase(), BossPhase.Phase.THREE)
	assert_eq(state.get_hp(), 120.0)
	state.take_damage(10.0)
	_steps(state, 1)

	assert_eq(state.get_hp(), 110.0)
	assert_null(state.get_harvest(), "es kommt keine Ernte mehr")


func test_phase_three_ends_a_running_harvest() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.harvest_gameplay_config())
	state.take_damage(90.0)
	_steps(state, 5)
	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)

	state.force_phase_three()
	_steps(state, 1)

	assert_null(state.get_harvest())
	assert_eq(state.get_stance(), SoulShepherdState.Stance.FIGHTING)
	assert_eq(state.get_phase(), BossPhase.Phase.THREE)
	assert_eq(state.get_animation().state, SoulShepherdAnimation.State.IDLE)


# --- Berserker ---


func test_a_requested_berserk_begins_in_the_next_step() -> void:
	var state := SoulShepherdFixture.build(SoulShepherdFixture.berserk_gameplay_config(480.0))
	assert_eq(state.get_berserk().get_ms_until_start(), 480000.0)
	_steps(state, 10)
	assert_eq(state.get_berserk().get_ms_until_start(), 479000.0)

	state.get_berserk().request_start()
	_steps(state, 1)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.BERSERK)
	assert_eq(state.get_berserk().get_ms_until_start(), 0.0)


func test_a_requested_berserk_waits_for_the_harvest() -> void:
	var config := SoulShepherdFixture.berserk_gameplay_config(480.0)
	config.soul_harvest.enabled = true
	var state := SoulShepherdFixture.build(config)
	state.take_damage(90.0)
	_steps(state, 5)

	state.get_berserk().request_start()
	_steps(state, 1)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.HARVESTING)


func test_a_switched_off_berserk_stays_off() -> void:
	var state := SoulShepherdFixture.build()

	state.get_berserk().request_start()
	_steps(state, 1)

	assert_eq(state.get_stance(), SoulShepherdState.Stance.FIGHTING)
