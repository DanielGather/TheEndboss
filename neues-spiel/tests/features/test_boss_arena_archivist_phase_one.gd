extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 5.2, 5.3 und 9): Runenfolge und Spiegelschild in der Arena.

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


func test_the_debug_button_shows_a_rune_sequence_with_its_solution() -> void:
	var arena := _build()
	var view := _boss_of(arena).get_node("%RuneView") as RuneSequenceView
	(_controls_of(arena).get_mechanic_buttons()[0] as Button).pressed.emit()
	_frames(arena, 1)
	assert_eq(view.get_fields().size(), 9)
	assert_true(view.get_fields()[0].show_behind_parent, "der Takt-Ring liegt darüber")
	assert_false(view.is_reverse_shown())
	assert_eq((arena.get_node("%Announcement") as Label).text, "Der Archivar öffnet das Buch")
	assert_false(view.get_solution_labels()[0].visible)

	_press(arena, &"debug_archivist_show_solution")
	_frames(arena, 22)
	assert_true(view.get_solution_labels()[0].visible)
	var boss_alpha := _boss_of(arena).get_body().modulate.a
	assert_almost_eq(boss_alpha, 0.35, 0.001, "verdeckt das mittlere Feld nicht")
	var lit := _state_of(arena).get_runes().get_lit_field()
	assert_eq(view.get_fields()[lit].animation, ArchivistRuneVisualConfig.CLIP_GLOW)

	_press(arena, &"debug_archivist_restart_section")
	_frames(arena, 1)
	assert_eq(view.get_fields().size(), 0, "ein Sprung räumt die Felder weg")


func test_a_wave_kills_the_player_outside_the_fields() -> void:
	var arena := _build()
	_state_of(arena).start_runes()
	arena.get_player_vitals().grant_invulnerability(60000.0)
	player_of(arena).position = Vector2(60.0, 60.0)
	_frames(arena, 67)
	assert_true(arena.get_player_vitals().is_alive())
	_frames(arena, 3)
	assert_false(arena.get_player_vitals().is_alive())


func test_only_fireballs_are_thrown_back() -> void:
	var arena := _build()
	var vitals := arena.get_player_vitals()
	_state_of(arena).start_mirror()
	_frames(arena, 12)
	vitals.revive(1.0)
	var roll := DamageRoll.create(10.0, false)
	arena._on_effect_hit(Vector2.ZERO, roll, 1.0, 0)
	_frames(arena, 1)
	assert_eq(vitals.hp, vitals.max_hp, "Glutorbit wird nur abgewehrt")
	assert_eq(_state_of(arena).get_hp(), _state_of(arena).get_max_hp())

	arena._on_fireball_hit(Vector2.ZERO, roll, 0)
	_frames(arena, 1)
	assert_almost_eq(vitals.hp, vitals.max_hp * 0.9, 0.2)
	assert_eq(_state_of(arena).get_hp(), _state_of(arena).get_max_hp())
	assert_true((_boss_of(arena).get_node("%MirrorView") as MirrorShieldView).is_reflect_shown())


func test_the_invulnerable_key_survives_wave_and_mirror() -> void:
	var arena := _build()
	_press(arena, &"debug_invulnerable")
	_state_of(arena).start_runes()
	_frames(arena, 85)
	_state_of(arena).start_mirror()
	_frames(arena, 12)
	arena._on_fireball_hit(Vector2.ZERO, DamageRoll.create(10.0, false), 0)
	_frames(arena, 1)
	assert_true(arena.get_player_vitals().is_alive())
	assert_eq(arena.get_player_vitals().hp, arena.get_player_vitals().max_hp)


func test_a_defeated_boss_has_no_waves_left() -> void:
	var arena := _build()
	_state_of(arena).jump_to(ArchivistSection.Section.DARKNESS)
	_state_of(arena).start_runes()
	_frames(arena, 5)
	_boss_of(arena).take_damage(1000.0)
	_frames(arena, 1)
	var view := _boss_of(arena).get_node("%RuneView") as RuneSequenceView
	assert_eq(view.get_fields().size(), 0)
	assert_eq(_boss_of(arena).get_body().modulate.a, 1.0)
	_frames(arena, 130)
	assert_true(arena.get_player_vitals().is_alive())
	assert_eq(_boss_of(arena).get_body().get_animation_name(), &"death")


func test_his_touch_is_harmless_during_a_rune_sequence() -> void:
	var arena := _build()
	assert_eq(_boss_of(arena).get_contact_hitboxes().size(), 1)
	_state_of(arena).start_runes()
	player_of(arena).position = _state_of(arena).get_position()
	_frames(arena, 1)
	assert_eq(_boss_of(arena).get_contact_hitboxes().size(), 0)
	assert_eq(arena.get_player_vitals().hp, arena.get_player_vitals().max_hp)
