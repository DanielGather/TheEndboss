extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.4, 5.5 und 5.12): Zeichen, zerbrechende Arena und der
# Abstand der großen Mechaniken im Zustand des Archivars.

const GAMEPLAY: String = "res://src/config/archivist/archivist_gameplay_config.tres"
const VISUAL: String = "res://src/config/archivist/archivist_visual_config.tres"
const ARENA: Vector2 = Vector2(1824.0, 1008.0)
const START: Vector2 = Vector2(912.0, 504.0)

var player: CircleHitbox
var state: ArchivistState


func before_each() -> void:
	player = CircleHitbox.create(Vector2(912.0, 800.0), 18.0)
	state = ArchivistState.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		START,
		PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0)
	)
	state.rng.seed = 3
	state.jump_to(ArchivistSection.Section.DECAY)


func _run(seconds: float) -> void:
	for step in roundi(seconds * 20.0):
		state.advance(50.0, player, ARENA)


## Die Figur steht immer auf heilem Boden.
func _keep_player_safe() -> void:
	player.center = state.get_collapse().get_rescue_point(player.center)


func test_the_first_strike_and_the_first_sign_come_at_their_times() -> void:
	_run(4.9)
	assert_eq(state.get_strike_count(), 0)
	_run(0.2)
	assert_eq(state.get_strike_count(), 1)
	assert_true(state.get_collapse().is_cracking())
	assert_eq(state.get_animation().state, ArchivistAnimation.State.ATTACK01)
	state.jump_to(ArchivistSection.Section.OPENING)
	assert_null(state.get_strike_timer(), "nur in Phase 2")
	assert_null(state.get_sigil_timer())
	state.start_strike()
	assert_false(state.get_collapse().is_cracking())
	state.jump_to(ArchivistSection.Section.DARKNESS)
	assert_almost_eq(state.get_sigil_timer().get_remaining_ms(), 35000.0, 0.1)


func test_the_big_mechanics_keep_five_seconds() -> void:
	var windows: Array[Vector2] = []
	for seed_value in 4:
		before_each()
		state.rng.seed = seed_value
		windows.clear()
		var was_wave := false
		var was_crystals := false
		var strikes := 0
		var wave_start := 0.0
		var crystal_start := 0.0
		for step in 2390:
			_keep_player_safe()
			state.advance(50.0, player, ARENA)
			var now := step * 0.05
			var runes := state.get_runes()
			var is_wave := runes != null and runes.get_step() == RuneSequence.Step.WAVES
			var sigil := state.get_sigil()
			var is_crystals := sigil != null and sigil.get_step() == SigilMemory.Step.CRYSTALS
			if is_wave and not was_wave:
				wave_start = now
			if was_wave and not is_wave:
				windows.append(Vector2(wave_start, now))
			if is_crystals and not was_crystals:
				crystal_start = now
			if was_crystals and not is_crystals:
				windows.append(Vector2(crystal_start, now))
			if state.get_strike_count() > strikes:
				strikes = state.get_strike_count()
				windows.append(Vector2(now, now + 2.5))
			was_wave = is_wave
			was_crystals = is_crystals
		assert_gt(strikes, 2)
		assert_gt(windows.size(), strikes + 2, "auch Wellen und Kristalle")
		for index in windows.size():
			for other in index:
				var first := (
					windows[index] if windows[index].x < windows[other].x else windows[other]
				)
				var second := windows[other] if first == windows[index] else windows[index]
				assert_gte(second.x - first.y, 4.8, "%s %s" % [first, second])


func test_a_rune_sequence_never_uses_a_broken_field() -> void:
	for seed_value in 6:
		before_each()
		state.rng.seed = seed_value
		for step in 2390:
			_keep_player_safe()
			state.advance(50.0, player, ARENA)
			var runes := state.get_runes()
			if runes == null:
				continue
			for field in runes.get_shown_fields():
				var center := runes.get_field_rect(field).get_center()
				if not state.get_floor().is_walkable_at(center):
					fail_test("Feld %d ist Abgrund" % field)
					return
	pass_test("alle Felder blieben heil")


func test_the_way_between_two_steps_is_whole() -> void:
	# Die mittlere Spalte des 4 × 4-Rasters fehlt bis auf eine Reihe: Kein Schritt führt darüber.
	for tile_x in range(16, 22):
		for tile_y in range(6, 15):
			state.get_floor().set_cell(Vector2i(tile_x, tile_y), ArenaFloor.CellKind.VOID)
	for attempt in 30:
		state.start_runes()
		var shown := state.get_runes().get_shown_fields()
		for step in range(1, shown.size()):
			var from := Vector2i(shown[step - 1] % 4, floori(shown[step - 1] / 4.0))
			var to := Vector2i(shown[step] % 4, floori(shown[step] / 4.0))
			var crosses := (from.x == 0) != (to.x == 0) or (from.x == 3) != (to.x == 3)
			assert_false(crosses and (from.y < 3 or to.y < 3), "%s nach %s" % [from, to])


func test_a_fall_costs_forty_percent_and_rescues() -> void:
	state.get_floor().set_cell(Vector2i(19, 16), ArenaFloor.CellKind.VOID)
	state.get_collapse()._states[state.get_collapse().get_plate_at(player.center)] = (
		FloorCollapse.PlateState.GONE
	)
	_run(0.05)
	var hit := state.pull_mechanic_hits()[0]
	assert_eq(hit.mechanic, CombatMechanic.Kind.FLOOR_FALL)
	assert_almost_eq(hit.percent_of_max_hp, 0.4, 0.0001)
	assert_true(hit.ignores_invulnerability)
	var vitals := PlayerVitals.create(100.0)
	assert_true(hit.apply_to(vitals))
	assert_eq(vitals.get_invulnerability_remaining_ms(), 1000.0)
	var target := state.pull_player_target()
	assert_true(state.get_floor().is_walkable_at(target))
	assert_ne(
		state.get_collapse().get_plate_at(target), state.get_collapse().get_plate_at(player.center)
	)
	assert_false(state.pull_player_target().is_finite(), "nur einmal")


func test_the_boss_stands_still_and_shows_the_sign() -> void:
	state.start_sigil()
	_run(0.1)
	var position := state.get_position()
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.ATTACK02)
	_run(1.2)
	assert_eq(state.get_position(), position)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.CHANNEL)
	_run(2.1)
	assert_eq(state.get_animation().held_state, ArchivistAnimation.State.IDLE)


func test_wrong_crystals_and_the_time_limit_kill() -> void:
	state.jump_to(ArchivistSection.Section.OPENING)
	state.start_sigil()
	_run(23.3)
	assert_eq(state.get_object_targets().size(), 4)
	state.pull_mechanic_hits()
	var wrong := (state.get_sigil().get_right_crystal() + 1) % 4
	for hit in 3:
		state.hit_crystal(wrong)
	var kill := state.pull_mechanic_hits()[0]
	assert_eq(kill.kind, MechanicHit.Kind.LETHAL)
	assert_eq(kill.mechanic, CombatMechanic.Kind.SIGIL_COLLAPSE)
	_run(0.05)
	assert_null(state.get_sigil())

	state.start_sigil()
	_run(30.5)
	state.pull_mechanic_hits()
	_run(1.0)
	assert_eq(state.pull_mechanic_hits()[0].mechanic, CombatMechanic.Kind.SIGIL_COLLAPSE)


func test_the_crystals_stay_away_from_the_edge() -> void:
	for seed_value in 10:
		state.jump_to(ArchivistSection.Section.OPENING)
		state.rng.seed = seed_value
		state.start_sigil()
		_run(23.3)
		for target in state.get_object_targets():
			assert_true(Rect2(Vector2.ZERO, ARENA).grow(-150.0).has_point(target.hitbox.center))


func test_a_phase_change_mends_the_floor_and_ends_the_sign() -> void:
	_run(8.0)
	assert_lt(state.get_collapse().get_whole_centers().size(), 84)
	state.start_sigil()
	_run(112.2)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.ESCAPE_CORRIDOR)
	assert_eq(state.get_collapse().get_whole_centers().size(), 84)
	assert_true(state.get_floor().is_walkable_at(START))
	assert_null(state.get_sigil())


func test_the_simulated_figure_breaks_the_right_crystal_on_whole_ground() -> void:
	var boss := SimulatedArchivist.create(
		load(GAMEPLAY) as ArchivistGameplayConfig,
		load(VISUAL) as ArchivistVisualConfig,
		START,
		PlayerCombatProfile.create(1.0, 100.0, 1.0, 100.0),
		BossTierModifiers.new()
	)
	boss._state.jump_to(ArchivistSection.Section.DECAY)
	for step in 480:
		boss._state.advance(50.0, player, ARENA)
	assert_eq(boss._state.get_collapse().get_whole_centers().size(), 84)
	boss._state.start_sigil()
	for step in 470:
		boss._state.advance(50.0, player, ARENA)
	for hit in 3:
		var aimed := boss.choose_aim_target()
		assert_eq(aimed.kind, CombatTarget.Kind.CRYSTAL)
		boss.take_damage_on(aimed.target_id, 1.0)
	assert_eq(boss.choose_aim_target().kind, CombatTarget.Kind.BOSS)


func test_phase_two_ends_early_once_the_floor_is_reached_and_the_runes_are_over() -> void:
	state.take_damage(1000.0)
	_run(14.0)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DECAY, "noch keine Runenfolge")
	_run(3.0)
	while state.get_runes() != null:
		_run(0.05)
	state.start_sigil()
	_run(1.0)
	assert_false(state.has_cracked_all(), "das Zeichen läuft noch")
	while state.get_sigil() != null:
		_run(0.05)
	_run(0.1)
	assert_true(state.has_cracked_all(), "der Einsturz warnt vorher")
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DECAY)
	_run(2.1)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.ESCAPE_CORRIDOR)


func test_phase_two_keeps_its_time_above_the_floor() -> void:
	_run(110.0)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DECAY)
