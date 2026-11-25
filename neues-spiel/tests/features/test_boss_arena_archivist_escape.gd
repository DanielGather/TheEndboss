extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 5.8, 5.9 und 13.1): Korridor und Labyrinth.

const ARCHIVIST_ARENA_PATH: String = "res://src/features/boss_arena/archivist_arena.tscn"
const AIM: Vector2 = Vector2(100.0, 100.0)


func _build(is_debug_build: bool = true) -> BossArena:
	start_game_with(SaveData.create_new(game_content))
	fake_cursor = FakeCursorAdapter.new()
	var arena := (load(ARCHIVIST_ARENA_PATH) as PackedScene).instantiate() as BossArena
	arena.is_debug_build = is_debug_build
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	return arena


## Frames zu 100 ms.
func _frames(arena: BossArena, count: int) -> void:
	for frame in count:
		arena.run_frame_with_aim(0.1, AIM)


func _boss_of(arena: BossArena) -> ArchivistBoss:
	return arena.get_boss() as ArchivistBoss


func _state_of(arena: BossArena) -> ArchivistState:
	return _boss_of(arena).get_state()


func _controls_of(arena: BossArena) -> ArchivistDebugControls:
	var found := arena.find_children("*", "ArchivistDebugControls", true, false)
	return found[0] as ArchivistDebugControls if not found.is_empty() else null


func _press(arena: BossArena, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_controls_of(arena)._unhandled_input(event)


func _jump(arena: BossArena, section: ArchivistSection.Section) -> void:
	BossArenaDebug.trigger_archivist(ArchivistBoss.DebugTrigger.JUMP, section, arena)
	_frames(arena, 1)


func _node(arena: BossArena, node_name: String) -> Node:
	return _boss_of(arena).get_node("%" + node_name)


func _announcement(arena: BossArena) -> String:
	return (arena.get_node("%Announcement") as Label).text


func test_the_jump_into_the_corridor_moves_figure_and_camera() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.CORRIDOR)
	var corridor := _state_of(arena).get_corridor()
	assert_eq(player_of(arena).position, corridor.get_start_position())
	assert_eq(arena.get_viewport().get_camera_2d().position, corridor.get_view().get_center())
	assert_false((_node(arena, "ScreenFade") as ScreenFade).is_shown(), "ohne Schwarzblende")
	assert_true((_node(arena, "CorridorView") as CorridorView).visible)
	var layer := (_node(arena, "CorridorView") as CorridorView).get_floor_layer()
	assert_eq(layer.get_used_rect(), Rect2i(0, -2, 184, 13))
	_frames(arena, 20)
	assert_gt(_state_of(arena).get_corridor().get_shots().size(), 0)
	# Die Kamera läuft erst nach dem Schritt der Figur weiter, höchstens einen Frame weit.
	var play_rect := _state_of(arena).get_play_rect().grow(28.0)
	assert_true(play_rect.has_point(player_of(arena).position))


func test_the_void_kills_who_stays_behind() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.CORRIDOR)
	_frames(arena, 70)
	assert_false(arena.get_player_vitals().is_alive())


func test_the_arena_falls_into_the_corridor_with_a_blackout() -> void:
	var arena := _build()
	_press(arena, &"debug_invulnerable")
	_jump(arena, ArchivistSection.Section.DECAY)
	_frames(arena, 1180)
	assert_eq(_announcement(arena), "Die Arena stürzt ein!")
	_frames(arena, 20)
	assert_eq(_state_of(arena).get_phase(), ArchivistPhase.Phase.ESCAPE_CORRIDOR)
	assert_eq(_announcement(arena), "Lauf!")
	assert_true((_node(arena, "ScreenFade") as ScreenFade).is_shown())
	_frames(arena, 7)
	assert_false((_node(arena, "ScreenFade") as ScreenFade).is_shown())
	assert_eq(arena.get_player_vitals().hp, arena.get_player_vitals().max_hp)


func test_the_maze_hides_the_boss_and_shows_walls_and_time() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.MAZE)
	var maze := _state_of(arena).get_maze()
	assert_eq(player_of(arena).position, maze.get_start_position())
	assert_false(_boss_of(arena).get_body().visible)
	assert_eq(_boss_of(arena).get_targets().size(), 0)
	assert_eq(_boss_of(arena).get_contact_hitboxes().size(), 0)
	var view := _node(arena, "MazeView") as MazeView
	assert_eq(view.get_time_label().text, "25")
	assert_gte(view.get_wall_layer().get_cell_atlas_coords(Vector2i.ZERO).y, 3)
	_press(arena, &"debug_archivist_jump_menu")
	(_controls_of(arena).get_mechanic_buttons()[4] as Button).pressed.emit()
	_frames(arena, 1)
	assert_ne(_state_of(arena).get_maze(), maze)


func test_the_exit_brings_the_figure_back_into_the_arena() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.MAZE)
	var maze := _state_of(arena).get_maze()
	player_of(arena).position = maze.get_cell_rect(maze.get_layout().exit).get_center()
	_frames(arena, 2)
	assert_eq(_state_of(arena).get_phase(), ArchivistPhase.Phase.DARKNESS)
	assert_eq(player_of(arena).position, arena.arena_config.get_player_start_position())
	assert_true((_node(arena, "ScreenFade") as ScreenFade).is_shown())
	assert_true(_boss_of(arena).get_body().visible)
	assert_eq(_boss_of(arena).get_targets()[0].kind, CombatTarget.Kind.BOSS)
	assert_eq(_boss_of(arena).get_targets().size(), 3, "er und die 2 Laternen")
	assert_eq(arena.get_viewport().get_camera_2d().position, Vector2(912.0, 504.0))


func test_a_jump_back_shows_the_arena_again() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.MAZE)
	_jump(arena, ArchivistSection.Section.DECAY)
	assert_false((_node(arena, "MazeView") as MazeView).visible)
	assert_true(_boss_of(arena).get_body().visible)
	assert_eq(player_of(arena).position, arena.arena_config.get_player_start_position())
