extends ArenaCombatTestCase

# Portiert aus `BossGame.mount`, `update`, `applyDamageToBoss` und `applyMissHealToBoss`
# (BossGame.ts, TheIdle): Der Warlock steht in der Arena (Mitte (900, 506,5)), der Feuerball der
# Spielfigur trifft ihn statt des Übungsziels (das es mit Boss nicht gibt), jeder Treffer senkt sein
# Leben um den Schaden aus den Endwerten (Regel 9, unverändert aus 7b), jeder Fehlschuss heilt ihn
# um 2 %, bei 0 Leben ist er besiegt (Signal `boss_defeated`; das Ergebnis des Kampfes:
# test_boss_arena_encounter.gd und test_boss_arena_result.gd). Die
# Referenz hat dazu keinen Test, alle Tests sind neu. Zahlen: Basis-Angriffsschaden 1, Seed 14 (kein
# Krit), Boss mit Radius 55 und 100 Leben; die Figur steht bei (900, 893), die Stabspitze bei (972,
# 902).
#
# Der Weg zum Boss: Von (972, 902) zum Zielpunkt (900, 506) sind rund 402 Einheiten, bei 700 pro
# Sekunde rund 0,57 s oder 36 Frames (Treffer am Rand des Kreises schon vorher).

const BOSS_POINT: Vector2 = Vector2(900.0, 506.0)


func _boss_of(arena: BossArena) -> WarlockBoss:
	return arena.get_boss()


## Ein Schuss auf den Boss, danach Frames, bis er getroffen hat (höchstens `limit`).
func _hit_the_boss_once(arena: BossArena, limit: int = 120) -> void:
	var boss := _boss_of(arena)
	var health_before := boss.get_state().get_hp()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, BOSS_POINT)
	Input.action_release(&"fire")
	for frame in limit:
		arena.run_frame_with_aim(FRAME_S, BOSS_POINT)
		if boss.get_state().get_hp() < health_before:
			return


# --- Der Boss in der Arena ---


func test_a_release_arena_without_a_boss_scene_has_no_boss() -> void:
	assert_null(build_arena().get_boss())


func test_the_arena_has_the_warlock_in_its_middle() -> void:
	var arena := build_arena_with_boss()

	assert_not_null(_boss_of(arena))
	assert_eq(_boss_of(arena).get_hitbox().center, Vector2(900.0, 506.5))
	assert_eq(_boss_of(arena).get_hitbox().radius, 55.0)
	assert_eq(_boss_of(arena).get_hp_fraction(), 1.0)


func test_the_boss_lies_between_the_floor_and_the_player() -> void:
	var arena := build_arena_with_boss()
	var floor_node := arena.get_node("%Floor") as Node
	var player_node := arena.get_node("%Player") as Node

	assert_lt(floor_node.get_index(), _boss_of(arena).get_index())
	assert_lt(_boss_of(arena).get_index(), player_node.get_index())


func test_there_is_no_practice_target_and_no_readout_with_a_boss() -> void:
	var arena := build_arena_with_boss(null, true)

	assert_null(arena.get_practice_target())
	assert_null(arena.get_practice_readout())


func test_the_boss_uses_the_gameplay_config_the_arena_was_given() -> void:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.max_hp = 250.0

	var arena := build_arena_with_boss(gameplay)

	assert_eq(_boss_of(arena).get_max_hp(), 250.0)


func test_the_boss_uses_the_random_generator_the_arena_was_given() -> void:
	var arena := build_arena_with_boss()

	assert_same(_boss_of(arena).rng, arena.boss_rng)


func test_the_boss_scene_of_the_arena_is_the_warlock() -> void:
	var scene := load("res://src/features/boss_arena/boss_arena.tscn") as PackedScene
	var arena := scene.instantiate() as BossArena

	assert_not_null(arena.boss_scene)
	assert_eq(arena.boss_scene.resource_path, "res://src/features/boss_arena/warlock_boss.tscn")
	arena.free()


func test_the_boss_moves_with_the_frames_of_the_arena() -> void:
	# Ein Boss mit der Config der Referenz wandert (ohne Geschoss in absehbarer Zeit).
	var arena := build_arena_with_boss(WarlockBossFixture.wandering_gameplay_config())

	run_frames(arena, 30, BOSS_POINT)

	assert_ne(_boss_of(arena).get_hitbox().center, Vector2(900.0, 506.5))


func test_the_boss_frames_use_the_capped_delta() -> void:
	# `run_frame_with_aim(5.0)` lässt höchstens `max_frame_delta_ms` (1000 ms) vergehen: Der Boss
	# bewegt sich nicht um fünf Sekunden Tempo, sondern um höchstens eine (200 Einheiten).
	var arena := build_arena_with_boss(WarlockBossFixture.wandering_gameplay_config())

	arena.run_frame_with_aim(5.0, BOSS_POINT)

	assert_lte(_boss_of(arena).get_hitbox().center.distance_to(Vector2(900.0, 506.5)), 200.1)


# --- Treffer ---


func test_a_fireball_aimed_at_the_boss_hits_it_and_lowers_its_life_by_the_damage() -> void:
	# Basis-Angriffsschaden 1 (`character_config.tres`), Seed 14: kein Krit.
	var arena := build_arena_with_boss()

	_hit_the_boss_once(arena)

	assert_eq(_boss_of(arena).get_state().get_hp(), 99.0)
	assert_almost_eq(_boss_of(arena).get_hp_fraction(), 0.99, 0.0001)


func test_the_hit_adds_to_the_damage_dealt_and_shows_a_number() -> void:
	var arena := build_arena_with_boss()

	_hit_the_boss_once(arena)

	assert_eq(arena.get_damage_dealt(), 1.0)
	assert_eq(numbers_of(arena).get_child_count(), 1)


func test_the_hit_makes_the_boss_react() -> void:
	var arena := build_arena_with_boss()

	_hit_the_boss_once(arena)
	arena.run_frame_with_aim(FRAME_S, BOSS_POINT)

	assert_eq(_boss_of(arena).get_body().get_animation_name(), &"hurt")


func test_the_boss_bar_shows_the_life() -> void:
	var arena := build_arena_with_boss()

	_hit_the_boss_once(arena)

	assert_almost_eq(
		(_boss_of(arena).get_node("%HealthBar") as EntityHealthBar).get_fraction(), 0.99, 0.0001
	)


func test_a_crit_does_its_damage_to_the_boss() -> void:
	# Seed 28: erster Wurf 0,0386 < 5 % Basis-Krit-Chance: Krit, Schaden mal 2.
	var arena := build_arena_with_boss()
	weapon_of(arena).rng = seeded(28)

	_hit_the_boss_once(arena)

	assert_eq(_boss_of(arena).get_state().get_hp(), 98.0)
	assert_eq(arena.get_damage_dealt(), 2.0)


func test_a_hit_that_misses_the_boss_does_not_hurt_it() -> void:
	# Nach links, weit am Boss vorbei.
	var arena := build_arena_with_boss()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_frames(arena, 120, Vector2(100.0, 902.0))

	assert_eq(_boss_of(arena).get_state().get_hp(), 100.0)


# --- Heilung bei Fehlschuss ---


func test_a_fireball_that_leaves_the_arena_heals_the_boss_by_two_percent() -> void:
	# Der Boss hat 50 Leben; ein Fehlschuss nach links heilt 2 % von 100: 52.
	var arena := build_arena_with_boss()
	_boss_of(arena).take_damage(50.0)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_frames(arena, 120, Vector2(100.0, 902.0))

	assert_almost_eq(_boss_of(arena).get_state().get_hp(), 52.0, 0.0001)


func test_the_bar_shows_the_heal() -> void:
	var arena := build_arena_with_boss()
	_boss_of(arena).take_damage(50.0)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_frames(arena, 120, Vector2(100.0, 902.0))

	assert_almost_eq(
		(_boss_of(arena).get_node("%HealthBar") as EntityHealthBar).get_fraction(), 0.52, 0.0001
	)


# --- Besiegt ---


func test_the_lethal_hit_defeats_the_boss_and_the_arena_says_so_once() -> void:
	var arena := build_arena_with_boss()
	_boss_of(arena).take_damage(99.5)
	watch_signals(arena)
	# `take_damage(99.5)` hat den Boss nicht besiegt; der Treffer mit Schaden 1 tut es.
	_hit_the_boss_once(arena)

	assert_true(_boss_of(arena).is_defeated())
	assert_signal_emit_count(arena, "boss_defeated", 1)


func test_after_the_defeat_fireballs_fly_on_without_hitting() -> void:
	# 121 Frames sind länger als die Wartezeit bis zum Ergebnis: Das Spiel muss laufen, damit es
	# das Ergebnis buchen kann.
	start_game_with(SaveData.create_new(game_content))
	var arena := build_arena_with_boss()
	_boss_of(arena).take_damage(100.0)
	var damage_before := arena.get_damage_dealt()
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, BOSS_POINT)
	Input.action_release(&"fire")

	run_frames(arena, 120, BOSS_POINT)

	assert_eq(arena.get_damage_dealt(), damage_before)
	assert_eq(weapon_of(arena).get_projectiles().size(), 0, "durch den Boss geflogen und verlassen")


func test_a_miss_after_the_defeat_does_not_heal_the_boss() -> void:
	start_game_with(SaveData.create_new(game_content))
	var arena := build_arena_with_boss()
	_boss_of(arena).take_damage(100.0)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, Vector2(100.0, 902.0))
	Input.action_release(&"fire")

	run_frames(arena, 120, Vector2(100.0, 902.0))

	assert_true(_boss_of(arena).is_defeated())
	assert_eq(_boss_of(arena).get_state().get_hp(), 0.0)
