extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 5.4, 5.5 und 13.1): Zeichen und zerbrechende Arena.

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


func _trigger(arena: BossArena, trigger: ArchivistBoss.DebugTrigger) -> void:
	BossArenaDebug.trigger_archivist(trigger, ArchivistSection.Section.DECAY, arena)


func _build_decay() -> BossArena:
	var arena := _build()
	_trigger(arena, ArchivistBoss.DebugTrigger.JUMP)
	_frames(arena, 1)
	return arena


func _announcement(arena: BossArena) -> String:
	return (arena.get_node("%Announcement") as Label).text


func _sigil_view(arena: BossArena) -> SigilView:
	return _boss_of(arena).get_node("%SigilView") as SigilView


func _collapse_view(arena: BossArena) -> FloorCollapseView:
	return _boss_of(arena).get_node("%CollapseView") as FloorCollapseView


## Das Zeichen läuft, bis die Kristalle stehen.
func _grow_crystals(arena: BossArena) -> void:
	_trigger(arena, ArchivistBoss.DebugTrigger.JUMP)
	_state_of(arena).jump_to(ArchivistSection.Section.OPENING)
	_trigger(arena, ArchivistBoss.DebugTrigger.SIGIL)
	_state_of(arena).get_sigil().advance(
		23100.0, _state_of(arena).get_collapse().get_whole_centers(), Vector2.ZERO, seeded(2)
	)
	_frames(arena, 1)


func test_the_sign_is_shown_and_the_crystals_are_announced() -> void:
	var arena := _build_decay()
	_trigger(arena, ArchivistBoss.DebugTrigger.SIGIL)
	_frames(arena, 1)
	assert_eq(_announcement(arena), "Merk dir das Zeichen")
	assert_false(_sigil_view(arena).is_sign_shown())
	_frames(arena, 10)
	assert_true(_sigil_view(arena).is_sign_shown())
	_frames(arena, 23)
	assert_false(_sigil_view(arena).is_sign_shown())
	_press(arena, &"debug_archivist_show_solution")
	_frames(arena, 1)
	assert_true(_sigil_view(arena).is_sign_shown())
	_grow_crystals(arena)
	assert_eq(_announcement(arena), "Welches Zeichen?")
	assert_eq(_boss_of(arena).get_targets().size(), 5)


func test_three_fireballs_break_the_right_crystal_and_automatic_hits_do_not_count() -> void:
	var arena := _build_decay()
	_grow_crystals(arena)
	var sigil := _state_of(arena).get_sigil()
	var target_id := ArchivistState.FIRST_CRYSTAL_ID + sigil.get_right_crystal()
	arena._on_effect_hit(Vector2.ZERO, DamageRoll.create(10.0, false), 1.0, target_id)
	assert_eq(sigil.get_hits(sigil.get_right_crystal()), 0)
	assert_eq(_boss_of(arena).deflect_hit(target_id, Vector2.ZERO), "Immun")
	_boss_of(arena).register_fireball_hit(target_id)
	assert_eq(_boss_of(arena).deflect_hit(target_id, Vector2.ZERO), "1 / 3")
	arena._on_fireball_hit(Vector2.ZERO, DamageRoll.create(10.0, true), target_id)
	_boss_of(arena).register_fireball_hit(target_id)
	assert_eq(_boss_of(arena).deflect_hit(target_id, Vector2.ZERO), "Richtig!")
	_frames(arena, 1)
	assert_true(_sigil_view(arena).is_breaking())
	assert_false(_sigil_view(arena).is_blackout_shown())
	assert_true(arena.get_player_vitals().is_alive())


func test_a_wrong_crystal_kills_and_everything_collapses() -> void:
	var arena := _build_decay()
	_grow_crystals(arena)
	var wrong := (_state_of(arena).get_sigil().get_right_crystal() + 1) % 4
	for hit in 3:
		_boss_of(arena).register_fireball_hit(ArchivistState.FIRST_CRYSTAL_ID + wrong)
	_frames(arena, 1)
	assert_true(_sigil_view(arena).is_blackout_shown())
	assert_false(arena.get_player_vitals().is_alive())


func test_a_strike_shows_the_cracks_and_then_the_void() -> void:
	var arena := _build_decay()
	_press(arena, &"debug_invulnerable")
	_trigger(arena, ArchivistBoss.DebugTrigger.STRIKE)
	_frames(arena, 1)
	assert_eq(_announcement(arena), "Der Boden zerbricht!")
	assert_true(_collapse_view(arena).is_dust_shown())
	var collapse := _state_of(arena).get_collapse()
	var plate := -1
	for index in collapse.get_plate_count():
		if collapse.get_state(index) == FloorCollapse.PlateState.CRACKING:
			plate = index
	_frames(arena, 25)
	assert_true(_collapse_view(arena).is_falling(plate))
	var floor_view := _boss_of(arena).get_node("%FloorView") as ArenaFloorView
	var cell := collapse.get_tiles(plate).position + Vector2i.ONE
	assert_gte(floor_view.get_cell_atlas_coords(cell).x, 8, "Abgrund")
	_trigger(arena, ArchivistBoss.DebugTrigger.JUMP)
	_frames(arena, 1)
	assert_lt(floor_view.get_cell_atlas_coords(cell).x, 8, "wieder Boden")


func test_a_fall_costs_forty_percent_and_rescues_the_figure() -> void:
	var arena := _build_decay()
	var player := player_of(arena)
	var collapse := _state_of(arena).get_collapse()
	var plate := collapse.get_plate_at(player.get_hitbox().center)
	collapse._set_plate(plate, FloorCollapse.PlateState.GONE, ArenaFloor.CellKind.VOID)
	var vitals := arena.get_player_vitals()
	_frames(arena, 1)
	assert_almost_eq(vitals.hp, vitals.max_hp * 0.6, 0.3)
	assert_ne(collapse.get_plate_at(player.get_hitbox().center), plate)
	assert_true(_state_of(arena).get_floor().is_walkable_at(player.get_hitbox().center))
	assert_true(vitals.is_invulnerable())
	_frames(arena, 1)
	assert_almost_eq(vitals.hp, vitals.max_hp * 0.6, 0.3, "nur einmal")


func test_a_strike_needs_phase_two() -> void:
	var arena := _build()
	_trigger(arena, ArchivistBoss.DebugTrigger.STRIKE)
	_frames(arena, 1)
	assert_false(_state_of(arena).get_collapse().is_cracking())
