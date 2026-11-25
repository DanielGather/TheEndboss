extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 5.7 und 13.1): die Siegel in der Arena.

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


## Der Sprung zu den Siegeln; nach der Ansage und dem Zeigen sind sie zu treffen.
func _jump_to_seals(arena: BossArena, frames: int) -> void:
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.SEALS, arena
	)
	_frames(arena, frames)


func _view(arena: BossArena) -> SealsView:
	return _boss_of(arena).get_node("%SealsView") as SealsView


func _hit(arena: BossArena, seal: int) -> void:
	arena._on_fireball_hit(Vector2.ZERO, DamageRoll.create(10.0, true), seal + 1)


func test_the_seals_show_their_order_with_numbers() -> void:
	var arena := _build()
	_jump_to_seals(arena, 1)
	assert_eq(
		(arena.get_node("%Announcement") as Label).text,
		"Brich die Siegel in der richtigen Reihenfolge"
	)
	assert_eq(_view(arena).get_sprites().size(), 4)
	_frames(arena, 16)
	var lit := _state_of(arena).get_seals().get_lit_seal()
	assert_eq(_view(arena).get_numbers()[lit].text, "1")
	for seal in 4:
		assert_eq(_view(arena).get_numbers()[seal].visible, seal == lit)
	_frames(arena, 20)
	assert_eq(_boss_of(arena).get_targets().size(), 5)
	assert_true(_view(arena).get_time_label().visible)
	assert_eq(_view(arena).get_time_label().text, "37")
	for seal in 4:
		assert_false(_view(arena).get_numbers()[seal].visible)
		assert_eq(_view(arena).get_sprites()[seal].modulate, Color.WHITE)
	_press(arena, &"debug_archivist_show_solution")
	_frames(arena, 1)
	assert_true(_view(arena).get_numbers()[lit].visible)


func test_hits_show_the_progress_and_a_crit_counts_once() -> void:
	var arena := _build()
	_jump_to_seals(arena, 37)
	var seal := _state_of(arena).get_seals().get_next_seal()
	_boss_of(arena).register_fireball_hit(seal + 1)
	assert_eq(_boss_of(arena).deflect_hit(seal + 1, Vector2.ZERO), "1 / 8")
	assert_eq(_boss_of(arena).deflect_hit(seal + 1, Vector2.ZERO), "Immun", "Glutorbit zählt nicht")
	_hit(arena, seal)
	assert_eq(_state_of(arena).get_seals().get_hits(), 2)
	assert_eq(_view(arena).get_sprites()[seal].animation, ArchivistSealVisualConfig.CLIP_HIT)
	arena._on_effect_hit(Vector2.ZERO, DamageRoll.create(10.0, false), 1.0, seal + 1)
	assert_eq(_state_of(arena).get_seals().get_hits(), 2)


func test_a_wrong_seal_costs_life_and_there_is_no_healing() -> void:
	var arena := _build()
	_jump_to_seals(arena, 37)
	var vitals := arena.get_player_vitals()
	vitals.revive(1.0)
	_hit(arena, (_state_of(arena).get_seals().get_next_seal() + 1) % 4)
	_frames(arena, 1)
	assert_almost_eq(vitals.hp, vitals.max_hp * 0.7, 0.2)
	assert_eq(_boss_of(arena).get_player_healing_multiplier(), 0.0)


func test_the_broken_seals_stay_a_moment_and_phase_two_begins() -> void:
	var arena := _build()
	_jump_to_seals(arena, 37)
	for hit in 32:
		_hit(arena, _state_of(arena).get_seals().get_next_seal())
	_frames(arena, 1)
	assert_eq(_state_of(arena).get_phase(), ArchivistPhase.Phase.DECAY)
	assert_eq(_view(arena).get_sprites()[0].animation, ArchivistSealVisualConfig.CLIP_BROKEN)
	_frames(arena, 10)
	assert_eq(_view(arena).get_sprites().size(), 0)


func test_the_time_limit_kills_and_the_invulnerable_key_survives() -> void:
	var arena := _build()
	_press(arena, &"debug_invulnerable")
	_jump_to_seals(arena, 402)
	assert_true(arena.get_player_vitals().is_alive())
	assert_eq(_state_of(arena).get_phase(), ArchivistPhase.Phase.DECAY)
	_press(arena, &"debug_invulnerable")
	_jump_to_seals(arena, 0)
	_state_of(arena).advance(39990.0, player_of(arena).get_hitbox(), Vector2(1824.0, 1008.0))
	_frames(arena, 1)
	assert_false(arena.get_player_vitals().is_alive())


func test_a_jump_clears_the_seals() -> void:
	var arena := _build()
	_jump_to_seals(arena, 5)
	BossArenaDebug.trigger_archivist(
		ArchivistBoss.DebugTrigger.JUMP, ArchivistSection.Section.DECAY, arena
	)
	_frames(arena, 1)
	assert_eq(_view(arena).get_sprites().size(), 0)
