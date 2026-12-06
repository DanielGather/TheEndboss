extends MainRealFileTestCase

# Neu, ohne TS-Vorlage (Phase 8c, wie test_boss_fight_with_real_file.gd): der Dungeon mit der
# Hauptszene und dem echten `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie `user://`).
#
# Der Lauf ist ein Echtzeit-Lauf: Während er läuft, speichert nichts (Beschluss 22). Stürzt das
# Spiel mitten im Lauf ab (auch in der Pause), ist die Datei danach unverändert, Byte für Byte;
# schließt der Spieler das Fenster, schreibt der `SaveService` den Stand von vor dem Lauf. Erst das
# Ende bucht Beute, Kills und Schaden, und das überlebt einen Neustart. Der ganze Weg des Spielers:
# Erz aus dem Dungeon, schmelzen, ein Stück ausrüsten, Neustart behält alles (Ausrüstung wird nicht
# mehr geschmiedet, sie fällt im Dungeon; hier legt sie der Debug-Item-Geber ins Lager).
#
# Eingesammelt wird über `DungeonRun.collect_loot` (wie die Welt es beim Aufnehmen tut): Ein Lauf
# mit echten Drops dauert Minuten und hängt vom Zufall ab.

const FRAME_S: float = 0.016


func after_each() -> void:
	get_tree().paused = false
	super.after_each()


func _write_a_played_save() -> SaveData:
	var played := SaveFixture.rich_save()
	var outcome := LocalFileSaveRepository.new(save_path).save_game(played)
	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	return played


## Öffnet das Dungeon-Fenster über die Navigation und betritt den ersten Dungeon ("Dungeon
## betreten"): Die Welt öffnet sich und der Lauf beginnt sofort.
func _enter_dungeon(main: MainScreen) -> DungeonWorld:
	find_button(main, "Dungeon").pressed.emit()
	var dungeon_panel := main.get_panel(FeatureFlags.Feature.DUNGEON) as DungeonPanel
	dungeon_panel.get_tiles()[0].activated.emit()
	dungeon_panel.get_detail_window().get_bar().get_enter_button().pressed.emit()
	var worlds := main.find_children("*", "DungeonWorld", true, false)
	assert_eq(worlds.size(), 1, "die Welt ist offen")
	var world := worlds[0] as DungeonWorld
	world.set_process(false)
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	return world


## Ein Stück Lauf: Erz und Kills wie beim Aufnehmen und Töten, dazu echte Frames.
func _play_a_bit(world: DungeonWorld, ore: int) -> void:
	world.get_run().collect_loot("raw_ore_copper", ore)
	world.get_run().record_kills(4)
	world.get_run().add_damage_dealt(12.0)
	for frame in 30:
		world.run_frame(FRAME_S)


func _give_up(world: DungeonWorld) -> void:
	world.pause()
	find_button(world, "Aufgeben").pressed.emit()
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.ENDED)


func _file_text() -> String:
	return FileAccess.get_file_as_string(save_path)


# Absturz und Schließen mitten im Lauf


func test_a_crash_in_the_middle_of_a_run_leaves_the_file_as_it_was() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var text_before_the_run := _file_text()
	var world := _enter_dungeon(main)

	_play_a_bit(world, 7)
	main.free()

	assert_eq(_file_text(), text_before_the_run, "nichts wurde geschrieben")
	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())


func test_a_crash_in_the_pause_leaves_the_file_as_it_was() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var text_before_the_run := _file_text()
	var world := _enter_dungeon(main)
	_play_a_bit(world, 7)

	world.pause()
	main.free()

	assert_false(get_tree().paused, "die Pause geht mit der Welt")
	assert_eq(_file_text(), text_before_the_run)
	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())


func test_a_crash_while_the_player_dies_books_nothing() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var world := _enter_dungeon(main)
	_play_a_bit(world, 7)
	world.get_player_vitals().take_damage(world.get_player_vitals().max_hp - 1.0)
	var skeleton := world.get_horde().spawn(
		game_content.dungeon.get_enemy("skeleton_melee"),
		world.get_player().position,
		RandomNumberGenerator.new()
	)
	skeleton.has_entered_world = true
	for frame in 60:
		world.run_frame(FRAME_S)
		if world.get_run().get_phase() == DungeonRun.Phase.DYING:
			break
	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)

	main.free()

	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())


func test_closing_the_window_in_the_middle_of_a_run_saves_the_state_from_before_the_run() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var world := _enter_dungeon(main)
	_play_a_bit(world, 7)

	SaveService._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	main.free()

	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())
	assert_eq(DirAccess.get_files_at(test_directory), PackedStringArray(["savegame.json"]))


# Das Ende bucht, und es überlebt den Neustart


func test_the_end_of_a_run_is_booked_and_survives_a_restart() -> void:
	var main := start_game()
	var world := _enter_dungeon(main)
	_play_a_bit(world, 7)

	_give_up(world)
	main.free()

	start_game()
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 7)
	assert_eq(GameState.save_data.account_stats.dungeon_kill_count, 4)
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, 12.0)


func test_ore_from_the_dungeon_is_smelted_and_kept_with_equipped_gear_after_a_restart() -> void:
	# Kupferbarren = 10 Kupfererz (recipes.config.ts).
	var main := start_game()
	var world := _enter_dungeon(main)
	_play_a_bit(world, 30)
	_give_up(world)
	find_button(world, "Zurück").pressed.emit()
	main.free()

	var second_main := start_game()
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 30, "Erz im Inventar")
	for ingot in 3:
		assert_true(GameState.craft_smelting_recipe("smelt_ingot_copper").is_ok, "schmelzen")
	var instances_before := _storage_instance_ids()
	assert_true(GameState.add_debug_equipment_to_storage("copper_gloves").is_ok, "Handschuhe")
	var new_ids := _storage_instance_ids().filter(
		func(instance_id: String) -> bool: return not instances_before.has(instance_id)
	)
	assert_eq(new_ids.size(), 1, "ein neues Item im Lager")
	var move := GridMove.create(
		new_ids[0], GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	var base_stats := GameState.get_final_stats()
	assert_true(GameState.move_grid_item(move).is_ok, "ausrüsten")
	second_main.free()

	start_game()
	assert_eq(GameState.save_data.holdings.count_of("raw_ore_copper"), 0)
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 3, "30 Erz = 3 Barren")
	assert_eq(GameState.save_data.active_grid.size(), 1)
	assert_eq(GameState.save_data.active_grid[0].instance_id, new_ids[0])
	assert_eq(GameState.save_data.active_grid[0].item_id, "copper_gloves")
	var changed_stat_count := 0
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var after: float = GameState.get_final_stats().get_breakdown(stat_key).total
		var before: float = base_stats.get_breakdown(stat_key).total
		if not is_equal_approx(after, before):
			changed_stat_count += 1
	assert_gt(changed_stat_count, 0, "die Handschuhe wirken auf die Endwerte")


func _storage_instance_ids() -> Array[String]:
	var instance_ids: Array[String] = []
	for entry in GameState.save_data.storage_grid:
		instance_ids.append(entry.instance_id)
	return instance_ids
