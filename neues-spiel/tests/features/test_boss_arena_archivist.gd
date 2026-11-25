extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 3, 7, 8.1, 13.1 und 15): der Archivar in seiner Arena und der
# Debug-Sprung mit Tasten, Sprungliste und „Debug-Lauf“.

const ARCHIVIST_ARENA_PATH: String = "res://src/features/boss_arena/archivist_arena.tscn"
const AIM: Vector2 = Vector2(100.0, 100.0)
const PLAYER_START_HERE: Vector2 = Vector2(912.0, 888.0)
const DEBUG_ACTIONS: Dictionary[StringName, Key] = {
	&"debug_archivist_next_section": KEY_N,
	&"debug_archivist_restart_section": KEY_B,
	&"debug_archivist_jump_menu": KEY_M,
	&"debug_archivist_show_solution": KEY_C,
}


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


func _record() -> BossRecord:
	return GameState.save_data.boss_records.get("archivist", BossRecord.create_empty())


func test_the_arena_starts_the_fight_in_its_own_size() -> void:
	var arena := _build()

	assert_eq(arena.arena_config.get_size(), Vector2(1824.0, 1008.0))
	assert_eq(player_of(arena).position, PLAYER_START_HERE)
	assert_eq(_state_of(arena).get_position(), Vector2(912.0, 504.0))
	assert_eq(arena.encounter_config.boss_id, "archivist")
	assert_false(_boss_of(arena).heals_on_player_miss())
	_frames(arena, 5)
	assert_eq((arena.get_node("%Announcement") as Label).text, "Das Archiv öffnet sich")


func test_the_boss_shows_his_bolts_and_removes_them_after_a_jump() -> void:
	var arena := _build()
	_frames(arena, 36)
	assert_eq(_boss_of(arena).get_node("%Bolts").get_child_count(), 3)

	_press(arena, &"debug_archivist_restart_section")
	assert_eq(_boss_of(arena).get_node("%Bolts").get_child_count(), 0)


func test_hits_bounce_off_at_the_floor_and_between_the_phases() -> void:
	var arena := _build()
	var boss := _boss_of(arena)
	assert_eq(boss.deflect_hit(0, Vector2.ZERO), "")
	boss.take_damage(1000.0)
	assert_eq(boss.deflect_hit(0, Vector2.ZERO), "Geschützt")
	boss.get_state().jump_to(ArchivistSection.Section.SEALS)
	assert_eq(boss.deflect_hit(0, Vector2.ZERO), "Immun")


func test_the_boss_dies_once_with_his_clip() -> void:
	var arena := _build()
	var boss := _boss_of(arena)
	watch_signals(boss)
	boss.get_state().jump_to(ArchivistSection.Section.DARKNESS)
	boss.take_damage(1000.0)
	boss.take_damage(1000.0)

	assert_signal_emit_count(boss, "defeated", 1)
	assert_eq(boss.get_body().get_animation_name(), &"death")


func test_the_debug_actions_exist_with_their_keys() -> void:
	for action in DEBUG_ACTIONS:
		assert_true(InputMap.has_action(action), action)
		var keycodes: Array[Key] = []
		for action_event in InputMap.action_get_events(action):
			keycodes.append((action_event as InputEventKey).physical_keycode)
		assert_eq(keycodes, [DEBUG_ACTIONS[action]] as Array[Key], action)


func test_the_next_key_goes_round_and_announces_the_section() -> void:
	var arena := _build()
	var sections: Array[ArchivistSection.Section] = []
	for press in 5:
		_press(arena, &"debug_archivist_next_section")
		sections.append(_state_of(arena).get_section())
	assert_eq(
		sections,
		(
			[
				ArchivistSection.Section.SEALS,
				ArchivistSection.Section.DECAY,
				ArchivistSection.Section.DARKNESS,
				ArchivistSection.Section.ENRAGE_TEST,
				ArchivistSection.Section.OPENING
			]
			as Array[ArchivistSection.Section]
		)
	)
	assert_eq((arena.get_node("%Announcement") as Label).text, "Debug: Phase 1")


func test_the_restart_key_begins_the_section_again() -> void:
	var arena := _build()
	_press(arena, &"debug_archivist_next_section")
	_frames(arena, 30)

	_press(arena, &"debug_archivist_restart_section")

	assert_almost_eq(_state_of(arena).get_fight_ms(), 120000.0, 0.01)


func test_a_jump_restores_the_player() -> void:
	var arena := _build()
	var vitals := arena.get_player_vitals()
	vitals.take_damage(60.0)
	arena.get_blink().cooldown.start_ms(5000.0)
	player_of(arena).position = Vector2(100.0, 100.0)

	_press(arena, &"debug_archivist_next_section")

	assert_eq(vitals.hp, vitals.max_hp)
	assert_true(arena.get_blink().is_ready())
	assert_eq(vitals.get_invulnerability_remaining_ms(), 1000.0)
	_frames(arena, 1)
	assert_eq(player_of(arena).position, PLAYER_START_HERE)


func test_the_enrage_test_leaves_the_player_where_he_is() -> void:
	var arena := _build()
	player_of(arena).position = Vector2(100.0, 100.0)

	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.ENRAGE_TEST, arena
	)
	_frames(arena, 1)

	assert_eq(player_of(arena).position, Vector2(100.0, 100.0))


func test_the_enrage_kills_past_shield_and_feather() -> void:
	var arena := _build()
	_state_of(arena).jump_to(ArchivistSection.Section.ENRAGE_TEST)
	arena.get_player_vitals().grant_invulnerability(60000.0)
	_frames(arena, 105)

	assert_eq(arena.get_player_vitals().hp, 0.0)


func test_the_floor_is_made_of_tiles() -> void:
	var arena := _build()
	var view := _boss_of(arena).get_node("%FloorView") as ArenaFloorView

	assert_eq(view.get_used_rect(), Rect2i(0, 0, 38, 21))
	assert_eq(view.scale, Vector2(3.0, 3.0))
	assert_eq(view.get_index(), 0, "unter allem anderen")
	_state_of(arena).get_floor().set_cell(Vector2i(5, 5), ArenaFloor.CellKind.VOID)
	view.show_floor(_state_of(arena).get_floor(), _boss_of(arena).floor_tiles)
	assert_eq(view.get_cell_atlas_coords(Vector2i(5, 4)), Vector2i(4, 1))
	assert_eq(view.get_cell_atlas_coords(Vector2i(5, 5)).y, 0)


func test_the_jump_list_is_closed_at_first_and_greys_out_what_is_missing() -> void:
	var arena := _build()
	var controls := _controls_of(arena)
	assert_false(controls.is_menu_open())
	_press(arena, &"debug_archivist_jump_menu")
	assert_true(controls.is_menu_open())

	var buttons := controls.get_section_buttons()
	assert_eq(buttons.size(), 7)
	assert_eq((buttons[1] as Button).text, "Siegel")
	for index in buttons.size():
		var button := buttons[index] as Button
		assert_eq(button.focus_mode, Control.FOCUS_NONE)
		assert_eq(button.disabled, index in [3, 4], button.text)
	assert_eq(controls.get_mechanic_buttons().size(), 7)
	for index in 7:
		var button := controls.get_mechanic_buttons()[index] as Button
		assert_eq(button.disabled, index > 3, button.text)

	(buttons[5] as Button).pressed.emit()
	assert_eq(_state_of(arena).get_section(), ArchivistSection.Section.DARKNESS)
	_press(arena, &"debug_archivist_jump_menu")
	assert_false(controls.is_menu_open())


func test_an_unbuilt_section_is_no_jump_target() -> void:
	var arena := _build()
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.MAZE, arena
	)

	assert_eq(_state_of(arena).get_section(), ArchivistSection.Section.OPENING)
	assert_false(arena.get_encounter().used_debug_jump)


func test_the_solution_key_toggles_and_does_not_count_as_a_jump() -> void:
	var arena := _build()
	_press(arena, &"debug_archivist_show_solution")
	assert_true(_boss_of(arena).is_solution_visible)
	assert_false(arena.get_encounter().used_debug_jump)
	assert_false(_controls_of(arena).is_debug_run_shown())
	_press(arena, &"debug_archivist_show_solution")
	assert_false(_boss_of(arena).is_solution_visible)


func test_the_invulnerable_key_survives_the_enrage() -> void:
	var arena := _build()
	_press(arena, &"debug_invulnerable")
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.ENRAGE_TEST, arena
	)
	_frames(arena, 110)
	assert_true(_state_of(arena).is_enraged())
	assert_gt(arena.get_player_vitals().hp, 0.0)


func test_a_run_without_a_jump_is_booked() -> void:
	var arena := _build()
	_state_of(arena).jump_to(ArchivistSection.Section.DARKNESS)
	_boss_of(arena).take_damage(1000.0)
	_frames(arena, 30)

	assert_eq(_record().wins, 1)


func test_a_won_run_with_a_jump_is_not_booked() -> void:
	var arena := _build()
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.DARKNESS, arena
	)
	assert_true(_controls_of(arena).is_debug_run_shown())
	_boss_of(arena).take_damage(1000.0)
	_frames(arena, 30)

	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT)
	assert_true((arena.get_node("%ResultScreen") as Control).visible)
	assert_eq(_record().attempts, 0)
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 0.0)


func test_a_lost_run_with_a_jump_is_not_booked() -> void:
	var arena := _build()
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.ENRAGE_TEST, arena
	)
	_frames(arena, 160)

	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.DEFEAT)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(_record().attempts, 0)


func test_a_release_build_has_no_keys_and_no_jump() -> void:
	var arena := _build(false)
	assert_null(_controls_of(arena))
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.NEXT_SECTION, ArchivistSection.Section.OPENING, arena
	)
	assert_eq(_state_of(arena).get_section(), ArchivistSection.Section.OPENING)
	assert_false(arena.get_encounter().used_debug_jump)


func test_the_debug_line_shows_section_time_life_and_next_mechanic() -> void:
	var arena := _build()
	arena.toggle_debug()
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.DECAY, arena
	)
	_frames(arena, 10)
	var line := _boss_of(arena).get_node("%DebugLine") as Label

	assert_true(line.is_visible_in_tree())
	assert_eq(
		line.text,
		(
			"Phase 2 · 2:41 · 70 % · Runengeschoss in 1,6 s"
			+ " · Runenfolge in 14,0 s · Spiegelschild in 19,0 s"
			+ " · Zeichen in 29,0 s · Schlag in 4,0 s"
		)
	)
