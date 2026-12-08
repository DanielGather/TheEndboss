extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 10.4, Etappe A7): Das Fenster der Wegmarke zeigt auch
# viele Karten lesbar (Opfer: jede gewählte Werte-Karte). Mehr Karten, als in eine Reihe passen
# (`level_up_cards_at_full_width`), brechen in Reihen um; hoch und runter wechseln die Reihe, und
# der Hinweis nennt nur Zifferntasten, die es gibt.

const OverlayScene = preload("res://src/features/dungeon/ui/waypoint_overlay.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func _build_overlay() -> WaypointOverlay:
	var overlay := OverlayScene.instantiate() as WaypointOverlay
	overlay.ui_config = overlay.ui_config.duplicate() as DungeonUiConfig
	overlay.ui_config.level_up_input_lock_ms = 0.0
	add_child_autofree(overlay)
	return overlay


func _cards(count: int) -> Array[AbilityUpgradeOption]:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	var cards: Array[AbilityUpgradeOption] = []
	for upgrade in abilities.upgrades:
		if cards.size() < count:
			cards.append(upgrade)
	return cards


func _show(overlay: WaypointOverlay, count: int) -> void:
	overlay.show_step(20, "Titel", "Aufforderung", _cards(count), false)


func test_few_cards_stand_in_one_row() -> void:
	var overlay := _build_overlay()
	_show(overlay, 3)

	assert_eq((overlay.get_node("%Cards") as GridContainer).columns, 3)


func test_many_cards_wrap_into_rows_of_the_full_width() -> void:
	var overlay := _build_overlay()
	_show(overlay, 12)

	var columns := (overlay.get_node("%Cards") as GridContainer).columns
	assert_eq(overlay.get_cards().size(), 12)
	assert_eq(columns, overlay.ui_config.level_up_cards_at_full_width)


func test_up_and_down_change_the_row() -> void:
	var overlay := _build_overlay()
	_show(overlay, 12)
	var cards := overlay.get_cards()
	var columns := overlay.ui_config.level_up_cards_at_full_width
	var first := cards[0].get_button()

	var below := first.get_node(first.focus_neighbor_bottom)
	var above := first.get_node(first.focus_neighbor_top)

	assert_eq(below, cards[columns].get_button(), "runter: dieselbe Spalte, nächste Reihe")
	assert_eq(above, first, "über der ersten Reihe bleibt der Fokus")


func test_the_hint_names_only_number_keys_that_exist() -> void:
	var overlay := _build_overlay()
	_show(overlay, 12)

	var last := 1
	while InputMap.has_action(StringName("level_up_choice_%d" % (last + 1))):
		last += 1
	var hint := (overlay.get_node("%HintLabel") as Label).text

	assert_string_contains(
		hint, InputActionText.get_key_text(StringName("level_up_choice_%d" % last))
	)
	assert_false(hint.contains("?"), "keine Taste ohne Belegung")


func test_a_number_key_with_many_cards_chooses_its_card() -> void:
	var overlay := _build_overlay()
	_show(overlay, 12)
	watch_signals(overlay)
	var event := InputMap.action_get_events(&"level_up_choice_2")[0].duplicate() as InputEventKey
	event.pressed = true

	overlay._unhandled_input(event)

	assert_signal_emitted_with_parameters(
		overlay, "option_chosen", [overlay.get_cards()[1].get_option_id()]
	)
