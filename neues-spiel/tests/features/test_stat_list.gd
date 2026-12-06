extends UiStateTestCase

# Portiert aus StatList.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): die
# "Werteübersicht" mit einer Zeile je Charakterwert (`StatRow`) in der Reihenfolge der
# Charakterwerte. Das Panel liest nur `GameState.get_final_stats()` (Regel 9: kein paralleler Wert,
# nichts wird gecacht) und frischt bei `stats_changed` auf; vor dem Laden steht ein Hinweis da
# (Beschluss 35).
#
# Erwartete Zahlen von Hand aus den Configs gerechnet: Basis (character_config.tres) Leben 100,
# Regeneration 0, Schaden 1, Tempo 400, Krit-Chance 0,05, Krit-Schaden 2, Lebensraub 0, Abklingzeit
# 0. Der Warlock-Helm hat-1 im aktiven Raster trägt `SaveFixture.hat_values` (Grundwert Leben T6 mit
# Wurf 0: 6 * 1,5 = 9 Leben; Lebensregeneration T6 mit Wurf 0: 0,04/s). Seine drei Upgrade-Schritte
# geben je +5 %; Stufe 3 = 15 % mehr: +10,35 Leben (110,35) und +0,046 Regeneration (angezeigt
# 0.05/s). Ein Stück ohne gewürfelte Werte gibt nichts. Nur das aktive Raster zählt, das Lager
# nicht. Aufbau der Zeile: test_stat_row.gd.

const StatListScene = preload("res://src/features/character/stat_list.tscn")
const HAT: String = "hat-1"
const STARTER_HAT: String = "starter-0-gear_head"
const CLOSE_ENOUGH: float = 0.0001


func before_each() -> void:
	super.before_each()
	# Die Zahlen zählen sonst hoch (`CountUpLabel`); diese Tests lesen sie gleich nach der Änderung.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _build_list() -> StatList:
	return add_child_autofree(StatListScene.instantiate()) as StatList


func _rows(list: StatList) -> Array[Node]:
	return list.get_node("%Rows").get_children()


func _row_text(list: StatList, stat_index: int, node_name: String) -> String:
	return (_rows(list)[stat_index].get_node("%" + node_name) as Label).text


func _value_texts(list: StatList) -> Array[String]:
	var texts: Array[String] = []
	for stat_index in _rows(list).size():
		texts.append(_row_text(list, stat_index, "ValueLabel"))
	return texts


## Ein neuer Charakter mit dem Warlock-Helm hat-1 (9 Leben, 0,04 Regeneration) im aktiven Raster.
func _character_with_hat_in_the_active_grid(upgrade_level: int = 0) -> SaveData:
	var active_grid: Array[GridItemEntry] = [GridItemEntry.create(HAT, "warlock_helm", 0, 0, 0)]
	var upgrades: Dictionary[String, int] = {}
	if upgrade_level > 0:
		upgrades[HAT] = upgrade_level
	return SaveFixture.with_affixes(
		new_character_with_inventory({}).with_active_grid(active_grid).with_item_upgrades(upgrades),
		HAT,
		SaveFixture.hat_values()
	)


## Ein neuer Charakter, dessen Starter-Helm im Lager gewürfelte Werte trägt (9 Leben).
func _character_with_rolled_starter_hat() -> SaveData:
	return SaveFixture.with_affixes(
		new_character_with_inventory({}), STARTER_HAT, SaveFixture.hat_values()
	)


# Vor dem Laden


func test_before_the_game_is_loaded_the_panel_says_so_and_hides_the_rows() -> void:
	var list := _build_list()

	assert_true((list.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((list.get_node("%Rows") as Control).visible)


func test_after_loading_the_rows_are_shown() -> void:
	var list := _build_list()

	start_game_with(new_character_with_inventory({}))

	assert_false((list.get_node("%NotLoadedLabel") as Label).visible)
	assert_true((list.get_node("%Rows") as Control).visible)


func test_after_a_load_failure_the_panel_goes_back_to_not_loaded() -> void:
	# Nur der Ladezustand ändert sich (kein `stats_changed`): Das Panel muss darauf hören.
	var list := _build_list()
	start_game_with(new_character_with_inventory({}))
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")

	GameState.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_true((list.get_node("%NotLoadedLabel") as Label).visible)
	assert_false((list.get_node("%Rows") as Control).visible)


func test_a_list_built_after_the_game_started_shows_the_state_at_once() -> void:
	start_game_with(_character_with_hat_in_the_active_grid())

	var list := _build_list()

	assert_eq(_row_text(list, 0, "ValueLabel"), "109")


# Zeilen


func test_there_is_one_row_per_stat_in_the_order_of_the_stats() -> void:
	var list := _build_list()

	start_game_with(new_character_with_inventory({}))

	var names: Array[String] = []
	for stat_index in _rows(list).size():
		names.append(_row_text(list, stat_index, "NameLabel"))
	assert_eq(
		names,
		(
			[
				"Leben",
				"Lebensregeneration",
				"Angriffsschaden",
				"Bewegungstempo",
				"Kritische Trefferchance",
				"Kritischer Schaden",
				"Lebensraub",
				"Abklingzeitverringerung",
				"Wirkungsbereich",
				"Zustandsstärke",
				"Barriere"
			]
			as Array[String]
		)
	)


func test_a_new_character_shows_the_base_values() -> void:
	var list := _build_list()

	start_game_with(new_character_with_inventory({}))

	assert_eq(
		_value_texts(list),
		["100", "0/s", "1", "400", "5 %", "200 %", "0 %", "0 %", "0 %", "0 %", "0"] as Array[String]
	)
	for row in _rows(list):
		assert_false((row.get_node("%BonusLabel") as Label).visible)


func test_equipment_in_the_active_grid_adds_its_bonus_to_the_values() -> void:
	var list := _build_list()

	start_game_with(_character_with_hat_in_the_active_grid())

	assert_eq(_row_text(list, 0, "ValueLabel"), "109")
	assert_eq(_row_text(list, 0, "BonusLabel"), "+9")
	assert_eq(_row_text(list, 1, "ValueLabel"), "0.04/s")
	assert_eq(_row_text(list, 1, "BonusLabel"), "+0.04/s")
	assert_false((_rows(list)[2].get_node("%BonusLabel") as Label).visible, "Schaden: kein Bonus")


func test_equipment_in_the_storage_does_not_count() -> void:
	# Der Starter-Helm im Lager trägt 9 Leben; sie zählen dort nicht.
	var list := _build_list()

	start_game_with(_character_with_rolled_starter_hat())

	assert_eq(_row_text(list, 0, "ValueLabel"), "100")


func test_the_upgrade_level_of_the_item_counts() -> void:
	var list := _build_list()

	# Stufe 3 = +15 %: 9 * 1,15 = 10,35 Leben und 0,04 * 1,15 = 0,046 Regeneration.
	start_game_with(_character_with_hat_in_the_active_grid(3))

	assert_eq(_row_text(list, 0, "ValueLabel"), "110.35")
	assert_eq(_row_text(list, 0, "BonusLabel"), "+10.35")
	assert_eq(_row_text(list, 1, "ValueLabel"), "0.05/s")


func test_the_breakdown_of_a_row_shows_base_equipment_and_total() -> void:
	var list := _build_list()
	start_game_with(_character_with_hat_in_the_active_grid())

	(_rows(list)[0].get_node("%Frame") as Button).pressed.emit()

	assert_eq(_row_text(list, 0, "BreakdownLabel"), "Basis 100 · Ausrüstung +9 · Gesamt 109")


# Die Anzeige liest die Endwerte (Regel 9)


func test_every_row_matches_the_final_stats_of_the_game_state() -> void:
	var list := _build_list()

	start_game_with(SaveFixture.rich_save())

	var final_stats := GameState.get_final_stats()
	for stat_index in _rows(list).size():
		var definition := Stats.get_definition(stat_index as Stats.StatKey)
		var breakdown := final_stats.get_breakdown(definition.key)
		assert_eq(
			_row_text(list, stat_index, "ValueLabel"),
			Stats.format_stat_value(definition.format, breakdown.total),
			definition.label
		)
		assert_eq(
			_row_text(list, stat_index, "BreakdownLabel"),
			StatRow.format_breakdown(definition, breakdown)
		)


func test_the_rows_agree_with_an_independent_calculation_of_the_stats() -> void:
	# Der rechnet `compute_stats` mit denselben Eingaben selbst: Basis aus der Config, ein
	# Warlock-Helm mit +15 % (Stufe 3 = 5 + 5 + 5) und seinen gewürfelten Werten von Hand (9 Leben,
	# 0,04 Regeneration): 100 + 9 * 1,15 = 110,35 Leben, 0,04 * 1,15 = 0,046 Regeneration.
	var list := _build_list()
	start_game_with(_character_with_hat_in_the_active_grid(3))

	var character_config := game_content.character_config
	var rolled_values: Dictionary[Stats.StatKey, float] = {
		Stats.StatKey.MAX_HP: 9.0, Stats.StatKey.HP_REGEN: 0.04
	}
	var helm := ActiveItem.create(
		"warlock_helm", 15.0, null, 1.0, null, StatBlock.with_values(rolled_values)
	)
	var expected_stats := StatCalculator.compute_stats(
		StatCalculator.create_base_stats(character_config),
		[helm] as Array[ActiveItem],
		game_content.get_equipment_stats_by_item_id(),
		character_config
	)

	assert_almost_eq(expected_stats.max_hp.total, 110.35, CLOSE_ENOUGH)
	assert_almost_eq(expected_stats.hp_regen.total, 0.046, CLOSE_ENOUGH)
	assert_eq(
		_row_text(list, 0, "ValueLabel"), Stats.format_stat_value(Stats.StatFormat.NUMBER, 110.35)
	)
	assert_eq(
		_row_text(list, 1, "ValueLabel"),
		Stats.format_stat_value(Stats.StatFormat.PER_SECOND, expected_stats.hp_regen.total)
	)


# Aktualisierung


func test_moving_equipment_into_the_active_grid_updates_the_rows() -> void:
	var list := _build_list()
	start_game_with(_character_with_rolled_starter_hat())
	assert_eq(_row_text(list, 0, "ValueLabel"), "100")

	var move := GridMove.create(
		STARTER_HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)
	var outcome := GameState.move_grid_item(move)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(_row_text(list, 0, "ValueLabel"), "109")


func test_an_upgrade_updates_the_rows() -> void:
	var list := _build_list()
	start_game_with(
		SaveFixture.with_materials(
			_character_with_hat_in_the_active_grid(), {"ingot_iron": 2}, GameState.game_content
		)
	)
	assert_eq(_row_text(list, 0, "ValueLabel"), "109")

	var outcome := GameState.upgrade_item(HAT)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(_row_text(list, 0, "ValueLabel"), "109.45", "Stufe 1 = +5 %: 9 * 1,05")


func test_a_reset_shows_the_base_values_again() -> void:
	var list := _build_list()
	start_game_with(_character_with_hat_in_the_active_grid())

	GameState.reset_progress()

	assert_eq(_row_text(list, 0, "ValueLabel"), "100")


func test_an_open_breakdown_stays_open_when_the_values_change() -> void:
	var list := _build_list()
	start_game_with(_character_with_hat_in_the_active_grid())
	(_rows(list)[0].get_node("%Frame") as Button).pressed.emit()

	GameState.reset_progress()

	assert_true((_rows(list)[0].get_node("%BreakdownLabel") as Label).visible)
	assert_eq(_row_text(list, 0, "BreakdownLabel"), "Basis 100 · Ausrüstung +0 · Gesamt 100")


func test_a_changed_value_counts_up_from_the_old_one() -> void:
	# PRD UI-Überarbeitung 5.4: Der Wert zählt bei einer Änderung hoch.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	var list := _build_list()
	start_game_with(_character_with_rolled_starter_hat())
	var move := GridMove.create(
		STARTER_HAT, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0)
	)

	assert_true(GameState.move_grid_item(move).is_ok)

	assert_eq(_row_text(list, 0, "ValueLabel"), "100", "beginnt beim alten Wert")
	await wait_seconds(InterfaceService.get_motion().count_up_duration_s + 0.1)
	assert_eq(_row_text(list, 0, "ValueLabel"), "109")
