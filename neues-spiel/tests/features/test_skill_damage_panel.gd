extends UiStateTestCase

# Neu (Wunsch von Daniel, 30.11.2026): Der Charakter-Screen zeigt den Schaden pro Treffer der
# Fertigkeit des Stabs und, nach einem Klick, woher er kommt. Erwartete Zahlen aus den Configs:
# Angriffsschaden 1 (Basis), Schwere Glut Stufe 1 gibt +30 %, im Kupferstab des Lehrmeisters wirkt
# sie als Stufe 2 mit +45 %.

const PanelScene = preload("res://src/features/character/skill_damage_panel.tscn")
const STAFF: String = "staff-1"


func _character_with(
	staff_id: String, runes: Array, skill_id: StringName = &"fireball"
) -> SaveData:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, staff_id, 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(skill_id, supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func _build_panel() -> SkillDamagePanel:
	return add_child_autofree(PanelScene.instantiate()) as SkillDamagePanel


func _text(panel: SkillDamagePanel, node_name: String) -> String:
	return (panel.get_node("%" + node_name) as Label).text


func test_before_the_game_is_loaded_the_panel_is_hidden() -> void:
	var panel := _build_panel()

	assert_false(panel.visible)


func test_the_head_names_the_skill_and_both_hits() -> void:
	start_game_with(_character_with("copper_staff", [["heavy_ember", 1]]))

	var panel := _build_panel()

	assert_true(panel.visible)
	assert_eq(_text(panel, "NameLabel"), "Feuerball: Schaden pro Treffer")
	assert_eq(_text(panel, "ValueLabel"), "Dungeon 1,45 · Boss 1,45")
	assert_false((panel.get_node("%Details") as Control).visible, "zugeklappt")


func test_a_click_shows_where_the_damage_comes_from() -> void:
	start_game_with(_character_with("copper_staff", [["heavy_ember", 1]]))
	var panel := _build_panel()

	(panel.get_node("%Frame") as Button).pressed.emit()

	assert_true((panel.get_node("%Details") as Control).visible)
	assert_eq(
		panel.get_line_texts(),
		PackedStringArray(
			[
				"Angriffsschaden: 100 %",
				"davon Stab: Kupferstab des Lehrmeisters: 100 %",
				"davon Ausrüstung und Passivbaum: +0 %",
				"Rune Schwere Glut (Stufe 1, wirkt als Stufe 2): +45 %",
				"Summe der Zuschläge: +45 %",
				"Treffer im Dungeon: 1,45",
				"Treffer im Boss-Kampf: 1,45",
			]
		)
	)
	assert_string_starts_with(_text(panel, "NoteLabel"), "Ohne kritische Treffer")


func test_a_second_click_closes_the_details() -> void:
	start_game_with(_character_with("copper_staff", [["heavy_ember", 1]]))
	var panel := _build_panel()
	(panel.get_node("%Frame") as Button).pressed.emit()

	(panel.get_node("%Frame") as Button).pressed.emit()

	assert_false((panel.get_node("%Details") as Control).visible)


func test_without_a_staff_the_panel_says_so_and_cannot_be_opened() -> void:
	var no_items: Array[GridItemEntry] = []
	start_game_with(SaveData.create_new(game_content).with_active_grid(no_items))

	var panel := _build_panel()

	assert_eq(_text(panel, "NameLabel"), "Kein Stab mit Fertigkeits-Rune im aktiven Raster.")
	assert_true((panel.get_node("%Frame") as Button).disabled)


func test_the_hit_is_the_one_the_dungeon_computes() -> void:
	start_game_with(_character_with("copper_staff", [["heavy_ember", 1]]))
	var panel := _build_panel()
	(panel.get_node("%Frame") as Button).pressed.emit()

	var fight_stats := AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		AbilityCharacterStats.from_final_stats(
			GameState.get_final_stats(), game_content.character_config
		),
		[] as Array[AbilityUpgradeEffect],
		GameState.get_upgrade_limits(),
		GameState.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)
	)

	assert_true(
		panel.get_line_texts().has(
			(
				"Treffer im Dungeon: %s"
				% UpgradeStrengthTexts.format_number(fight_stats.damage_per_hit)
			)
		),
		str(panel.get_line_texts())
	)


func test_taking_the_rune_out_updates_the_panel() -> void:
	start_game_with(_character_with("copper_staff", [["heavy_ember", 1]]))
	var panel := _build_panel()

	var outcome := GameState.remove_rune(STAFF, 0)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(_text(panel, "ValueLabel"), "Dungeon 1 · Boss 1")


func test_every_signal_of_a_source_refreshes_the_panel() -> void:
	# Je Verbindung: Der Stand ändert sich hinter dem Rücken des Panels (die Rune fehlt), dann kommt
	# nur dieses eine Signal.
	var with_rune := _character_with("copper_staff", [["heavy_ember", 1]])
	var without_rune := _character_with("copper_staff", [])
	var signals: Array[Signal] = [
		GameState.stats_changed,
		GameState.grid_changed,
		GameState.meta_progression_changed,
		GameState.mastery_changed,
		GameState.relics_changed,
	]
	start_game_with(with_rune)
	var panel := _build_panel()
	for source_signal in signals:
		GameState.save_data = with_rune
		panel.refresh()
		assert_eq(_text(panel, "ValueLabel"), "Dungeon 1,45 · Boss 1,45")
		GameState.save_data = without_rune

		source_signal.emit()

		assert_eq(_text(panel, "ValueLabel"), "Dungeon 1 · Boss 1", source_signal.get_name())


# PRD Kettenblitz/Pulsschlag, Etappe 5: Der Grundschaden ist der des Start-Zaubers im Stab, nicht
# der des Feuerballs (Kettenblitz 0,8, Pulsschlag 1,3 mal Angriffsschaden 1,
# chain_lightning_config.tres und pulse_config.tres).
func test_the_hit_is_the_one_of_the_start_spell_in_the_staff() -> void:
	start_game_with(_character_with("copper_staff", [], &"pulse"))

	var panel := _build_panel()

	assert_eq(_text(panel, "NameLabel"), "Pulsschlag: Schaden pro Treffer")
	assert_string_starts_with(_text(panel, "ValueLabel"), "Dungeon 1,3 ·")
	start_game_with(_character_with("copper_staff", [], &"chain_lightning"))
	panel.refresh()
	assert_string_starts_with(_text(panel, "ValueLabel"), "Dungeon 0,8 ·")
