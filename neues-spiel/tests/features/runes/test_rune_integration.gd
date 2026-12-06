extends UiStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 5.7, Etappe 4): Das Runen-Fenster steckt im Detail-Fenster
# (statt der Werte, die ein Stab nicht hat) und hinter einem Knopf im Charakter-Screen; im Raster
# zeigt ein Stab seine Runenplätze als Punkte und im Infokasten Eigenschaft, Plätze und Runen.

const DetailPanelScene = preload("res://src/features/inventory_grid/item_detail_panel.tscn")
const ButtonScene = preload("res://src/features/runes/rune_window_button.tscn")
const BoardScene = preload("res://src/features/inventory_grid/item_grid_board.tscn")
const STAFF: String = "staff-1"


func _character() -> SaveData:
	var active: Array[GridItemEntry] = [
		GridItemEntry.create(STAFF, "iron_staff_volley", 0, 0, 0),
		GridItemEntry.create("hat-1", "warlock_helm", 2, 0, 0),
	]
	var holdings := SaveFixture.holdings_with(
		{"rune_pierce_2": 1}, game_content, ItemHoldings.create(active, [])
	)
	# Der Warlock-Helm trägt gewürfelte Werte.
	var save_data := SaveFixture.with_affixes(
		SaveData.create_new(game_content).with_holdings(holdings), "hat-1", SaveFixture.hat_values()
	)
	var supports: Dictionary[int, SocketedRune] = {1: SocketedRune.create(&"burst", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"fireball", supports)
	}
	return save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)


func test_the_detail_panel_shows_the_runes_of_a_selected_staff() -> void:
	start_game_with(_character())
	var panel := add_child_autofree(DetailPanelScene.instantiate()) as ItemDetailPanel
	var rune_panel := panel.get_node("%RunePanel") as RunePanel

	panel.show_selection(STAFF)

	assert_true(rune_panel.visible)
	assert_eq(rune_panel.get_staff_name_text(), "Eisenstab der Salve")
	assert_false((panel.get_node("%StatList") as Control).visible, "ein Stab hat keine Werte")
	assert_false((panel.get_node("%AffixBlock") as Control).visible)
	assert_false((panel.get_node("%StatsHeading") as Control).visible)


func test_the_detail_panel_shows_other_gear_as_before() -> void:
	start_game_with(_character())
	var panel := add_child_autofree(DetailPanelScene.instantiate()) as ItemDetailPanel
	panel.show_selection(STAFF)

	panel.show_selection("hat-1")

	assert_false((panel.get_node("%RunePanel") as Control).visible)
	assert_true((panel.get_node("%StatsHeading") as Control).visible)
	assert_true((panel.get_node("%AffixBlock") as Control).visible, "die Werte des Stücks")


func test_the_button_of_the_character_screen_opens_the_runes_of_the_active_staff() -> void:
	start_game_with(_character())
	var button := add_child_autofree(ButtonScene.instantiate()) as RuneWindowButton

	button.pressed.emit()

	assert_eq(button.text, "Runen im Stab")
	assert_true(button.is_open())
	assert_eq(button.get_rune_panel().get_staff_name_text(), "Eisenstab der Salve")
	assert_gte(button.custom_minimum_size.y, 44.0)


func test_a_staff_shows_its_runes_under_their_own_heading_without_a_second_name() -> void:
	# PRD GUI-Untermenüs P1: Der Name steht nur einmal, im Kopf des Detail-Fensters.
	start_game_with(_character())
	var panel := add_child_autofree(DetailPanelScene.instantiate()) as ItemDetailPanel

	panel.show_selection(STAFF)

	assert_true((panel.get_node("%RuneHeading") as Control).visible)
	assert_eq((panel.get_node("%RuneHeading") as Label).text, "RUNEN")
	var rune_panel := panel.get_node("%RunePanel") as RunePanel
	assert_false((rune_panel.get_node("%StaffNameLabel") as Control).visible)
	assert_eq((panel.get_node("%NameLabel") as Label).text, "Eisenstab der Salve")
