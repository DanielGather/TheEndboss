extends ArenaCombatTestCase

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 4, 7 und 14): die Arena gegen den
# Seelenhirten, eine geerbte Szene von boss_arena.tscn wie beim Deathknight. Ein Fehlschuss heilt
# ihn nicht, Regeneration wirkt nur zur Hälfte, das Profil der Figur (Leben 238 statt 100) lässt
# seine Mechaniken mehr Schaden machen, und er steht als dritter Boss im Roster. Beute gibt es noch
# nicht (keine Beutetabelle, wie beim Deathknight).

const SOUL_SHEPHERD_ARENA_PATH: String = "res://src/features/boss_arena/soul_shepherd_arena.tscn"
const LEFT_AIM: Vector2 = Vector2(100.0, 902.0)


func _build_soul_shepherd_arena() -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := (load(SOUL_SHEPHERD_ARENA_PATH) as PackedScene).instantiate() as BossArena
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)
	return arena


func _boss_of(arena: BossArena) -> SoulShepherdBoss:
	return arena.get_boss() as SoulShepherdBoss


func test_the_arena_fights_the_soul_shepherd() -> void:
	var arena := _build_soul_shepherd_arena()

	assert_true(arena.get_boss() is SoulShepherdBoss)
	assert_eq(arena.encounter_config.boss_id, "soul_shepherd")
	assert_eq(arena.encounter_config.display_name, "Der Seelenhirte")


func test_the_camera_shakes_when_the_boss_asks_for_it() -> void:
	# Jeder Boss hat `shake_requested` (Entscheidung mit Daniel), die Arena verbindet es immer.
	var arena := _build_soul_shepherd_arena()
	var camera := arena.get_node("%Camera") as DungeonCamera

	assert_true(arena.get_boss().shake_requested.is_connected(camera.shake))


func test_the_content_knows_the_soul_shepherd_without_loot() -> void:
	assert_not_null(game_content.get_boss_encounter("soul_shepherd"))
	assert_null(game_content.get_boss_loot_table("soul_shepherd"))


func test_the_roster_has_the_soul_shepherd_with_his_arena() -> void:
	var roster := load("res://src/features/boss_arena/boss_roster.tres") as BossRoster

	var entry := roster.get_entry("soul_shepherd")

	assert_not_null(entry)
	assert_true(entry.enabled)
	assert_eq(entry.arena_scene.resource_path, SOUL_SHEPHERD_ARENA_PATH)
	assert_eq(roster.validate(game_content), [] as Array[String])


func test_a_miss_does_not_heal_the_soul_shepherd() -> void:
	var arena := _build_soul_shepherd_arena()
	_boss_of(arena).take_damage(50.0)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, LEFT_AIM)
	Input.action_release(&"fire")

	run_frames(arena, 120, LEFT_AIM)

	assert_eq(_boss_of(arena).get_state().get_hp(), 1950.0, "2000 Leben minus 50")


func test_regeneration_works_at_half() -> void:
	# 10 Leben pro Sekunde, eine Sekunde, Seelenkälte 0,5: +5.
	use_base_stats({Stats.StatKey.HP_REGEN: 10.0})
	var arena := _build_soul_shepherd_arena()
	arena.get_player_vitals().take_damage(50.0)

	arena.run_frame_with_aim(1.0, LEFT_AIM)

	assert_almost_eq(arena.get_player_vitals().hp, 55.0, 0.0001)


func test_the_arena_checks_feasibility_with_the_naked_character() -> void:
	# PRD 12: Tempo 400, Blink 250, Feuerball alle 0,5 s.
	var arena := _build_soul_shepherd_arena()

	var baseline := arena.build_player_baseline()

	assert_eq(baseline.move_speed, 400.0)
	assert_eq(baseline.blink_distance, 250.0)
	assert_eq(baseline.player_radius, 18.0)
	assert_eq(baseline.fireball_cooldown_s, 0.5)
	assert_eq(baseline.arena_size, Vector2(1800.0, 1013.0))
	assert_eq(_boss_of(arena).find_feasibility_problems(baseline), [] as Array[String])


func test_the_boss_reports_an_unfeasible_config() -> void:
	var arena := _build_soul_shepherd_arena()
	var boss := _boss_of(arena)
	boss.gameplay_config = SoulShepherdFixture.gameplay_config()
	boss.gameplay_config.bone_cage.radius = 232.0

	var problems := boss.find_feasibility_problems(arena.build_player_baseline())

	assert_string_contains(" ".join(problems), "bone_cage")


func test_an_announcement_of_the_boss_shows_at_the_top_and_goes_away() -> void:
	# PRD 10: kurze Texte oben in der Mitte; hier 50 ms statt der echten Dauer.
	fake_cursor = FakeCursorAdapter.new()
	var arena := (load(SOUL_SHEPHERD_ARENA_PATH) as PackedScene).instantiate() as BossArena
	arena.encounter_ui_config = arena.encounter_ui_config.duplicate() as BossEncounterUiConfig
	arena.encounter_ui_config.announcement_duration_ms = 50.0
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	var label := arena.get_node("%Announcement") as Label
	assert_false(label.visible)

	arena.get_boss().announced.emit("Gefangen!")
	assert_true(label.visible)
	assert_eq(label.text, "Gefangen!")
	arena.get_boss().announced.emit("Seelenflut!")
	assert_eq(label.text, "Seelenflut!", "eine neue ersetzt die alte")
	await wait_seconds(0.2)

	assert_false(label.visible)


func test_the_real_announcements_last_long_enough_to_read() -> void:
	var arena := _build_soul_shepherd_arena()

	assert_eq(arena.encounter_ui_config.announcement_duration_ms, 1800.0)


func test_more_life_of_the_player_no_longer_makes_the_mechanics_hit_harder() -> void:
	# Handschuhe mit +54 Leben (Leben T1, Wurf 0: 36 * 1,5): Seit der Balancing-Leiter (14.11.2026)
	# ist die Anpassung an die Ausrüstung aus (Anteil 0), das Grabfeld bleibt bei 18. Der Boss
	# wächst über seine Stufen.
	start_game_with_active_item("gear_hands", single_value(&"life", 1))
	var arena := _build_soul_shepherd_arena()
	assert_eq(arena.get_player_vitals().max_hp, 154.0, "das Leben ist wirklich höher")

	var damage := _boss_of(arena).get_state().get_grave_field().get_damage()

	assert_almost_eq(damage, 18.0, 0.0001)
