extends ArenaEncounterTestCase

# Portiert aus `BossGame.updateDefeatSequence` und `beginDefeat` (BossGame.ts, TheIdle): Nach dem
# Tod der Spielfigur laufen Boss und schon abgefeuerte Feuerbälle weiter (außer
# `death.freezeWorld`), sie treffen die Liegende aber nicht mehr, und ein Fehlschuss heilt den Boss
# nicht; der Ergebnis-Bildschirm erscheint erst nach `death.delayResultScreenMs` (1200 ms). Neu
# gegenüber der Referenz: Auch der Sieg wartet (die Wartezeit steht in der `BossEncounterConfig`,
# damit der `death`-Clip des Boss zu sehen ist). Beim Ergebnis steht die Welt still. Die Referenz
# hat dazu keinen Test, alle Tests sind neu.
#
# Zahlen: ein Frame 16 ms; die Entscheidung fällt am Ende eines Frames und zählt nicht zur
# Wartezeit, 1200 ms sind also 75 weitere Frames (74 reichen nicht, 1184 ms). Der Feuerball fliegt
# 700 Einheiten pro Sekunde, 11,2 je Frame: Von der Stabspitze (972, 902) bis zum Boss (900, 506)
# sind es rund 402 Einheiten (36 Frames), bis zum linken Rand mit dem Rand von 30 rund 1002 (90
# Frames).

const LEFT_POINT: Vector2 = Vector2(100.0, 902.0)


func _lose(arena: BossArena) -> void:
	kill_the_player(arena)
	run_frames(arena, 1, AIM)


func _win(arena: BossArena) -> void:
	defeat_the_boss(arena)
	run_frames(arena, 1, AIM)


func _boss_center(arena: BossArena) -> Vector2:
	return arena.get_boss().get_hitbox().center


## Ein Feuerball ist abgefeuert (die Taste ist wieder frei).
func _fire_once_at(arena: BossArena, aim_point: Vector2) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, aim_point)
	Input.action_release(&"fire")


func _phase_of(arena: BossArena) -> BossEncounter.Phase:
	return arena.get_encounter().get_phase()


# Boss und Feuerbälle nach dem Tod der Figur


func test_the_boss_keeps_moving_while_the_player_lies() -> void:
	var arena := build_arena_with_boss(WarlockBossFixture.wandering_gameplay_config())
	_lose(arena)
	var center_before := _boss_center(arena)

	run_frames(arena, 30, AIM)

	assert_ne(_boss_center(arena), center_before)


func test_a_frozen_world_stops_the_boss_when_the_config_says_so() -> void:
	player_config_override = player_config_with_death(1200, true)
	var arena := build_arena_with_boss(WarlockBossFixture.wandering_gameplay_config())
	_lose(arena)
	var center_before := _boss_center(arena)

	run_frames(arena, 30, AIM)

	assert_eq(_boss_center(arena), center_before)


func test_freezing_the_world_belongs_to_the_death_of_the_player_not_to_the_victory() -> void:
	# `death.freezeWorld` friert beim Tod der Figur ein; nach dem Sieg fliegt ein Feuerball in der
	# Luft trotzdem aus.
	player_config_override = player_config_with_death(1200, true)
	var arena := build_arena_with_boss()
	_fire_once_at(arena, LEFT_POINT)
	run_frames(arena, 3, LEFT_POINT)
	_win(arena)
	var projectiles_before := weapon_of(arena).get_projectiles().size()
	assert_eq(projectiles_before, 1, "der Feuerball ist in der Luft")

	run_frames(arena, 100, LEFT_POINT)

	assert_eq(weapon_of(arena).get_projectiles().size(), 0)


func test_the_fallen_player_takes_no_more_damage_and_the_bar_stays_empty() -> void:
	# Der Boss schießt oft Arkankugeln auf die Figur: Nach ihrem Tod trifft keine mehr.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.arcane_orb.cooldown_s = 0.2
	var arena := build_arena_with_boss(gameplay)
	_lose(arena)
	watch_signals(arena)

	run_frames(arena, 70, AIM)

	assert_eq(arena.get_player_vitals().hp, 0.0)
	assert_signal_not_emitted(arena, "player_hp_changed")


func test_a_fireball_in_the_air_does_not_hit_after_the_player_died() -> void:
	var arena := build_arena_with_boss()
	_fire_once_at(arena, BOSS_POINT)
	run_frames(arena, 5, BOSS_POINT)
	_lose(arena)

	run_frames(arena, 60, BOSS_POINT)

	assert_eq(arena.get_boss().get_state().get_hp(), 100.0)
	assert_eq(arena.get_damage_dealt(), 0.0)
	assert_eq(numbers_of(arena).get_child_count(), 0, "keine Schadenszahl")


func test_a_fireball_that_leaves_the_arena_after_the_death_does_not_heal_the_boss() -> void:
	var arena := build_arena_with_boss()
	arena.get_boss().take_damage(50.0)
	_fire_once_at(arena, LEFT_POINT)
	run_frames(arena, 3, LEFT_POINT)
	_lose(arena)

	run_frames(arena, 120, LEFT_POINT)

	assert_eq(arena.get_boss().get_state().get_hp(), 50.0)


func test_a_fireball_in_the_air_flies_on_after_the_result() -> void:
	# Er ist unterwegs, wenn der Ergebnis-Bildschirm kommt, und verlässt die Arena trotzdem.
	var arena := build_arena_with_boss()
	_fire_once_at(arena, LEFT_POINT)
	run_frames(arena, 3, LEFT_POINT)
	_lose(arena)

	run_frames(arena, 120, LEFT_POINT)

	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)
	assert_eq(weapon_of(arena).get_projectiles().size(), 0)


# Wartezeit bis zum Ergebnis


func test_the_result_after_the_death_comes_after_the_wait_of_the_death_animation() -> void:
	var arena := build_arena_with_boss()
	_lose(arena)

	run_frames(arena, 74, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.DEFEAT, "1184 ms")

	run_frames(arena, 1, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT, "1200 ms")
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.DEFEAT)


func test_the_result_after_the_victory_comes_after_the_wait_of_the_encounter_config() -> void:
	encounter_config_override = encounter_config_with_victory_delay(400)
	var arena := build_arena_with_boss()
	_win(arena)

	run_frames(arena, 24, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.VICTORY, "384 ms")

	run_frames(arena, 1, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT, "400 ms")
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.VICTORY)


func test_the_wait_after_the_victory_of_the_real_config_is_1200_ms() -> void:
	var arena := build_arena_with_boss()
	_win(arena)

	run_frames(arena, 74, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.VICTORY)

	run_frames(arena, 1, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)


func test_the_wait_after_the_death_comes_from_the_player_config() -> void:
	player_config_override = player_config_with_death(160, false)
	var arena := build_arena_with_boss()
	_lose(arena)

	run_frames(arena, 9, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.DEFEAT)

	run_frames(arena, 1, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)


func test_without_a_wait_the_result_comes_with_the_next_frame() -> void:
	player_config_override = player_config_with_death(0, false)
	var arena := build_arena_with_boss()
	_lose(arena)
	assert_eq(_phase_of(arena), BossEncounter.Phase.DEFEAT)

	run_frames(arena, 1, AIM)

	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)


func test_the_wait_counts_the_capped_delta_of_a_frame() -> void:
	# Ein Frame von 5 s zählt höchstens `max_frame_delta_ms` (1000 ms): Der erste lässt von den
	# 1200 ms noch 200 übrig, der zweite bringt das Ergebnis.
	var arena := build_arena_with_boss()
	_lose(arena)

	arena.run_frame_with_aim(5.0, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.DEFEAT, "1000 ms")

	arena.run_frame_with_aim(5.0, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)


# Beim Ergebnis steht die Welt still


func test_the_world_stands_still_when_the_result_is_there() -> void:
	var arena := build_arena_with_boss(WarlockBossFixture.wandering_gameplay_config())
	_lose(arena)
	run_frames(arena, 75, AIM)
	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)
	var center_at_the_result := _boss_center(arena)
	var player_at_the_result := player_of(arena).position

	run_frames(arena, 30, AIM)

	assert_eq(_boss_center(arena), center_at_the_result)
	assert_eq(player_of(arena).position, player_at_the_result)


func test_the_result_is_reached_once_and_stays() -> void:
	var arena := build_arena_with_boss()
	_win(arena)

	run_frames(arena, 200, AIM)

	assert_eq(_phase_of(arena), BossEncounter.Phase.RESULT)
	assert_eq(arena.get_encounter().get_ending(), BossEncounter.Ending.VICTORY)
