extends UiStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 5.7, Etappe 4): das Runen-Fenster eines Stabs. Es zeigt Stab und
# Eigenschaft, den Platz der Fertigkeits-Rune, die Plätze der Unterstützungs-Runen und die Runen im
# Lager. Ein Klick auf eine Rune setzt sie in den ersten freien Platz, ein Klick auf einen belegten
# Platz nimmt sie heraus (Ziehen geht auch; nichts geht nur mit Ziehen).

const PanelScene = preload("res://src/features/runes/rune_panel.tscn")
const STAFF: String = "staff-1"


func _character(runes: Dictionary[String, int], in_active_grid: bool = true) -> SaveData:
	var staff_entry := GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0)
	var active: Array[GridItemEntry] = []
	var storage: Array[GridItemEntry] = []
	if in_active_grid:
		active.append(staff_entry)
	else:
		storage.append(staff_entry)
	var holdings := SaveFixture.holdings_with(
		runes, game_content, ItemHoldings.create(active, storage)
	)
	var save_data := SaveData.create_new(game_content).with_holdings(holdings)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: StaffRuneSet.create(&"fireball")}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func _build_panel(follows_active_staff: bool = false) -> RunePanel:
	var panel := PanelScene.instantiate() as RunePanel
	panel.follows_active_staff = follows_active_staff
	add_child_autofree(panel)
	if not follows_active_staff:
		panel.show_staff(STAFF)
	return panel


func test_the_panel_shows_the_staff_its_trait_and_its_slots() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	assert_eq(panel.get_staff_name_text(), "Eisenstab der Salve")
	assert_string_starts_with(panel.get_trait_text(), "Salve: ")
	assert_eq(panel.get_support_slots().size(), 2)
	assert_eq(panel.get_skill_slot().get_rune_item_id(), "skill_rune_fireball")
	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "")
	assert_string_starts_with(panel.get_summary_text(), "Feuerball: 1 Geschoss, Abklingzeit ")


func test_every_slot_is_big_enough_to_hit() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	for slot in panel.get_support_slots():
		assert_gte(slot.custom_minimum_size.x, 44.0)
		assert_gte(slot.custom_minimum_size.y, 44.0)
	assert_gt(
		panel.get_skill_slot().custom_minimum_size.x,
		panel.get_support_slots()[0].custom_minimum_size.x,
		"der Platz der Fertigkeit ist größer"
	)


func test_the_list_shows_the_runes_in_the_storage_with_level_and_count() -> void:
	start_game_with(_character({"rune_pierce_2": 3, "rune_burst_1": 1}))

	var panel := _build_panel()

	assert_eq(
		panel.get_list_texts(),
		["Durchbohren (Stufe 2) ×3", "Glutbersten (Stufe 1) ×1"] as Array[String]
	)


func test_without_runes_the_list_says_where_they_come_from() -> void:
	start_game_with(_character({}))

	var panel := _build_panel()

	assert_true(panel.get_list_texts().is_empty())
	assert_true(panel.is_empty_hint_visible())


func test_a_click_on_a_rune_puts_it_into_the_first_free_slot() -> void:
	start_game_with(_character({"rune_pierce_2": 2}))
	var panel := _build_panel()

	panel.get_list_rows()[0].pressed.emit()

	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "rune_pierce_2")
	assert_eq(panel.get_list_texts(), ["Durchbohren (Stufe 2) ×1"] as Array[String])
	assert_string_contains(panel.get_summary_text(), "durchschlägt 2 Gegner")
	var factor := game_content.runes.get_support_rune(&"pierce").get_power_dps_factor(2)
	assert_eq(
		panel.get_dps_text(),
		"Schaden pro Sekunde: +%d %% gegenüber dem leeren Stab" % roundi((factor - 1.0) * 100.0)
	)


func test_a_click_on_a_filled_slot_takes_the_rune_out() -> void:
	start_game_with(_character({"rune_pierce_2": 1}))
	var panel := _build_panel()
	panel.get_list_rows()[0].pressed.emit()

	panel.get_support_slots()[0].pressed.emit()

	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "")
	assert_eq(panel.get_list_texts(), ["Durchbohren (Stufe 2) ×1"] as Array[String])


func test_a_rune_that_cannot_go_in_says_why() -> void:
	start_game_with(_character({"rune_pierce_1": 1, "rune_pierce_3": 1}))
	var panel := _build_panel()
	panel.get_list_rows()[0].pressed.emit()

	panel.get_list_rows()[0].pressed.emit()

	assert_eq(
		panel.get_feedback_text(), "Dieselbe Unterstützungs-Rune passt nur einmal in einen Stab."
	)


func test_dropping_a_rune_on_a_slot_puts_it_there() -> void:
	start_game_with(_character({"rune_burst_1": 1}))
	var panel := _build_panel()
	var slot := panel.get_support_slots()[1]
	var drag_data: Variant = panel.get_list_rows()[0].get_drag_data_for_test()

	assert_true(slot._can_drop_data(Vector2.ZERO, drag_data))
	slot._drop_data(Vector2.ZERO, drag_data)

	assert_eq(panel.get_support_slots()[1].get_rune_item_id(), "rune_burst_1")
	assert_eq(panel.get_support_slots()[0].get_rune_item_id(), "")


func test_three_equal_runes_can_be_merged_in_the_list() -> void:
	start_game_with(_character({"rune_pierce_1": 3, "rune_burst_1": 2, "ingot_copper": 1}))
	var panel := _build_panel()

	assert_null(panel.get_merge_button("rune_burst_1"), "zwei reichen nicht")
	var button := panel.get_merge_button("rune_pierce_1")
	assert_false(button.disabled)
	assert_eq(
		button.tooltip_text,
		"3 gleiche Runen werden eine der Stufe 2. Kostet 1 × Kupferbarren, gibt 10 Juwelier-EP."
	)

	button.pressed.emit()

	assert_eq(
		panel.get_list_texts(),
		["Durchbohren (Stufe 2) ×1", "Glutbersten (Stufe 1) ×2"] as Array[String]
	)


func test_the_merge_button_says_what_is_missing() -> void:
	start_game_with(_character({"rune_pierce_1": 3}))
	var panel := _build_panel()

	var button := panel.get_merge_button("rune_pierce_1")

	assert_true(button.disabled)
	assert_eq(button.tooltip_text, "Zum Verschmelzen fehlt: 1 × Kupferbarren.")


func test_the_filter_shows_only_one_kind() -> void:
	start_game_with(_character({"rune_pierce_2": 1, "skill_rune_fireball": 1}))
	var panel := _build_panel()

	panel.show_filter(RunePanel.Filter.SKILL)
	var skill_only := panel.get_list_texts()
	panel.show_filter(RunePanel.Filter.SUPPORT)
	var support_only := panel.get_list_texts()

	assert_eq(skill_only, ["Fertigkeits-Rune Feuerball ×1"] as Array[String])
	assert_eq(support_only, ["Durchbohren (Stufe 2) ×1"] as Array[String])


func test_the_panel_of_the_character_screen_follows_the_active_staff() -> void:
	start_game_with(_character({}, false))
	var panel := _build_panel(true)

	assert_true(panel.is_no_staff_hint_visible())

	GameState.move_grid_item(
		GridMove.create(STAFF, GridLayouts.GridName.ACTIVE, GridPlacement.create(0, 0, 0))
	)

	assert_false(panel.is_no_staff_hint_visible())
	assert_eq(panel.get_staff_name_text(), "Eisenstab der Salve")


func test_a_slot_in_the_mentor_staff_shows_the_level_the_rune_works_at() -> void:
	# Schwere Glut Stufe 1 wirkt im Kupferstab des Lehrmeisters als Stufe 2: +45 % statt +30 %.
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "copper_staff", 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"heavy_ember", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"fireball", supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	start_game_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)

	var panel := _build_panel()

	var tooltip := panel.get_support_slots()[0].tooltip_text
	var rune := game_content.runes.get_support_rune(&"heavy_ember")
	assert_string_contains(tooltip, "Stufe 1, wirkt in diesem Stab als Stufe 2")
	assert_string_contains(tooltip, RuneTexts.describe_level(rune, 2, game_content.runes.ui))
	assert_false(tooltip.contains(RuneTexts.describe_level(rune, 1, game_content.runes.ui)))
