extends ArenaCombatTestCase

# Neu (Bericht von Daniel, 14.11.2026: „die Erschöpfung des Seelenhirten wirkt nicht“): Nimmt ein
# Ziel gerade mehr oder weniger Schaden (der erschöpfte Seelenhirte ×1,5, der Warlock im
# Strahlenkreuz der Wut weniger), zeigt die Schadenszahl, was ankommt, und so zählt der Treffer als
# verursachter Schaden. Der Boss bekommt den Wurf und wendet den Faktor selbst an. Grundschaden 1
# (Seed 14 der Waffe: kein Krit).

const BOSS_AIM: Vector2 = Vector2(900.0, 400.0)


func _build_arena_with_fake_boss(multiplier: float) -> BossArena:
	var fake := FakeMultiTargetBoss.new()
	var scene := PackedScene.new()
	scene.pack(fake)
	fake.free()
	fake_cursor = FakeCursorAdapter.new()
	var arena := BossArenaScene.instantiate() as BossArena
	arena.boss_scene = scene
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)
	var boss := arena.get_boss() as FakeMultiTargetBoss
	boss.damage_taken_multiplier = multiplier
	boss.targets = [
		CombatTarget.create(
			BossCharacter.BOSS_TARGET_ID,
			CircleHitbox.create(Vector2(900.0, 400.0), 55.0),
			CombatTarget.Kind.BOSS
		)
	]
	return arena


func _shoot_until_hit(arena: BossArena) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, BOSS_AIM)
	Input.action_release(&"fire")
	var boss := arena.get_boss() as FakeMultiTargetBoss
	for frame in 120:
		arena.run_frame_with_aim(FRAME_S, BOSS_AIM)
		if not boss.damage_by_target.is_empty():
			return


func test_an_exhausted_boss_shows_and_counts_one_and_a_half_times_the_damage() -> void:
	var arena := _build_arena_with_fake_boss(1.5)

	_shoot_until_hit(arena)

	var boss := arena.get_boss() as FakeMultiTargetBoss
	assert_eq(boss.damage_by_target[BossCharacter.BOSS_TARGET_ID], 1.0, "der Boss rechnet selbst")
	assert_eq(arena.get_damage_dealt(), 1.5)
	var label := numbers_of(arena).get_child(0).get_node("%Label") as Label
	assert_eq(label.text, "1,50")


func test_the_soul_shepherd_reports_its_exhaustion_for_the_boss_only() -> void:
	var state := SoulShepherdFixture.build()

	assert_eq(state.get_damage_taken_multiplier(), 1.0)


func test_the_warlock_takes_full_damage_outside_the_beams() -> void:
	assert_eq(WarlockBossFixture.build().get_damage_taken_multiplier(), 1.0)
