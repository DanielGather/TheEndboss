extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 5.8, 5.9 und 13.1): die Flucht im Zustand des Archivars.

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


func _run(seconds: float) -> void:
	for step in roundi(seconds * 20.0):
		state.advance(50.0, player, ARENA)
		var target := state.pull_player_target()
		if target.is_finite():
			player.center = target


func test_all_plates_crack_before_the_flight_and_nobody_falls() -> void:
	state.jump_to(ArchivistSection.Section.DECAY)
	_run(117.9)
	assert_false(state.has_cracked_all())
	_run(0.2)
	assert_true(state.has_cracked_all())
	assert_eq(state.get_collapse().get_whole_centers().size(), 0)
	state.pull_mechanic_hits()
	_run(1.95)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.ESCAPE_CORRIDOR)
	for hit in state.pull_mechanic_hits():
		assert_ne(hit.mechanic, CombatMechanic.Kind.FLOOR_FALL)
	assert_eq(player.center, state.get_corridor().get_start_position())


func test_the_corridor_has_its_own_area_and_boss_place() -> void:
	state.jump_to(ArchivistSection.Section.CORRIDOR)
	_run(1.0)
	assert_eq(state.get_play_rect(), state.get_corridor().get_play_rect())
	assert_eq(state.get_camera_rect().size, ARENA)
	assert_null(state.get_player_floor())
	assert_eq(state.get_position(), state.get_corridor().get_boss_position())
	assert_false(state.has_contact_damage())
	assert_true(state.is_immune())


func test_the_void_costs_forty_percent_a_second() -> void:
	state.jump_to(ArchivistSection.Section.CORRIDOR)
	_run(0.1)
	state.pull_mechanic_hits()
	var lost := 0.0
	for step in 20:
		player.center = state.get_play_rect().position + Vector2(20.0, 20.0)
		state.advance(50.0, player, ARENA)
		for hit in state.pull_mechanic_hits():
			if hit.mechanic == CombatMechanic.Kind.CORRIDOR_VOID:
				assert_true(hit.ignores_invulnerability)
				lost += hit.percent_of_max_hp
	assert_almost_eq(lost, 0.4, 0.001)


func test_the_maze_follows_the_corridor_and_its_exit_leads_to_phase_three() -> void:
	state.jump_to(ArchivistSection.Section.CORRIDOR)
	_run(25.1)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.ESCAPE_MAZE)
	assert_eq(player.center, state.get_maze().get_start_position())
	assert_false(state.is_present())
	assert_eq(state.get_player_floor(), state.get_maze().get_floor())
	state.pull_mechanic_hits()
	var maze := state.get_maze()
	player.center = maze.get_cell_rect(maze.get_layout().exit).get_center()
	_run(0.1)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DARKNESS)
	assert_eq(player.center, Vector2(912.0, 888.0))
	assert_eq(state.get_play_rect(), Rect2(Vector2.ZERO, ARENA))
	assert_eq(state.get_position().distance_to(START) < 20.0, true)
	assert_true(state.pull_mechanic_hits().is_empty())


func test_too_slow_in_the_maze_is_deadly() -> void:
	state.jump_to(ArchivistSection.Section.MAZE)
	_run(24.9)
	for hit in state.pull_mechanic_hits():
		assert_eq(hit.mechanic, CombatMechanic.Kind.MAZE_BEAM)
		assert_almost_eq(hit.percent_of_max_hp, 0.35, 0.0001)
		assert_false(hit.ignores_invulnerability)
	_run(0.1)
	assert_eq(state.pull_mechanic_hits()[-1].kind, MechanicHit.Kind.LETHAL)


func test_the_maze_can_be_rolled_again_only_in_its_phase() -> void:
	state.reroll_maze()
	assert_null(state.get_maze())
	state.jump_to(ArchivistSection.Section.MAZE)
	var first := state.get_maze()
	state.reroll_maze()
	assert_ne(state.get_maze(), first)
	assert_eq(state.pull_player_target(), state.get_maze().get_start_position())


func test_a_jump_leaves_corridor_and_maze() -> void:
	for section: ArchivistSection.Section in [
		ArchivistSection.Section.CORRIDOR, ArchivistSection.Section.MAZE
	]:
		state.jump_to(section)
		_run(1.0)
		state.jump_to(ArchivistSection.Section.OPENING)
		assert_null(state.get_corridor())
		assert_null(state.get_maze())
		assert_eq(state.get_position(), START)
		assert_false(state.pull_player_target().is_finite())
		assert_true(state.get_player_floor().is_walkable_at(START))


func test_the_simulation_knows_neither_corridor_nor_maze() -> void:
	state.has_terrain = false
	state.jump_to(ArchivistSection.Section.CORRIDOR)
	_run(51.0)
	assert_eq(state.get_phase(), ArchivistPhase.Phase.DARKNESS)
	assert_true(state.pull_mechanic_hits().is_empty())
