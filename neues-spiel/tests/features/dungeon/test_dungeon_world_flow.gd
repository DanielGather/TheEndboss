extends DungeonWorldTestCase

# Neu (die Referenz hat keine Tests zu DungeonScreen.tsx): der Ablauf bereit → läuft → Ende.
# Bereit zeigt den Start-Bildschirm über der stillen Welt; "Dungeon betreten" beginnt den Lauf mit
# HUD; ein Neustart beginnt sofort; das Ende zeigt den Ergebnis-Bildschirm (Sieg: alle Wellen
# besiegt; Niederlage: Tod nach der Wartezeit), dessen Knöpfe "Wiederholen" und "Zurück" melden.


func _start_screen_of(world: DungeonWorld) -> DungeonStartScreen:
	return world.get_node("%StartScreen") as DungeonStartScreen


func _result_screen_of(world: DungeonWorld) -> DungeonResultScreen:
	return world.get_node("%ResultScreen") as DungeonResultScreen


func _hud_of(world: DungeonWorld) -> DungeonHud:
	return world.get_node("%Hud") as DungeonHud


func test_a_new_world_is_ready_with_the_start_screen_and_without_hud() -> void:
	var world := build_world(true, false)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.READY)
	assert_true(_start_screen_of(world).visible)
	assert_false(_hud_of(world).visible)
	assert_false(_result_screen_of(world).visible)
	assert_eq((_start_screen_of(world).get_node("%AbilityNameLabel") as Label).text, "Feuerball")


func test_while_ready_nothing_happens() -> void:
	var world := build_world(true, false)

	play_frames(world, 200)

	assert_eq(world.get_run().get_elapsed_seconds(), 0.0)
	assert_eq(world.get_horde().get_alive_count(), 0, "keine Spawns")
	assert_eq(world.get_player().position, config.player_start)


func test_enter_starts_the_run_with_the_hud() -> void:
	var world := build_world(true, false)
	watch_signals(world)

	(_start_screen_of(world).get_node("%EnterButton") as Button).pressed.emit()

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	assert_false(_start_screen_of(world).visible)
	assert_true(_hud_of(world).visible)
	assert_signal_emit_count(world, "run_started", 1)
	play_frames(world, 10)
	assert_gt(world.get_run().get_elapsed_seconds(), 0.0)


func test_back_and_escape_on_the_start_screen_close() -> void:
	var world := build_world(true, false)
	watch_signals(world)

	(_start_screen_of(world).get_node("%BackButton") as Button).pressed.emit()
	world._unhandled_input(escape())

	assert_signal_emit_count(world, "exit_requested", 2)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.READY)


func test_a_restart_begins_at_once_without_the_start_screen() -> void:
	var world := DungeonWorldScene.instantiate() as DungeonWorld
	world.content_override = build_content()
	world.rng_override = seeded(4)
	world.opened_as_restart = true

	add_child_autofree(world)
	world.set_process(false)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	assert_false(_start_screen_of(world).visible)
	assert_true(_hud_of(world).visible)


func test_the_hud_follows_the_run() -> void:
	without_waves()
	var world := build_world()
	world.get_run().record_kills(3)
	spawn_enemy(world, "skeleton_melee", Vector2(200.0, 200.0))

	play_frames(world, 1)

	assert_eq((_hud_of(world).get_node("%KillsLabel") as Label).text, "Kills 3")
	assert_eq((_hud_of(world).get_node("%EnemiesLabel") as Label).text, "Gegner 1")


func test_the_hud_shows_the_new_level_at_once_while_the_level_up_waits() -> void:
	without_waves()
	var world := build_world()
	var caption := _hud_of(world).get_node("%XpBar").get_node("%CaptionLabel") as Label

	world.gain_xp(12)

	assert_true(get_tree().paused)
	assert_eq(caption.text, "Level 2 · 2 / 15 EXP")


func test_the_hud_shows_the_life_of_the_player() -> void:
	without_waves()
	var world := build_world()
	var caption := _hud_of(world).get_node("%HpBar").get_node("%CaptionLabel") as Label
	var max_hp := world.get_player_vitals().max_hp

	world.get_player_vitals().take_damage(10.0)
	world.player_hp_changed.emit(world.get_player_vitals().hp, max_hp)

	assert_eq(caption.text, "HP: %d / %d" % [ceili(max_hp - 10.0), roundi(max_hp)])


func test_a_victory_shows_the_result_screen_as_completed() -> void:
	no_enemies_in_the_waves()
	var world := build_world()

	win_the_run(world)

	var screen := _result_screen_of(world)
	assert_true(screen.visible)
	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Geschafft!")
	assert_false(_hud_of(world).visible)


func test_a_death_shows_the_result_screen_only_after_the_death_delay() -> void:
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	kill_the_player(world)
	wait_for_the_death(world, true)
	assert_false(_result_screen_of(world).visible, "noch in der Wartezeit")
	assert_eq(world.get_player().get_animation_name(), &"death")

	world.run_frame(0.1)

	var screen := _result_screen_of(world)
	assert_true(screen.visible)
	assert_eq((screen.get_node("%Panel") as TitledPanel).title, "Niederlage")


func test_the_result_screen_shows_the_collected_loot() -> void:
	without_waves()
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 4)

	give_up(world)

	assert_eq(_result_screen_of(world).get_loot_texts(), ["4× Kupfererz"] as Array[String])


func test_the_world_stands_still_after_the_end() -> void:
	without_waves()
	var world := build_world()
	var skeleton := spawn_enemy(world, "skeleton_melee", Vector2(200.0, 200.0))
	give_up(world)
	var elapsed := world.get_run().get_elapsed_seconds()
	var position := skeleton.position

	play_frames(world, 30)

	assert_eq(world.get_run().get_elapsed_seconds(), elapsed)
	assert_eq(skeleton.position, position)


func test_retry_and_back_on_the_result_screen_report_the_wishes() -> void:
	without_waves()
	var world := build_world()
	give_up(world)
	watch_signals(world)

	(_result_screen_of(world).get_node("%RetryButton") as Button).pressed.emit()
	(_result_screen_of(world).get_node("%BackButton") as Button).pressed.emit()

	assert_signal_emit_count(world, "restart_requested", 1)
	assert_signal_emit_count(world, "exit_requested", 1)


func test_escape_on_the_result_screen_closes() -> void:
	without_waves()
	var world := build_world()
	give_up(world)
	watch_signals(world)

	world._unhandled_input(escape())

	assert_signal_emit_count(world, "exit_requested", 1)
