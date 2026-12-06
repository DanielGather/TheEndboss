extends UiStateTestCase

# Neu, ohne TS-Vorlage: `BossGame.updatePlayerMovement` (TheIdle) in der Arena. Die Eingabe kommt
# über die Actions `move_*` (`Input.get_vector`), die Geschwindigkeit ausschließlich aus
# `get_final_stats().move_speed` (Regel 9), das Delta ist auf `max_frame_delta_ms` der `GameConfig`
# gedeckelt (Beschluss 24), die Grenzen kommen aus der Domain (`ArenaGeometry`). Erwartete Werte
# von Hand gerechnet: Basis-Tempo 400 (`character_config.tres`), die Stiefel tragen den gewürfelten
# Grundwert Bewegungstempo T2 mit Wurf 0 (`gear_affix_config.tres`: 40 * 1,5 = +60),
# Startposition (900, 893), Radius der Hitbox 18. Die Szene selbst
# (Kamera, Hintergrund, Esc, Debug): test_boss_arena.gd.

const BossArenaScene = preload("res://src/features/boss_arena/boss_arena.tscn")
const BOOTS: String = "boots-1"
const MOVE_ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]


func after_each() -> void:
	for action in MOVE_ACTIONS:
		Input.action_release(action)
	super.after_each()


func _build_arena() -> BossArena:
	return add_child_autofree(BossArenaScene.instantiate()) as BossArena


func _player_of(arena: BossArena) -> PlayerCharacter:
	return arena.get_node("%Player") as PlayerCharacter


func _character_with_boots(in_the_active_grid: bool) -> SaveData:
	var base := new_character_with_inventory({})
	var boots := GridItemEntry.create(BOOTS, "gear_feet", 0, 0, 0)
	var boot_values := SaveFixture.rolled_piece(&"move_speed", 2, 0.0)
	if in_the_active_grid:
		return SaveFixture.with_affixes(
			base.with_active_grid([boots] as Array[GridItemEntry]), BOOTS, boot_values
		)
	var storage: Array[GridItemEntry] = []
	storage.append_array(base.storage_grid)
	storage.append(GridItemEntry.create(BOOTS, "gear_feet", 6, 0, 0))
	return SaveFixture.with_affixes(base.with_storage_grid(storage), BOOTS, boot_values)


func test_a_frame_moves_the_player_by_speed_times_time() -> void:
	var arena := _build_arena()
	Input.action_press(&"move_right")

	arena.run_frame(0.1)

	# 400 px/s mal 0,1 s = 40 px nach rechts von (900, 893).
	assert_almost_eq(_player_of(arena).position.x, 940.0, 0.001)
	assert_almost_eq(_player_of(arena).position.y, 893.0, 0.001)


func test_a_diagonal_is_not_faster_than_a_straight_line() -> void:
	var arena := _build_arena()
	Input.action_press(&"move_right")
	Input.action_press(&"move_up")

	arena.run_frame(0.1)

	assert_almost_eq(_player_of(arena).position.distance_to(Vector2(900.0, 893.0)), 40.0, 0.001)


func test_opposite_keys_cancel_each_other() -> void:
	var arena := _build_arena()
	Input.action_press(&"move_left")
	Input.action_press(&"move_right")

	arena.run_frame(0.1)

	assert_eq(_player_of(arena).position, Vector2(900.0, 893.0))


func test_without_input_the_player_stands() -> void:
	var arena := _build_arena()

	arena.run_frame(0.1)

	assert_eq(_player_of(arena).position, Vector2(900.0, 893.0))
	assert_eq(_player_of(arena).get_animation_name(), &"idle")


func test_moving_left_turns_the_player_around() -> void:
	var arena := _build_arena()
	Input.action_press(&"move_left")

	arena.run_frame(0.1)

	assert_eq(_player_of(arena).facing, PlayerMovement.Facing.LEFT)
	assert_eq(_player_of(arena).get_animation_name(), &"walk")


func test_the_speed_comes_from_the_final_stats() -> void:
	# Ohne Ausrüstung: das Basis-Tempo der Charakterwerte (`MOVE_SPEED`: 400).
	var arena := _build_arena()
	Input.action_press(&"move_right")

	arena.run_frame(1.0)

	var expected_speed := GameState.get_final_stats().move_speed.total
	assert_eq(expected_speed, 400.0)
	assert_almost_eq(_player_of(arena).position.x, 900.0 + expected_speed, 0.001)


func test_equipment_in_the_active_grid_makes_the_player_faster() -> void:
	# Stiefel: +60 Tempo, also 460 px/s: 46 px in 0,1 s.
	start_game_with(_character_with_boots(true))
	var arena := _build_arena()
	Input.action_press(&"move_right")

	arena.run_frame(0.1)

	assert_almost_eq(_player_of(arena).position.x, 946.0, 0.001)


func test_equipping_while_the_arena_is_open_changes_the_speed() -> void:
	# `stats_changed` meldet das Anlegen; die Arena liest die Endwerte neu (Regel 9).
	start_game_with(_character_with_boots(false))
	var arena := _build_arena()
	Input.action_press(&"move_right")
	arena.run_frame(0.1)
	assert_almost_eq(_player_of(arena).position.x, 940.0, 0.001)

	var equip := GridMove.create(BOOTS, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))
	assert_true(GameState.move_grid_item(equip).is_ok)
	arena.run_frame(0.1)

	# 940 nach dem ersten Frame ohne Stiefel, danach 46 px in 0,1 s.
	assert_almost_eq(_player_of(arena).position.x, 986.0, 0.001)


func test_a_long_frame_is_capped_to_the_maximum_of_the_game_config() -> void:
	# 5 s Stillstand des Fensters: Es zählt nur max_frame_delta_ms (1000 ms), also 400 px.
	var arena := _build_arena()
	Input.action_press(&"move_left")

	arena.run_frame(5.0)

	assert_almost_eq(_player_of(arena).position.x, 500.0, 0.001)


func test_the_cap_comes_from_the_game_config() -> void:
	var capped_config := GameConfig.new()
	capped_config.max_frame_delta_ms = 100
	var capped_content := game_content.duplicate() as GameContent
	capped_content.game_config = capped_config
	GameState.setup(capped_content, SaveService)
	var arena := _build_arena()
	Input.action_press(&"move_left")

	arena.run_frame(5.0)

	assert_almost_eq(_player_of(arena).position.x, 860.0, 0.001)


func test_the_player_stops_at_the_wall_one_hitbox_radius_before_the_edge() -> void:
	# Breite 1800 minus Radius 18 = 1782: drei gedeckelte Sekunden nach rechts.
	var arena := _build_arena()
	Input.action_press(&"move_right")

	for frame in 3:
		arena.run_frame(1.0)

	assert_eq(_player_of(arena).position.x, 1782.0)


func test_releasing_the_keys_stops_the_player() -> void:
	var arena := _build_arena()
	Input.action_press(&"move_right")
	arena.run_frame(0.1)
	Input.action_release(&"move_right")

	arena.run_frame(0.1)

	assert_almost_eq(_player_of(arena).position.x, 940.0, 0.001)
