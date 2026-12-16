extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 2, 3, 5.1, 5.10, 5.11 und 15): Phasen nach Zeit,
# Phasengrenzen, Wut, Runengeschoss, Bewegung und Debug-Sprung des Archivars. Zeiten aus dem PRD.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VISUAL: String = "res://src/config/archivist/archivist_visual_config.tres"
const ARENA: Vector2 = Vector2(1824.0, 1008.0)
const START: Vector2 = Vector2(912.0, 504.0)

var player: CircleHitbox
var state: ArchivistState


func before_each() -> void:
	# 350 entfernt: im Band, er bleibt stehen.
	player = CircleHitbox.create(START + Vector2(0.0, 350.0), 18.0)
	state = _create()


func _create(profile: PlayerCombatProfile = null, hp_factor: float = 1.0) -> ArchivistState:
	var used := profile if profile != null else PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0)
	return ArchivistState.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		START,
		used,
		hp_factor
	)


## Lässt die Zeit in Schritten zu 50 ms vergehen; gibt den Schaden zurück.
func _run(seconds: float) -> float:
	var damage := 0.0
	for step in roundi(seconds * 20.0):
		damage += state.advance(50.0, player, ARENA)
	return damage


func test_the_phases_follow_the_time() -> void:
	var expected: Dictionary[float, ArchivistPhase.Phase] = {
		119.0: ArchivistPhase.Phase.OPENING,
		121.0: ArchivistPhase.Phase.SEALS,
		161.0: ArchivistPhase.Phase.DECAY,
		281.0: ArchivistPhase.Phase.ESCAPE_CORRIDOR,
		306.0: ArchivistPhase.Phase.ESCAPE_MAZE,
		331.0: ArchivistPhase.Phase.DARKNESS,
	}
	var elapsed := 0.0
	for second in expected:
		_run(second - elapsed)
		elapsed = second
		assert_eq(state.get_phase(), expected[second], "%s s" % second)


func test_the_enrage_kills_at_eight_minutes_and_not_before() -> void:
	state.jump_to(ArchivistSection.Section.ENRAGE_TEST)
	_run(9.9)
	assert_false(state.is_enraged())
	assert_eq(state.pull_mechanic_hits().size(), 0)

	_run(0.2)
	var hit := state.pull_mechanic_hits()[0]
	assert_eq(hit.kind, MechanicHit.Kind.LETHAL)
	assert_false(hit.is_dodgeable)


func test_a_jump_drops_open_hits_and_mends_the_floor() -> void:
	state.jump_to(ArchivistSection.Section.ENRAGE_TEST)
	_run(10.1)
	state.get_floor().set_cell(Vector2i(3, 3), ArenaFloor.CellKind.VOID)

	state.jump_to(ArchivistSection.Section.OPENING)

	assert_eq(state.pull_mechanic_hits().size(), 0)
	assert_eq(state.get_floor().get_cell(Vector2i(3, 3)), ArenaFloor.CellKind.FLOOR)
	assert_eq(Vector2(state.get_floor().size) * state.get_floor().cell_size, ARENA)


func test_hasty_time_makes_everything_shorter() -> void:
	# Die Arena gibt bei „Hastig“ das 1,15-fache Delta: 105 s sind 120,75 s Boss-Zeit.
	for step in 2100:
		state.advance(50.0 * 1.15, player, ARENA)

	assert_eq(state.get_phase(), ArchivistPhase.Phase.SEALS)


func test_the_life_stops_at_the_floor_and_then_the_boss_is_protected() -> void:
	state.take_damage(1000.0)
	assert_almost_eq(state.get_hp(), 350.0, 0.001, "70 % von 500")
	assert_true(state.is_protected())

	state.jump_to(ArchivistSection.Section.DECAY)
	state.take_damage(1000.0)
	assert_almost_eq(state.get_hp(), 200.0, 0.001, "40 % von 500")

	state.jump_to(ArchivistSection.Section.DARKNESS)
	assert_false(state.is_protected())
	state.take_damage(1000.0)
	assert_true(state.is_defeated())


func test_the_boss_is_immune_between_the_phases() -> void:
	for section: ArchivistSection.Section in [
		ArchivistSection.Section.SEALS,
		ArchivistSection.Section.CORRIDOR,
		ArchivistSection.Section.MAZE
	]:
		state.jump_to(section)
		var hp := state.get_hp()
		state.take_damage(50.0)
		assert_true(state.is_immune())
		assert_eq(state.get_hp(), hp)


func test_life_and_damage_do_not_follow_the_gear() -> void:
	# Doppelter Schaden, doppeltes Leben: Er bleibt, wie er ist (PRD Boss-Bedingungen, Abschnitt 3).
	state = _create(PlayerCombatProfile.create(2.0, 200.0, 1.0, 100.0), 1.1)

	assert_almost_eq(state.get_max_hp(), 500.0 * 1.1, 0.01)
	assert_almost_eq(_run_until_hit(), 24.0, 0.01)


## Der Schaden des ersten Treffers (die Mitte des Fächers trifft die stehende Figur).
func _run_until_hit() -> float:
	for step in 200:
		var damage := state.advance(50.0, player, ARENA)
		if damage > 0.0:
			return damage
	return 0.0


func test_a_bolt_leaves_the_book_at_frame_seven() -> void:
	_run(3.0)
	assert_eq(state.get_animation().state, ArchivistAnimation.State.ATTACK01)
	assert_eq(state.get_bolts()[ArchivistPhase.Phase.OPENING].get_orbs().size(), 0)

	# Bild 7 bei 14 fps: 6 / 14 = 0,43 s.
	_run(0.45)
	assert_eq(state.get_bolts()[ArchivistPhase.Phase.OPENING].get_orbs().size(), 3)
	_run(0.4)
	assert_ne(state.get_animation().state, ArchivistAnimation.State.ATTACK01)


func test_no_bolt_comes_in_corridor_and_maze() -> void:
	state.jump_to(ArchivistSection.Section.CORRIDOR)
	assert_eq(_run(40.0), 0.0)
	assert_eq(state.get_ms_until_next_bolt(), -1.0)


func test_a_hit_does_not_interrupt_the_throw_and_comes_every_600_ms() -> void:
	state.take_damage(1.0)
	assert_eq(state.get_animation().state, ArchivistAnimation.State.HURT)
	_run(0.35)
	state.take_damage(1.0)
	assert_ne(state.get_animation().state, ArchivistAnimation.State.HURT)
	_run(2.65)
	state.take_damage(1.0)
	assert_eq(state.get_animation().state, ArchivistAnimation.State.ATTACK01)


func test_he_keeps_his_distance_inside_the_middle_third() -> void:
	var area := Rect2(608.0, 336.0, 608.0, 336.0).grow(0.1)
	for player_center: Vector2 in [START + Vector2(50.0, 0.0), Vector2(60.0, 60.0), ARENA]:
		state = _create()
		player = CircleHitbox.create(player_center, 18.0)
		var last := state.get_position()
		for step in 200:
			state.advance(50.0, player, ARENA)
			assert_true(area.has_point(state.get_position()))
			assert_lte(state.get_position().distance_to(last), 90.0 * 0.05 + 0.01)
			last = state.get_position()
	state = _create()
	player = CircleHitbox.create(START + Vector2(50.0, 0.0), 18.0)
	_run(10.0)
	assert_gt(state.get_position().distance_to(player.center), 245.0)


func test_in_the_band_he_stands_still() -> void:
	_run(2.0)
	assert_eq(state.get_position(), START)


# Debug-Sprung (PRD 13.1)


func test_every_jump_lands_at_the_time_life_and_phase_of_the_table() -> void:
	var expected: Dictionary[ArchivistSection.Section, Array] = {
		ArchivistSection.Section.OPENING: [0.0, 1.0, ArchivistPhase.Phase.OPENING],
		ArchivistSection.Section.SEALS: [120.0, 0.7, ArchivistPhase.Phase.SEALS],
		ArchivistSection.Section.DECAY: [160.0, 0.7, ArchivistPhase.Phase.DECAY],
		ArchivistSection.Section.CORRIDOR: [280.0, 0.4, ArchivistPhase.Phase.ESCAPE_CORRIDOR],
		ArchivistSection.Section.MAZE: [305.0, 0.4, ArchivistPhase.Phase.ESCAPE_MAZE],
		ArchivistSection.Section.DARKNESS: [330.0, 0.4, ArchivistPhase.Phase.DARKNESS],
		ArchivistSection.Section.ENRAGE_TEST: [470.0, 0.4, ArchivistPhase.Phase.DARKNESS],
	}
	_run(7.0)
	for section in expected:
		state.jump_to(section)
		assert_almost_eq(state.get_fight_ms(), (expected[section][0] as float) * 1000.0, 0.001)
		assert_almost_eq(state.get_hp(), (expected[section][1] as float) * 500.0, 0.001)
		assert_eq(state.get_phase(), expected[section][2] as ArchivistPhase.Phase)
		assert_eq(state.get_section(), section)
		assert_eq(state.get_position(), START)
		for phase in state.get_bolts():
			assert_eq(state.get_bolts()[phase].get_orbs().size(), 0)


func test_the_jump_targets_move_with_the_config() -> void:
	var gameplay := (load(GAMEPLAY) as ArchivistGameplayConfig).duplicate(true)
	gameplay.timeline.opening_s = 100.0
	assert_eq(gameplay.timeline.get_section_start_s(ArchivistSection.Section.DECAY), 140.0)
	assert_eq(gameplay.timeline.get_section_start_s(ArchivistSection.Section.ENRAGE_TEST), 470.0)


func test_a_jump_restarts_the_clocks() -> void:
	_run(2.5)
	state.jump_to(ArchivistSection.Section.OPENING)
	assert_eq(state.get_ms_until_next_bolt(), 3000.0)
	state.jump_to(ArchivistSection.Section.ENRAGE_TEST)
	assert_eq(state.get_ms_until_next_bolt(), 2800.0)
	assert_almost_eq(state.get_phase_remaining_ms(), 10000.0, 0.01)


func test_a_defeated_boss_does_not_jump() -> void:
	state.jump_to(ArchivistSection.Section.DARKNESS)
	state.take_damage(1000.0)
	state.jump_to(ArchivistSection.Section.OPENING)
	assert_true(state.is_defeated())


func test_the_next_section_goes_round() -> void:
	var seen: Array[ArchivistSection.Section] = [ArchivistSection.Section.OPENING]
	for step in 7:
		seen.append(ArchivistSection.get_next(seen[-1]))
	assert_eq(
		seen,
		(
			[
				ArchivistSection.Section.OPENING,
				ArchivistSection.Section.SEALS,
				ArchivistSection.Section.DECAY,
				ArchivistSection.Section.CORRIDOR,
				ArchivistSection.Section.MAZE,
				ArchivistSection.Section.DARKNESS,
				ArchivistSection.Section.ENRAGE_TEST,
				ArchivistSection.Section.OPENING
			]
			as Array[ArchivistSection.Section]
		)
	)
