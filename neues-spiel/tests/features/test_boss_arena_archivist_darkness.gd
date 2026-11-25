extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 5.6, 5.10 und 13.1): Dunkelheit, Laternen, Wut.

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


func _darkness(arena: BossArena) -> DarknessView:
	return _boss_of(arena).get_node("%DarknessView") as DarknessView


func _button(arena: BossArena, index: int) -> void:
	(_controls_of(arena).get_mechanic_buttons()[index] as Button).pressed.emit()
	_frames(arena, 1)


func test_phase_three_gets_dark_with_two_lights() -> void:
	var arena := _build()
	assert_false(_darkness(arena).visible)
	_jump(arena, ArchivistSection.Section.DARKNESS)
	assert_true(_darkness(arena).visible)
	_frames(arena, 15)
	assert_almost_eq(_darkness(arena).get_darkness_alpha(), 0.94, 0.0001)
	var circles := _darkness(arena).get_circles()
	assert_eq(circles.size(), 2)
	var player_position := player_of(arena).position
	assert_eq(circles[0], Vector3(player_position.x, player_position.y, 140.0))
	_jump(arena, ArchivistSection.Section.DECAY)
	assert_false(_darkness(arena).visible)


func test_a_fireball_lights_a_lantern_without_hurting_the_boss() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.DARKNESS)
	var hp := _state_of(arena).get_hp()
	var target_id := ArchivistState.FIRST_LANTERN_ID + 1
	_boss_of(arena).register_fireball_hit(target_id)
	assert_eq(_boss_of(arena).deflect_hit(target_id, Vector2.ZERO), "Entzündet")
	_frames(arena, 1)
	assert_true(_state_of(arena).get_lights().is_burning(1))
	assert_eq(_darkness(arena).get_circles().size(), 3)
	assert_eq(_state_of(arena).get_hp(), hp)
	assert_eq(
		_boss_of(arena).deflect_hit(target_id, Vector2.ZERO), "Immun", "automatischer Treffer"
	)


func test_the_sign_glows_and_the_rune_shimmers_in_the_dark() -> void:
	var arena := _build()
	_press(arena, &"debug_invulnerable")
	_jump(arena, ArchivistSection.Section.DARKNESS)
	_state_of(arena).start_sigil()
	_frames(arena, 12)
	assert_eq(_darkness(arena).get_circles().size(), 3, "Figur, Archivar, Zeichen")
	_jump(arena, ArchivistSection.Section.DARKNESS)
	player_of(arena).position = Vector2(60.0, 950.0)
	_state_of(arena).start_runes()
	var runes := _state_of(arena).get_runes()
	var was_shown := false
	for frame in 60:
		_frames(arena, 1)
		if runes.get_step() != RuneSequence.Step.SHOW:
			assert_false(_darkness(arena).get_hint_rect().has_area())
			continue
		was_shown = true
		var rect := runes.get_field_rect(runes.get_lit_field())
		var is_lit := DarknessLights.is_lit(rect.get_center(), _darkness(arena).get_circles())
		assert_eq(_darkness(arena).get_hint_rect(), Rect2() if is_lit else rect)
	assert_true(was_shown)


func test_the_debug_buttons_light_all_and_hide_the_darkness() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.DARKNESS)
	_button(arena, 5)
	assert_eq(_darkness(arena).get_circles().size(), 6)
	_frames(arena, 15)
	_button(arena, 6)
	assert_eq(_darkness(arena).get_darkness_alpha(), 0.0)
	_button(arena, 6)
	_press(arena, &"debug_archivist_show_solution")
	_frames(arena, 1)
	assert_almost_eq(_darkness(arena).get_darkness_alpha(), 0.5, 0.0001, "Lösung: halbdunkel")


func test_unlit_lanterns_glow_in_the_dark() -> void:
	var arena := _build()
	assert_eq(_darkness(arena).get_glowing_lanterns(), [] as Array[int], "noch hell")
	_jump(arena, ArchivistSection.Section.DARKNESS)
	_frames(arena, 15)
	assert_eq(_darkness(arena).get_glowing_lanterns(), [0, 1, 2, 3] as Array[int])
	_state_of(arena).light_lantern(1)
	_frames(arena, 1)
	assert_eq(_darkness(arena).get_glowing_lanterns(), [0, 2, 3] as Array[int])


func test_the_bottom_lantern_stands_clear_of_start_and_rune_fields() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.DARKNESS)
	var center := _state_of(arena).get_lights().get_center(1)
	assert_eq(center, Vector2(984.0, 888.0))
	assert_gt(center.distance_to(arena.arena_config.get_player_start_position()), 70.0)
	# Das Runenraster der Phase 3 endet bei y = 864.
	assert_gt(center.y, 864.0)


func test_the_announcement_follows_the_head_of_the_figure() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.DARKNESS)
	var label := arena.get_node("%Announcement") as OverheadAnnouncement
	var centers: Array[Vector2] = []
	for place: Vector2 in [Vector2(912.0, 700.0), Vector2(700.0, 600.0)]:
		player_of(arena).position = place
		await wait_process_frames(2)
		label._process(0.0)
		var head := player_of(arena).get_global_transform_with_canvas().origin
		assert_almost_eq(label.get_global_rect().get_center().x, head.x, 1.0)
		assert_lt(label.get_global_rect().end.y, head.y)
		centers.append(label.get_global_rect().get_center())
	assert_lt(centers[1].x, centers[0].x)


func test_the_enrage_counts_down() -> void:
	var arena := _build()
	var view := _boss_of(arena).get_node("%EnrageView") as EnrageView
	_jump(arena, ArchivistSection.Section.DARKNESS)
	assert_false(view.visible)
	_jump(arena, ArchivistSection.Section.ENRAGE_TEST)
	assert_true(view.visible)
	assert_eq(view.get_time_label().text, "10")
	_frames(arena, 50)
	assert_eq(view.get_time_label().text, "5")


func test_the_victory_ends_the_darkness() -> void:
	var arena := _build()
	_jump(arena, ArchivistSection.Section.DARKNESS)
	_boss_of(arena).take_damage(100000.0)
	assert_false(_darkness(arena).visible)
