extends MainRealFileTestCase

# Neu, ohne TS-Vorlage (Phase 7d): der Boss-Kampf mit der Hauptszene und dem echten
# `LocalFileSaveRepository` in einem Temp-Verzeichnis (nie `user://`), so wie der Spieler ihn im
# Fenster erlebt: Boss-Knopf, Kampf, Ergebnis, Beute wählen, Wiederholen, das Spiel schließen und
# neu starten.
#
# Der Kampf ist ein Echtzeit-Lauf: Während er läuft, speichert nichts, und der Spielstand ändert
# sich nicht (Beschluss 22). Stürzt das Spiel mitten im Kampf ab, geht nur dieser Kampf verloren;
# die Datei ist danach unverändert, auch Byte für Byte (es wurde ja nichts geschrieben). Schließt
# der Spieler das Fenster (`NOTIFICATION_WM_CLOSE_REQUEST`), schreibt der `SaveService` den Stand,
# wie er vor dem Kampf war. Erst das Ergebnis bucht (Schaden, Versuch, Sieg), erst die Wahl holt die
# Beute ab. Die Auswahl der Beute selbst ist kein Spielstand (Frage in `PLAN.md`): Stürzt das Spiel
# nach dem Ergebnis, aber vor der Wahl ab, ist der Versuch gebucht und die Beute verloren.
#
# Das Siegen geht über `take_damage` am Boss (ein echter Sieg mit Feuerbällen dauert Minuten); der
# Schaden eines Treffers kommt von einem echten Feuerball (Basis-Angriffsschaden 1).

const AIM_AT_THE_BOSS: Vector2 = Vector2(900.0, 506.0)
const FRAME_S: float = 0.016
const COMBAT_ACTIONS: Array[StringName] = [&"fire", &"blink", &"move_left", &"move_right"]


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func after_each() -> void:
	for action in COMBAT_ACTIONS:
		Input.action_release(action)
	super.after_each()


## Eine Datei mit einem gespielten Spielstand (Warlock 5 Versuche, 2 Siege, Schmiede-Fortschritt),
## bevor das Spiel startet.
func _write_a_played_save() -> SaveData:
	var played := SaveFixture.rich_save()
	var outcome := LocalFileSaveRepository.new(save_path).save_game(played)
	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	return played


## Öffnet die Arena über die Kachel des Warlock und "Kampf beginnen" in seinem Detailfenster. Der
## Boss steht danach still und schießt nicht (die Config
## `quiet_gameplay_config`, `begin` setzt ihn neu auf): Der Feuerball trifft dort, wo er hinzielt,
## und der Test hängt nicht vom Zufall seiner Wege ab. Die Beute zieht ein Generator mit Seed 3.
func _open_arena(main: MainScreen) -> BossArena:
	find_button(main, "Boss").pressed.emit()
	var boss_panel := main.get_panel(FeatureFlags.Feature.BOSS) as BossSelectPanel
	boss_panel.get_tiles()[0].activated.emit()
	boss_panel.get_detail_window().get_fight_button().pressed.emit()
	var arenas := main.find_children("*", "BossArena", true, false)
	assert_eq(arenas.size(), 1, "die Arena ist offen")
	var arena := arenas[0] as BossArena
	arena.get_boss().gameplay_config = WarlockBossFixture.quiet_gameplay_config()
	arena.get_boss().begin(arena.arena_config.get_boss_start_position())
	var loot_rng := RandomNumberGenerator.new()
	loot_rng.seed = 3
	arena.boss_loot_rng = loot_rng
	return arena


func _frames(arena: BossArena, count: int) -> void:
	for frame in count:
		arena.run_frame_with_aim(FRAME_S, AIM_AT_THE_BOSS)


## Dauerfeuer auf den Boss, bis ein Feuerball getroffen hat (höchstens 150 Frames).
func _fight_until_a_hit(arena: BossArena) -> void:
	Input.action_press(&"fire")
	for frame in 150:
		arena.run_frame_with_aim(FRAME_S, AIM_AT_THE_BOSS)
		if arena.get_damage_dealt() > 0.0:
			break
	Input.action_release(&"fire")


func _file_text() -> String:
	return FileAccess.get_file_as_string(save_path)


func _stored_files() -> Array[String]:
	var files: Array[String] = []
	files.append_array(DirAccess.get_files_at(test_directory))
	return files


func _first_loot_button(arena: BossArena) -> Button:
	var screen := arena.get_node("%ResultScreen") as BossResultScreen
	var first_card := screen.get_node("%LootChoice").get_node("%Cards").get_child(0)
	return first_card.get_node("%ChooseButton") as Button


## Gewinnt den Kampf (nach einem echten Treffer) und lässt die Wartezeit vergehen.
func _win_and_wait(arena: BossArena) -> void:
	_fight_until_a_hit(arena)
	arena.get_boss().take_damage(arena.get_boss().get_max_hp())
	_frames(arena, 76)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT)


# Absturz und Schließen mitten im Kampf


func test_a_crash_in_the_middle_of_a_fight_leaves_the_file_as_it_was() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var text_before_the_fight := _file_text()
	var arena := _open_arena(main)

	_fight_until_a_hit(arena)
	_frames(arena, 30)
	assert_gt(arena.get_damage_dealt(), 0.0, "der Kampf war nicht leer")
	main.free()

	assert_eq(_file_text(), text_before_the_fight, "nichts wurde geschrieben")
	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())


func test_a_crash_after_the_decision_but_before_the_result_loses_the_fight_too() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var arena := _open_arena(main)
	_fight_until_a_hit(arena)
	arena.get_boss().take_damage(arena.get_boss().get_max_hp())
	_frames(arena, 30)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.VICTORY, "entschieden")
	main.free()

	start_game()

	assert_eq(GameState.save_data.to_dict(), played.to_dict(), "weder Sieg noch Schaden gebucht")


func test_closing_the_window_in_the_middle_of_a_fight_saves_the_state_from_before_the_fight(
) -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var arena := _open_arena(main)
	_fight_until_a_hit(arena)
	_frames(arena, 30)

	SaveService._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	main.free()

	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())
	assert_eq(_stored_files(), ["savegame.json"] as Array[String], "keine Reste")


func test_pausing_with_escape_and_closing_the_game_in_the_middle_of_a_fight_books_nothing() -> void:
	var played := _write_a_played_save()
	var main := start_game()
	var arena := _open_arena(main)
	_fight_until_a_hit(arena)
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true

	arena._unhandled_input(escape)
	main.free()

	start_game()
	assert_eq(GameState.save_data.to_dict(), played.to_dict())


# Das Ergebnis wird gebucht und überlebt den Neustart


func test_a_lost_fight_is_booked_and_survives_a_restart_of_the_game() -> void:
	var main := start_game()
	var arena := _open_arena(main)
	_fight_until_a_hit(arena)
	var damage_of_the_fight := arena.get_damage_dealt()
	var vitals := arena.get_player_vitals()
	vitals.take_damage(vitals.max_hp)
	_frames(arena, 77)
	assert_eq(arena.get_encounter().get_phase(), BossEncounter.Phase.RESULT)
	main.free()

	start_game()

	var warlock := GameState.save_data.boss_records["warlock"]
	assert_eq([warlock.attempts, warlock.wins], [1, 0])
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, damage_of_the_fight)


func test_a_win_is_booked_and_the_profile_shows_it_after_a_restart() -> void:
	var main := start_game()
	var arena := _open_arena(main)
	_win_and_wait(arena)
	var damage_of_the_fight := arena.get_damage_dealt()
	main.free()

	var second_main := start_game()
	find_button(second_main, "Profil").pressed.emit()

	var warlock := GameState.save_data.boss_records["warlock"]
	assert_eq([warlock.attempts, warlock.wins], [1, 1])
	assert_eq(GameState.save_data.account_stats.total_damage_dealt, damage_of_the_fight)
	var tile_values: Array[String] = []
	var stats_panel := second_main.find_children("*", "AccountStatsPanel", true, false)[0]
	for tile in stats_panel.find_children("*", "AccountStatTile", true, false):
		tile_values.append((tile.get_node("%ValueLabel") as Label).text)
	# Kacheln: Spielzeit, Schaden, hergestellt, dann Boss-Versuche und Boss-Siege.
	assert_eq(tile_values[3], "1", "Boss-Versuche")
	assert_eq(tile_values[4], "1", "Boss-Siege")


func test_the_chosen_loot_lies_in_the_storage_after_a_restart() -> void:
	var main := start_game()
	var arena := _open_arena(main)
	_win_and_wait(arena)
	var offered_item_id := (
		(arena.get_node("%ResultScreen") as BossResultScreen).get_offer().offered_item_ids[0]
	)

	_first_loot_button(arena).pressed.emit()
	main.free()

	start_game()
	var storage := GameState.save_data.storage_grid
	assert_eq(storage[-1].item_id, offered_item_id)
	assert_eq(storage[-1].instance_id, "boss-loot-0")
	assert_eq(GameState.save_data.boss_loot_claim_count, 1)


func test_the_loot_can_be_equipped_and_the_stats_change_after_a_restart() -> void:
	var main := start_game()
	var arena := _open_arena(main)
	_win_and_wait(arena)
	_first_loot_button(arena).pressed.emit()
	var base_stats := GameState.get_final_stats()
	var move := GridMove.create(
		"boss-loot-0", GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	assert_true(GameState.move_grid_item(move).is_ok, "ins aktive Raster")
	main.free()

	start_game()

	assert_eq(GameState.save_data.active_grid.size(), 1)
	assert_eq(GameState.save_data.active_grid[0].instance_id, "boss-loot-0")
	var changed_stat_count := 0
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		var after: float = GameState.get_final_stats().get_breakdown(stat_key).total
		var before: float = base_stats.get_breakdown(stat_key).total
		if not is_equal_approx(after, before):
			changed_stat_count += 1
	assert_gt(changed_stat_count, 0, "die Beute wirkt auf die Endwerte")


func test_a_crash_before_the_loot_is_chosen_keeps_the_result_but_loses_the_offer() -> void:
	var main := start_game()
	var arena := _open_arena(main)
	_win_and_wait(arena)
	main.free()

	start_game()

	assert_eq(GameState.save_data.boss_records["warlock"].wins, 1, "der Sieg ist gebucht")
	assert_eq(GameState.save_data.boss_loot_claim_count, 0, "die Beute ist nicht abgeholt")
	for storage_entry in GameState.save_data.storage_grid:
		assert_false(
			storage_entry.instance_id.begins_with("boss-loot-"), "keine Boss-Beute im Lager"
		)
	# Das Material des Siegs (PRD_Beute_Fortschrittskette 4.5) ist schon beim Sieg gebucht.
	assert_gte(GameState.save_data.holdings.count_of("glow_coal"), 3, "Glut 3–5 vom Warlock")


# Wiederholen


func test_a_retry_after_a_win_is_a_fresh_fight_whose_result_adds_to_the_first() -> void:
	var main := start_game()
	var first_arena := _open_arena(main)
	_win_and_wait(first_arena)
	_first_loot_button(first_arena).pressed.emit()

	(
		(
			(first_arena.get_node("%ResultScreen") as BossResultScreen).get_node("%RetryButton")
			as Button
		)
		. pressed
		. emit()
	)
	var second_arena := _open_arena(main)
	var vitals := second_arena.get_player_vitals()
	vitals.take_damage(vitals.max_hp)
	_frames(second_arena, 77)
	main.free()

	start_game()
	var warlock := GameState.save_data.boss_records["warlock"]
	assert_eq([warlock.attempts, warlock.wins], [2, 1], "ein Sieg und eine Niederlage")
	assert_eq(GameState.save_data.boss_loot_claim_count, 1, "die Beute des ersten Kampfes")
