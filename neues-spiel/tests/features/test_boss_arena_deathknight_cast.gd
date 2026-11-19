extends ArenaEncounterTestCase

# Neu, ohne Vorbild in TheIdle: Der Flächenzauber in der Arena gegen den Deathknight. Solange der
# Boss ein Schild hat, zaubert er; ist der Zauber fertig, ist der Schaden an der Figur tödlich (egal
# wie viel Leben sie hat, auch während der Unverwundbarkeit) und der Kampf verloren. Das Schild zu
# brechen unterbricht den Zauber. Die Phase beginnt mit dem Kampf und bei jeder Erneuerung des
# Schilds (50 % und 25 % des Lebens). Die Mechanik:
# tests/domain/combat/test_deathknight_state_cast.gd.
#
# Zahlen: Der Zauber dauert hier 1000 ms (die echte Config 30 000, die Zeit des Tests wäre zu lang):
# 70 Frames zu 16 ms sind 1120 ms. Schild 50, Leben 100, Basis-Angriffsschaden 1.

const DeathknightArenaScene = preload("res://src/features/boss_arena/deathknight_arena.tscn")
const CAST_FRAMES: int = 70


func _build_arena(cast_duration_ms: float = 1000.0) -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := DeathknightArenaScene.instantiate() as BossArena
	arena.is_debug_build = true
	arena.boss_rng = seeded(1)
	arena.boss_loot_rng = seeded(3)
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)

	var boss := arena.get_boss() as DeathknightBoss
	var config := boss.config.duplicate() as DeathknightConfig
	DeathknightFixture.keep_first_values(config)
	DeathknightFixture.make_still(config)
	config.area_cast = AreaCastConfig.new()
	config.area_cast.cast_duration_ms = cast_duration_ms
	boss.config = config
	boss.begin(arena.arena_config.get_boss_start_position())
	return arena


func test_the_cast_begins_with_the_fight() -> void:
	var arena := _build_arena()

	run_frames(arena, 5, AIM)

	assert_true((arena.get_boss() as DeathknightBoss).get_state().get_area_cast().is_casting())


func test_the_finished_cast_kills_the_player_with_full_life() -> void:
	var arena := _build_arena()
	var vitals := arena.get_player_vitals()
	assert_eq(vitals.hp, vitals.max_hp)

	run_frames(arena, CAST_FRAMES, AIM)

	assert_eq(vitals.hp, 0.0)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.DEFEAT)


func test_the_cast_kills_a_player_who_is_invulnerable() -> void:
	var arena := _build_arena()
	arena.get_player_vitals().grant_invulnerability(100000.0)

	run_frames(arena, CAST_FRAMES, AIM)

	assert_eq(arena.get_player_vitals().hp, 0.0)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.DEFEAT)


func test_the_player_with_a_huge_life_dies_too() -> void:
	var arena := _build_arena()
	arena.get_player_vitals().set_max_hp(1.0e9)
	arena.get_player_vitals().hp = 1.0e9

	run_frames(arena, CAST_FRAMES, AIM)

	assert_eq(arena.get_player_vitals().hp, 0.0)


func test_the_player_survives_before_the_cast_is_done() -> void:
	var arena := _build_arena()

	run_frames(arena, 50, AIM)

	assert_gt(arena.get_player_vitals().hp, 0.0)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)


func test_breaking_the_shield_in_time_saves_the_player() -> void:
	var arena := _build_arena()
	run_frames(arena, 20, AIM)

	arena.get_boss().take_damage(50.0)
	run_frames(arena, 400, AIM)

	var vitals := arena.get_player_vitals()
	assert_eq(vitals.hp, vitals.max_hp)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)
	assert_false((arena.get_boss() as DeathknightBoss).get_state().get_area_cast().is_casting())


func test_the_fireballs_of_the_player_break_the_shield() -> void:
	# Mit dem echten Feuerball (Schaden 1): 50 Treffer wären nötig; ein Treffer nimmt 1 vom Schild.
	var arena := _build_arena(100000.0)

	hit_the_boss_once(arena)

	assert_eq((arena.get_boss() as DeathknightBoss).get_shield_fraction(), 0.98)
	assert_true((arena.get_boss() as DeathknightBoss).get_state().get_area_cast().is_casting())


func test_the_next_phase_starts_a_new_cast_at_half_life() -> void:
	var arena := _build_arena()
	run_frames(arena, 30, AIM)
	arena.get_boss().take_damage(100.0)
	assert_eq(arena.get_boss().get_hp_fraction(), 0.5)

	run_frames(arena, 30, AIM)
	assert_eq(
		arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING, "die Zeit beginnt neu"
	)
	run_frames(arena, 50, AIM)

	assert_eq(arena.get_player_vitals().hp, 0.0, "der zweite Zauber wird fertig")


func test_a_cast_that_kills_books_a_defeat() -> void:
	var arena := _build_arena()

	run_frames(arena, CAST_FRAMES, AIM)
	run_frames(arena, 80, AIM)

	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT)
	assert_eq(GameState.save_data.boss_records["deathknight"].attempts, 1)
	assert_eq(GameState.save_data.boss_records["deathknight"].wins, 0)


func test_breaking_the_shield_just_before_the_end_still_saves_the_player() -> void:
	var arena := _build_arena()
	run_frames(arena, 60, AIM)
	arena.get_boss().take_damage(50.0)

	run_frames(arena, 30, AIM)

	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RUNNING)


func test_the_tint_covers_the_whole_arena_while_casting() -> void:
	var arena := _build_arena()

	run_frames(arena, 30, AIM)

	var telegraph := arena.get_boss().get_node("%AreaTelegraph") as AreaTelegraph
	assert_gt(telegraph.get_progress(), 0.4)
	assert_lt(telegraph.get_progress(), 0.6)
