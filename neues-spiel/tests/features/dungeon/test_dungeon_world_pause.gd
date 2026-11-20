extends DungeonWorldTestCase

# Neu (die Referenz hat statt eines Menüs den Knopf "Verlassen"): Esc pausiert den laufenden Lauf
# mit dem Pausenmenü des Boss-Kampfs (`PauseMenu`, derselbe Baustein); "Weiterspielen" (oder wieder
# Esc) setzt fort, "Aufgeben" beendet den Lauf wie bisher mit Buchung und Ergebnis. Die Pause hält
# Gegner, Spawns und Orbs an (mit dem echten `_process` und echten Frames).


func _menu_of(world: DungeonWorld) -> PauseMenu:
	return world.get_node("%PauseMenu") as PauseMenu


## Echte Frames: `process_frame` des Baums kommt auch in der Pause (GUTs eigenes Warten liefe in
## einem pausierten Baum nicht weiter).
func _wait_real_frames(count: int) -> void:
	for frame in count:
		await get_tree().process_frame


func test_the_world_uses_the_shared_pause_menu_of_the_boss_fight() -> void:
	var world := build_world()

	assert_eq(_menu_of(world).scene_file_path, "res://src/ui/pause_menu.tscn")
	assert_false(_menu_of(world).visible)


func test_escape_in_the_run_pauses_and_shows_the_menu_instead_of_closing() -> void:
	var world := build_world()
	watch_signals(world)

	world._unhandled_input(escape())

	assert_true(get_tree().paused)
	assert_true(world.is_paused())
	assert_true(_menu_of(world).visible)
	assert_signal_not_emitted(world, "exit_requested")
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)


func test_the_menu_runs_while_paused_and_the_world_does_not() -> void:
	var world := build_world()

	world.pause()

	assert_true(_menu_of(world).can_process())
	assert_false(world.can_process())


func test_resume_continues_the_run() -> void:
	var world := build_world()
	world.pause()

	(_menu_of(world).get_node("%ResumeButton") as Button).pressed.emit()

	assert_false(get_tree().paused)
	assert_false(world.is_paused())
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)


func test_escape_in_the_menu_resumes() -> void:
	var world := build_world()
	world.pause()

	_menu_of(world)._unhandled_input(escape())

	assert_false(get_tree().paused)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)


func test_forfeit_ends_the_run_books_the_loot_and_shows_the_result() -> void:
	without_waves()
	var world := build_world()
	world.get_run().collect_loot("raw_ore_copper", 2)
	world.pause()
	watch_signals(world)

	(_menu_of(world).get_node("%ForfeitButton") as Button).pressed.emit()

	assert_false(get_tree().paused)
	assert_eq(world.get_run().get_ending(), DungeonRun.Ending.DIED)
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 2)
	assert_true((world.get_node("%ResultScreen") as DungeonResultScreen).visible)
	assert_signal_not_emitted(world, "exit_requested", "der Ergebnis-Bildschirm bleibt")


func test_forfeit_without_a_pause_does_nothing() -> void:
	var world := build_world()

	world.forfeit()

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	assert_eq(repository.saved_documents.size(), 0)


func test_no_pause_on_the_start_screen_nor_after_the_end() -> void:
	var ready_world := build_world(true, false)
	ready_world.pause()
	assert_false(ready_world.is_paused(), "bereit")

	var ended_world := build_world()
	give_up(ended_world)
	ended_world.pause()

	assert_false(ended_world.is_paused(), "beendet")
	assert_false(get_tree().paused)


func test_leaving_the_tree_while_paused_lifts_the_pause() -> void:
	var world := build_world()
	world.pause()

	world.get_parent().remove_child(world)

	assert_false(get_tree().paused)


func test_the_pause_holds_enemies_spawns_time_and_orbs() -> void:
	# Fixture: 5 Skelette alle 500 ms. Nach 40 Frames (640 ms) ist eines da, ein Orb liegt fern der
	# Figur und schwebt (LootMotion).
	var world := build_world()
	play_frames(world, 40)
	world.get_loot().get_exp_orbs().spawn(Vector2(400.0, 400.0), 5, config.exp_orb, seeded(3))
	play_frames(world, 1)
	assert_gt(world.get_horde().get_alive_count(), 0, "ein Gegner zum Beobachten")
	world.set_process(true)
	world.pause()
	var elapsed := world.get_run().get_elapsed_seconds()
	var alive := world.get_horde().get_alive_count()
	var enemy := world.get_horde().get_enemies()[0]
	var enemy_position := enemy.position
	var orb := world.get_loot().get_exp_orbs().get_orbs()[0]
	var orb_position := orb.pickup.get_display_position()

	await _wait_real_frames(30)

	assert_eq(world.get_run().get_elapsed_seconds(), elapsed, "Zeit (und damit der Wellenplan)")
	assert_eq(world.get_horde().get_alive_count(), alive, "keine Spawns")
	assert_eq(enemy.position, enemy_position, "der Gegner steht")
	assert_eq(orb.pickup.get_display_position(), orb_position, "der Orb schwebt nicht")

	world.resume()
	await _wait_real_frames(30)

	assert_gt(world.get_run().get_elapsed_seconds(), elapsed, "nach der Pause geht es weiter")
	assert_ne(enemy.position, enemy_position)


func test_the_pause_menu_offers_the_rules_of_the_dungeon_and_shows_the_box() -> void:
	var world := build_world()
	world.pause()
	var rules_button := world.get_node("%PauseMenu").get_rules_button() as Button

	assert_true(rules_button.visible)
	assert_eq(rules_button.text, "Dungeon-Regeln")
	rules_button.pressed.emit()

	var popup := world.get_node("%InfoPopup") as DungeonInfoPopup
	assert_true(popup.visible)
	assert_string_contains(
		(popup.get_panel().get_node("%TitleLabel") as Label).text, dungeon.display_name
	)
	popup.hide()


func test_the_pause_menu_of_the_boss_fight_has_no_rules_button() -> void:
	var menu := add_child_autofree(load("res://src/ui/pause_menu.tscn").instantiate()) as PauseMenu

	assert_false(menu.get_rules_button().visible)
