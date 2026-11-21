extends UiStateTestCase

# Portiert aus AccountStatsPanel.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): sechs
# Kacheln mit Zahl und Beschriftung: Gesamtlevel, Ausrüstung gecraftet, Boss-Versuche, Boss-Siege,
# Schaden insgesamt, Dungeon-Kills. Lokal kommen alle Zahlen aus dem Spielstand
# (`AccountSummary`), nicht aus einer Server-View; "Produzierte Ressourcen" entfällt mit den
# `accountResourceTotals` (Beschluss 19). Schaden und Kills haben Tausenderpunkte
# ("1.234.567", `formatTotal`). Das Panel liest nur den `GameState` (Beschluss 35).
#
# Erwartete Zahlen aus `SaveFixture.rich_save()` (Kopf von save_fixture.gd): Schmelzen Level 3 und
# Schmieden Level 2 = Gesamtlevel 6; 2 gefertigt; Warlock 5 Versuche und 2 Siege; 480,5 Schaden
# (angezeigt 481, `Math.round`); 17 Kills.

const AccountStatsPanelScene = preload("res://src/features/profile/account_stats_panel.tscn")


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _build_panel() -> AccountStatsPanel:
	return add_child_autofree(AccountStatsPanelScene.instantiate()) as AccountStatsPanel


func _tiles(panel: AccountStatsPanel) -> Array[Node]:
	return panel.get_node("%Tiles").get_children()


func _values(panel: AccountStatsPanel) -> Array[String]:
	var values: Array[String] = []
	for tile in _tiles(panel):
		values.append((tile.get_node("%ValueLabel") as Label).text)
	return values


# Vor dem Laden


func test_before_the_game_is_loaded_the_panel_says_so_and_hides_the_tiles() -> void:
	var panel := _build_panel()

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((panel.get_node("%Tiles") as Control).visible)


func test_after_loading_the_tiles_are_shown() -> void:
	var panel := _build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_false((panel.get_node("%NotLoadedLabel") as Label).visible)
	assert_true((panel.get_node("%Tiles") as Control).visible)


func test_after_a_load_failure_the_panel_goes_back_to_not_loaded() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")

	GameState.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_true((panel.get_node("%NotLoadedLabel") as Label).visible)


# Kacheln


func test_the_tiles_have_the_labels_of_the_reference_in_order() -> void:
	var panel := _build_panel()

	start_game_with(new_character_with_inventory({}))

	var labels: Array[String] = []
	for tile in _tiles(panel):
		labels.append((tile.get_node("%NameLabel") as Label).text)
	assert_eq(
		labels,
		(
			[
				"Gesamtlevel",
				"Ausrüstung gecraftet",
				"Boss-Versuche",
				"Boss-Siege",
				"Schaden insgesamt",
				"Dungeon-Kills",
				"Gesamtspielzeit",
				"Beste Dungeon-Laufzeit",
				"Meiste Kills in einem Lauf",
				"Schatz-Goblins gesehen",
				"Schatz-Goblins erlegt",
				"Schatz-Goblins entkommen",
			]
			as Array[String]
		)
	)


func test_a_new_character_shows_level_two_and_zeros() -> void:
	var panel := _build_panel()

	start_game_with(new_character_with_inventory({}))

	assert_eq(
		_values(panel),
		["3", "0", "0", "0", "0", "0", "0:00", "0:00", "0", "0", "0", "0"] as Array[String]
	)


func test_the_numbers_come_from_the_save() -> void:
	var panel := _build_panel()

	start_game_with(SaveFixture.rich_save())

	assert_eq(
		_values(panel),
		["6", "2", "5", "2", "481", "17", "60:00", "2:05", "40", "0", "0", "0"] as Array[String]
	)


func test_the_treasure_goblins_come_from_the_save() -> void:
	# PRD_Beute_Fortschrittskette 7.5: gesehen, erlegt, entkommen.
	var panel := _build_panel()
	var stats := AccountStats.create(2, 0.0, 0, 0, 0, 0, 4, TreasureGoblinStats.create(3, 2, 1))

	start_game_with(SaveFixture.rich_save().with_account_stats(stats))

	assert_eq(_values(panel).slice(9), ["3", "2", "1"] as Array[String])


func test_large_numbers_have_thousands_dots() -> void:
	var panel := _build_panel()
	var save_data := SaveFixture.rich_save().with_account_stats(
		AccountStats.create(2, 1234567.2, 1500, 0, 0, 0)
	)

	start_game_with(save_data)

	var values := _values(panel)
	assert_eq(values[4], "1.234.567")
	assert_eq(values[5], "1.500")


func test_a_panel_built_after_the_game_started_shows_the_state_at_once() -> void:
	start_game_with(SaveFixture.rich_save())

	var panel := _build_panel()

	assert_eq(_values(panel)[0], "6")


# Aktualisierung


func test_a_combat_result_updates_damage_and_kills() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	GameState.record_combat_totals(CombatRunTotals.create(2500.0, 4))

	var values := _values(panel)
	assert_eq(values[4], "2.500")
	assert_eq(values[5], "4")


func test_a_boss_result_updates_attempts_and_wins() -> void:
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))

	GameState.record_boss_result("warlock", true, 60000, 1, "0.1.0")
	GameState.record_boss_result("warlock", false, 60000, 1, "0.1.0")

	var values := _values(panel)
	assert_eq(values[2], "2", "Boss-Versuche")
	assert_eq(values[3], "1", "Boss-Siege")


func test_the_boss_counters_listen_to_the_boss_records_signal() -> void:
	# Jedes Buchen meldet nur `boss_records_changed`; der Test ändert den Stand hinter dem Rücken
	# des Panels, damit nur dieses Signal die Kacheln auffrischen kann.
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	var records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(4, 3, 90000, 1, "0.1.0")
	}
	GameState.save_data = GameState.save_data.with_boss_records(records)

	GameState.boss_records_changed.emit()

	var values := _values(panel)
	assert_eq(values[2], "4")
	assert_eq(values[3], "3")


func test_crafting_updates_the_counter_and_the_total_level() -> void:
	var panel := _build_panel()
	# 55 Schmiede-XP + 30 aus dem Kupferhut = 85: Level 2 beginnt bei 60 XP.
	var skills := SkillSet.create(SkillProgress.create_initial(), SkillProgress.create(1, 55))
	start_game_with(new_character_with_inventory({"ingot_copper": 3}).with_skills(skills))

	GameState.craft_smithing_recipe("craft_iron_hat")

	var values := _values(panel)
	assert_eq(values[0], "4", "Gesamtlevel: 1 + 2 + 1")
	assert_eq(values[1], "1", "ein Stück gefertigt")


func test_the_total_level_listens_to_the_skill_signal() -> void:
	# Jedes Herstellen meldet auch die Zähler; deshalb ändert der Test den Stand hinter dem Rücken
	# des Panels, damit nur das Signal `skill_changed` die Kachel auffrischen kann.
	var panel := _build_panel()
	start_game_with(new_character_with_inventory({}))
	var skills := SkillSet.create(SkillProgress.create(4, 0), SkillProgress.create(3, 0))
	GameState.save_data = GameState.save_data.with_skills(skills)

	GameState.skill_changed.emit(Skills.SkillType.SMELTING)

	assert_eq(_values(panel)[0], "8")


func test_a_reset_shows_the_new_character() -> void:
	var panel := _build_panel()
	start_game_with(SaveFixture.rich_save())

	GameState.reset_progress()

	assert_eq(
		_values(panel),
		["3", "0", "0", "0", "0", "0", "0:00", "0:00", "0", "0", "0", "0"] as Array[String]
	)


func test_opening_the_page_counts_the_tiles_up_from_zero() -> void:
	# PRD UI-Überarbeitung 5.4: Kennzahl-Kacheln zählen beim Öffnen hoch.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	start_game_with(SaveData.create_new(game_content))
	var panel := _build_panel()
	var first_label := _tiles(panel)[0].get_node("%ValueLabel") as Label
	var final_text := first_label.text
	panel.visible = false

	panel.visible = true

	assert_eq(first_label.text, "0")
	await wait_seconds(InterfaceService.get_motion().count_up_duration_s + 0.1)
	assert_eq(first_label.text, final_text)
