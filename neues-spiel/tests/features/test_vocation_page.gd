extends UiStateTestCase

# Neu (PRD Berufungen und Passivbaum 4.5, Etappe 4): das Berufungs-Fenster im ganzen Fenster.
# Gesperrt nennt es den Boss; danach drei Karten (Name, Satz, zwei Kernregeln), eine Wahl, der
# Wahl-Moment, dann der Baum (Vergeben, Zurücknehmen, die zweite Kernregel gesperrt mit Grund). Oben
# freie Punkte und „Nächster Punkt“. Der Wechsel nennt den Preis, sperrt ohne Schwarzglut mit Grund
# und fragt nach. Echter Inhalt: Pyromant, Sturmrufer, Blutmagier; Wechsel 3 Schwarzglut.

const ScreenScene = preload("res://src/features/vocations/vocation_screen.tscn")
const REGISTRY_PATH: String = "res://src/features/main/feature_registry.tres"
## Obergrenze der Bilder, die ein Test auf das Ende des Wahl-Moments wartet.
const MAX_SHOW_STEPS: int = 200


func _character(
	tiers: Dictionary[String, int], black_ember: int = 0, vocation_id: StringName = &""
) -> SaveData:
	var inventory: Dictionary[String, int] = {}
	if black_ember > 0:
		inventory["black_ember"] = black_ember
	var save_data := new_character_with_inventory(inventory).with_boss_records(
		VocationFixture.records(tiers)
	)
	if vocation_id == &"":
		return save_data
	return save_data.with_meta_progression(
		save_data.meta_progression.with_vocation(VocationState.create(vocation_id))
	)


func _open() -> VocationScreen:
	var screen := ScreenScene.instantiate() as VocationScreen
	add_child_autofree(screen)
	return screen


func _text(screen: VocationScreen, label_name: String) -> String:
	return (screen.get_page().get_node("%" + label_name) as Label).text


func _card(page: VocationPage, vocation_id: StringName) -> VocationCard:
	for card in page.get_cards():
		if card.vocation.id == vocation_id:
			return card
	return null


## Lässt den Wahl-Moment bis zum Ende laufen (höchstens MAX_SHOW_STEPS Schritte).
func _finish_show(page: VocationPage, show: VocationChoiceShow) -> void:
	for _step in MAX_SHOW_STEPS:
		if not page.is_show_running():
			return
		show.advance(0.05)


func test_the_vocations_have_their_own_fullscreen_entry() -> void:
	var entry := (load(REGISTRY_PATH) as FeatureRegistry).get_entry(FeatureFlags.Feature.VOCATIONS)

	assert_eq(entry.label, "Berufung")
	assert_eq(entry.fullscreen_scene, ScreenScene)
	assert_eq(entry.nav_group, FeatureEntry.NavGroup.CHARACTER)


func test_before_the_first_deathknight_victory_the_window_names_the_boss() -> void:
	start_game_with(_character({"warlock": 4}))
	var screen := _open()

	assert_eq(screen.get_page().get_mode(), VocationPage.Mode.LOCKED)
	assert_string_contains(_text(screen, "VocationLockedLabel"), "Deathknight")
	assert_false(screen.get_page().get_node("%VocationChoiceBox").visible)


func test_after_the_victory_six_cards_show_name_and_both_core_rules() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}))
	var page := _open().get_page()

	assert_eq(page.get_mode(), VocationPage.Mode.CHOOSE)
	assert_eq(page.get_cards().size(), 6, "seit PRD Zauber2 Etappe 6 sechs Berufungen")
	var pyromant := _card(page, &"pyromant").get_text()
	assert_string_contains(pyromant, "Pyromant")
	assert_string_contains(pyromant, "Scheiterhaufen: Brand stapelt ohne Obergrenze.")
	assert_string_contains(pyromant, "Feuertod: Brennende Gegner explodieren beim Tod.")
	assert_true(page.get_main_button().disabled, "ohne gewählte Karte gesperrt")
	assert_eq(page.get_main_button().text, "Wähle eine Karte")


# Wunsch von Daniel, 05.12.2026: „1 Berufungspunkt frei“, aber „3 Berufungspunkte frei“.
func test_one_free_point_is_singular() -> void:
	start_game_with(_character({"deathknight": 1}))

	assert_eq(_text(_open(), "VocationPointsLabel"), "1 Berufungspunkt frei")


func test_the_header_shows_points_and_where_the_next_one_comes_from() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}))
	var screen := _open()

	assert_eq(_text(screen, "VocationPointsLabel"), "3 Berufungspunkte frei")
	assert_eq(_text(screen, "VocationEarnedLabel"), "3 von höchstens 6 verdient")
	assert_eq(_text(screen, "VocationNextPointLabel"), "Nächster Punkt: Der Seelenhirte besiegen")


func test_the_next_point_of_a_beaten_boss_names_the_conditions() -> void:
	start_game_with(
		_character({"deathknight": 1, "warlock": 1, "soul_shepherd": 1, "archivist": 1})
	)

	assert_string_ends_with(_text(_open(), "VocationNextPointLabel"), " ab 1 Bedingung")


func test_choosing_plays_the_moment_and_then_shows_the_tree() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}))
	var screen := _open()
	var page := screen.get_page()
	var show := screen.get_node("%VocationChoiceShow") as VocationChoiceShow

	_card(page, &"sturmrufer").activated.emit()
	assert_eq(page.get_main_button().text, "Sturmrufer wählen")
	page.get_main_button().pressed.emit()

	assert_eq(GameState.get_vocation().id, &"sturmrufer", "gleich gespeichert")
	assert_true(page.is_show_running())
	assert_true(_card(page, &"sturmrufer").scale.x >= 1.0)
	show.advance(0.3)
	assert_almost_eq(_card(page, &"pyromant").modulate.a, 0.6, 0.45, "die anderen verblassen")
	_finish_show(page, show)
	assert_false(page.is_show_running())
	assert_eq(page.get_mode(), VocationPage.Mode.TREE)
	assert_not_null(page.get_tree_view().get_node_button(&"aufgeladen"))


func test_a_second_click_on_the_chosen_card_confirms() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}))
	var screen := _open()
	var page := screen.get_page()

	_card(page, &"blutmagier").activated.emit()
	_card(page, &"blutmagier").activated.emit()
	screen.get_node("%VocationChoiceShow").skip()

	assert_eq(GameState.get_vocation().id, &"blutmagier")
	assert_eq(page.get_mode(), VocationPage.Mode.TREE)


func test_nodes_are_allocated_and_refunded_in_the_tree() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}, 0, &"pyromant"))
	var screen := _open()
	var page := screen.get_page()
	var tree := page.get_tree_view()

	assert_eq(tree.get_node_button(&"zuendfunke").state, VocationNodeButton.State.AVAILABLE)
	assert_eq(tree.get_node_button(&"heisse_hand").state, VocationNodeButton.State.BLOCKED)
	tree.get_node_button(&"zuendfunke").pressed.emit()

	assert_eq(GameState.get_allocated_vocation_nodes(), PackedStringArray(["zuendfunke"]))
	assert_eq(tree.get_node_button(&"zuendfunke").state, VocationNodeButton.State.ALLOCATED)
	assert_eq(_text(screen, "VocationPointsLabel"), "2 Berufungspunkte frei")
	assert_string_contains(_text(screen, "VocationTitleLabel"), "Pyromant")
	tree.get_node_button(&"zuendfunke").refund_requested.emit()
	assert_eq(GameState.get_allocated_vocation_nodes(), PackedStringArray())


func test_the_other_core_rule_is_struck_through_and_says_why() -> void:
	var path: Array[String] = [
		"zuendfunke",
		"heisse_hand",
		"trockenes_holz",
		"glutnest",
		"scheiterhaufen",
		"brandbeschleuniger"
	]
	var save_data := VocationFixture.save_with_vocation(game_content, &"pyromant", path)
	start_game_with(
		save_data.with_boss_records(VocationFixture.records({"deathknight": 4, "warlock": 4}))
	)
	var tree := _open().get_page().get_tree_view()

	var feuertod := tree.get_node_button(&"feuertod")
	assert_eq(feuertod.state, VocationNodeButton.State.CORE_LOCKED)
	assert_string_contains(feuertod.tooltip_text, "Scheiterhaufen")
	assert_string_contains(feuertod.tooltip_text, "Nur eine Kernregel")


func test_without_black_ember_the_change_is_locked_and_names_the_reason() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}, 1, &"pyromant"))
	var screen := _open()
	var page := screen.get_page()

	assert_eq(page.get_main_button().text, "Berufung wechseln (3 Schwarzglut)")
	page.get_main_button().pressed.emit()
	assert_eq(page.get_mode(), VocationPage.Mode.CHANGE)
	_card(page, &"sturmrufer").activated.emit()

	assert_true(page.get_main_button().disabled)
	assert_eq(page.get_main_button().text, "Sturmrufer wählen · 3 Schwarzglut")
	assert_eq(page.get_main_button().tooltip_text, "Du hast 1 von 3 Schwarzglut.")
	assert_eq(_text(screen, "VocationHintLabel"), "Du hast 1 von 3 Schwarzglut.")


func test_the_change_asks_first_and_then_costs_three_black_ember() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}, 3, &"pyromant"))
	var screen := _open()
	var page := screen.get_page()
	page.get_main_button().pressed.emit()
	_card(page, &"pyromant").activated.emit()
	assert_eq(page.get_main_button().text, "Das ist deine Berufung")
	_card(page, &"blutmagier").activated.emit()

	page.get_main_button().pressed.emit()
	assert_true(page.get_confirm_modal().is_open(), "erst die Rückfrage")
	assert_eq(GameState.get_vocation().id, &"pyromant")
	assert_string_contains(_text(screen, "VocationConfirmLabel"), "von Pyromant zu Blutmagier")
	(page.get_node("%VocationConfirmButton") as Button).pressed.emit()
	screen.get_node("%VocationChoiceShow").skip()

	assert_eq(GameState.get_vocation().id, &"blutmagier")
	assert_eq(GameState.save_data.holdings.count_of("black_ember"), 0)
	assert_eq(page.get_mode(), VocationPage.Mode.TREE)


func test_escape_first_skips_the_moment_then_leaves_the_change_then_the_window() -> void:
	start_game_with(_character({"deathknight": 1, "warlock": 2}, 0, &"pyromant"))
	var screen := _open()
	var page := screen.get_page()
	watch_signals(screen)
	page.get_main_button().pressed.emit()

	assert_true(page.handle_cancel(), "Esc verlässt den Wechsel")
	assert_eq(page.get_mode(), VocationPage.Mode.TREE)
	assert_false(page.handle_cancel(), "danach schließt Esc das Fenster")


# Neu (Etappe 9): Der Enzyklopädie-Knopf führt auf die Seite „Berufungen“; die Dev-Werkzeuge stehen
# auch im gesperrten Fenster (nur im Debug-Build) und gehen über die echten Regeln.
func test_the_encyclopedia_button_opens_the_page_of_the_vocations() -> void:
	start_game_with(_character({}))
	var button := _open().get_page().get_node("%EncyclopediaButton") as EncyclopediaButton

	assert_eq(button.page, InfoSection.Category.VOCATIONS)


func test_the_dev_tools_unlock_add_points_and_give_black_ember() -> void:
	start_game_with(_character({}))
	var page := _open().get_page()
	var row := page.get_node("%VocationDevRow") as Control
	assert_true((page.get_node("%VocationDebugBox") as Control).visible, "auch gesperrt")
	assert_eq(page.get_mode(), VocationPage.Mode.LOCKED)

	(row.get_node("DevUnlockButton") as Button).pressed.emit()
	assert_eq(page.get_mode(), VocationPage.Mode.CHOOSE)
	assert_eq(GameState.get_available_vocation_points(), 1)
	(row.get_node("DevAddPointButton") as Button).pressed.emit()
	assert_eq(GameState.get_available_vocation_points(), 2)
	(row.get_node("DevBlackEmberButton") as Button).pressed.emit()
	assert_eq(GameState.save_data.holdings.count_of("black_ember"), 3)


func test_without_a_game_the_dev_tools_change_nothing() -> void:
	var page := _open().get_page()
	var row := page.get_node("%VocationDevRow") as Control

	for button_name: String in ["DevUnlockButton", "DevAddPointButton", "DevBlackEmberButton"]:
		(row.get_node(button_name) as Button).pressed.emit()

	assert_eq(page.get_mode(), VocationPage.Mode.NOT_LOADED)
	assert_false(GameState.has_game())
