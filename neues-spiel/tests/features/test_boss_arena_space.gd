extends ArenaCombatTestCase

# Neu (PRD Boss4_Archivar, Abschnitte 4, 6 und 15): Boden, Bereich, Kamera, Treffer mit Art und
# Versetzen in der Arena, mit einem Test-Boss. Start der Figur (900, 893), Blink 250 weit.

const AIM: Vector2 = Vector2(100.0, 100.0)
const BOLT: CombatMechanic.Kind = CombatMechanic.Kind.ARCHIVIST_BOLT


func _build(effect_id: String = "") -> BossArena:
	var save := SaveData.create_new(game_content)
	if effect_id != "":
		save = save.with_active_grid([GridItemEntry.create("ring", "copper_ring", 0, 0, 0)])
		save = save.with_storage_grid([] as Array[GridItemEntry])
		var qualities: Dictionary[String, int] = {"ring": ItemQuality.Tier.ARTWORK}
		var effects: Dictionary[String, String] = {"ring": effect_id}
		save = save.with_quality_data(qualities, effects, save.quality_pity)
	start_game_with(save)
	var fake := FakeSpaceBoss.new()
	var scene := PackedScene.new()
	scene.pack(fake)
	fake.free()
	fake_cursor = FakeCursorAdapter.new()
	var arena := BossArenaScene.instantiate() as BossArena
	arena.boss_scene = scene
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	return arena


func _boss_of(arena: BossArena) -> FakeSpaceBoss:
	return arena.get_boss() as FakeSpaceBoss


func _hit(arena: BossArena, hit: MechanicHit) -> void:
	_boss_of(arena).hits = [hit] as Array[MechanicHit]
	arena.run_frame_with_aim(FRAME_S, AIM)


func test_a_boss_without_own_space_uses_the_arena() -> void:
	var boss := MinimalTestBoss.new()
	autofree(boss)

	assert_null(boss.get_floor())
	assert_eq(boss.get_play_rect(ARENA_SIZE), Rect2(Vector2.ZERO, ARENA_SIZE))
	assert_eq(boss.get_camera_rect(ARENA_SIZE), Rect2(Vector2.ZERO, ARENA_SIZE))
	assert_eq(boss.pull_mechanic_hits(), [] as Array[MechanicHit])
	assert_eq(boss.pull_player_relocation(), Vector2.INF)


func test_the_player_glides_along_the_floor_of_the_boss() -> void:
	var arena := _build()
	var arena_floor := ArenaFloor.create(Vector2.ZERO, Vector2i(38, 22), 48.0)
	for y in 22:
		arena_floor.set_cell(Vector2i(20, y), ArenaFloor.CellKind.VOID)
	_boss_of(arena).arena_floor = arena_floor
	Input.action_press(&"move_right")
	for frame in 30:
		arena.run_frame_with_aim(FRAME_S, AIM)

	var hitbox := player_of(arena).get_hitbox()
	assert_almost_eq(hitbox.center.x, 960.0 - hitbox.radius, 0.02)


func test_a_blink_stops_at_a_wall_and_passes_the_void() -> void:
	var arena := _build()
	var arena_floor := ArenaFloor.create(Vector2.ZERO, Vector2i(38, 22), 48.0)
	for y in 22:
		arena_floor.set_cell(Vector2i(20, y), ArenaFloor.CellKind.WALL)
	_boss_of(arena).arena_floor = arena_floor
	Input.action_press(&"move_right")
	arena.try_blink()
	assert_lt(player_of(arena).get_hitbox().center.x, 960.0)

	arena_floor.fill(ArenaFloor.CellKind.VOID)
	player_of(arena).position = PLAYER_START
	arena.get_blink().cooldown.start_ms(0.0)
	arena.try_blink()
	assert_eq(player_of(arena).position, PLAYER_START + Vector2(250.0, 0.0))


func test_the_play_rect_bounds_player_crosshair_and_fireball() -> void:
	var arena := _build()
	_boss_of(arena).play_rect = Rect2(0.0, 1400.0, 3000.0, 432.0)
	player_of(arena).position = Vector2(2500.0, 1600.0)
	arena.run_frame_with_aim(FRAME_S, Vector2(2500.0, 100.0))
	assert_eq(player_of(arena).position, Vector2(2500.0, 1600.0))
	var crosshair := (arena.get_node("%AimCursor") as AimCursor).get_crosshair_position()
	assert_eq(crosshair, Vector2(2500.0, 1400.0))

	weapon_of(arena).launch(
		Vector2(2500.0, 1600.0), 0.0, FireballCombatStats.create(1.0, 0.0, 1.0, 0.0)
	)
	arena.run_frame_with_aim(FRAME_S, AIM)
	assert_eq(weapon_of(arena).get_projectiles().size(), 1, "noch im Bereich")


func test_the_camera_follows_the_camera_rect_each_frame() -> void:
	var arena := _build()
	var camera := arena.get_node("%Camera") as Camera2D
	arena.fit_camera_to(Vector2(1800.0, 1013.0))
	assert_eq(camera.position, ARENA_SIZE / 2.0)

	_boss_of(arena).camera_rect = Rect2(100.0, 1400.0, 900.0, 432.0)
	arena.run_frame_with_aim(FRAME_S, AIM)

	assert_eq(camera.position, Vector2(550.0, 1616.0))
	assert_almost_eq(camera.zoom.x, 2.0, 0.0001)


func test_a_percent_hit_goes_past_the_spark_shield() -> void:
	var arena := _build("spark_shield")
	var vitals := arena.get_player_vitals()
	_hit(arena, MechanicHit.percent(BOLT, 0.4))

	assert_almost_eq(vitals.hp / vitals.max_hp, 0.6, 0.01)
	assert_eq(arena._defense.get_charges(), arena._defense.get_max_charges())


func test_the_feather_catches_a_percent_death_but_no_lethal_hit() -> void:
	var arena := _build("phoenix_feather")
	var vitals := arena.get_player_vitals()
	_hit(arena, MechanicHit.percent(BOLT, 1.0))
	assert_true(vitals.is_alive())

	arena = _build("phoenix_feather")
	_boss_of(arena).contacts = [player_of(arena).get_hitbox()] as Array[CircleHitbox]
	_hit(arena, MechanicHit.lethal(BOLT))
	assert_false(arena.get_player_vitals().is_alive(), "auch nicht über den Kontakt")
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.DEFEAT)


func test_the_debug_invulnerability_protects_from_lethal_hits() -> void:
	var arena := _build()
	arena.player_debug_invulnerable = true
	_hit(arena, MechanicHit.lethal(BOLT))

	assert_true(arena.get_player_vitals().is_alive())


func test_the_boss_relocates_the_player_once() -> void:
	var arena := _build()
	_boss_of(arena).relocation = Vector2(300.0, 400.0)
	arena.run_frame_with_aim(FRAME_S, AIM)
	assert_eq(player_of(arena).position, Vector2(300.0, 400.0))

	player_of(arena).position = Vector2(500.0, 400.0)
	arena.run_frame_with_aim(FRAME_S, AIM)
	assert_eq(player_of(arena).position, Vector2(500.0, 400.0))
