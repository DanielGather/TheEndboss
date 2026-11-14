extends UiStateTestCase

# Neu (Wunsch von Daniel): Das Dungeon-Fenster zeigt je Dungeon eine lange Leiste mit Name,
# Fortschritt, der Reihe der Stufen (freie wählbar, die nächsten gesperrt zur Vorschau), den
# Modifikatoren, der Bewertung und dem Knopf "Dungeon betreten". Ein gesperrter Dungeon zeigt, was
# fehlt, und lässt sich nicht betreten. Der Knopf bittet um die Welt und merkt Dungeon und Stufe.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")

var _panel: DungeonPanel
var _crypt: DungeonDef
var _tower: DungeonDef
var _requested_scene: PackedScene = null
var _requested_start_at_once: bool = false


func before_each() -> void:
	super.before_each()
	_requested_scene = null
	_requested_start_at_once = false
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()


func after_each() -> void:
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()
	super.after_each()


## Startet das Spiel mit der Krypta und einem gesperrten Turm (Voraussetzung: Krypta Stufe 5) und
## baut das Fenster; `ui_config` ist änderbar, bevor es in den Baum kommt.
func _build_panel(ui_config: DungeonUiConfig = null) -> DungeonPanel:
	var real_dungeon := game_content.dungeon
	# Die Krypta ohne Obergrenze: Die Tests der Stufenreihe brauchen viele Stufen (die echte hat 4).
	_crypt = real_dungeon.get_first_dungeon().duplicate() as DungeonDef
	_crypt.max_tier = 0
	_tower = DungeonConfigFixture.build_dungeon("tower")
	_tower.display_name = "Turm"
	_tower.sort_order = 99
	_tower.unlock_requirement = DungeonUnlockRequirement.new()
	_tower.unlock_requirement.dungeon_id = _crypt.id
	_tower.unlock_requirement.tier = 5
	var content := real_dungeon.duplicate() as DungeonContent
	content.dungeons = [_crypt, _tower] as Array[DungeonDef]
	var content_with_tower := game_content.duplicate() as GameContent
	content_with_tower.dungeon = content
	GameState.setup(content_with_tower, SaveService)
	start_game_with(SaveData.create_new(content_with_tower))

	_panel = PanelScene.instantiate() as DungeonPanel
	if ui_config != null:
		_panel.ui_config = ui_config
	_panel.fullscreen_scene_requested.connect(_on_scene_requested)
	return add_child_autofree(_panel) as DungeonPanel


func _on_scene_requested(scene: PackedScene, starts_at_once: bool) -> void:
	_requested_scene = scene
	_requested_start_at_once = starts_at_once


## Bucht, dass diese Stufe geschafft ist (schaltet die nächste frei).
func _clear_tier(tier: int) -> void:
	assert_true(GameState.record_dungeon_result(_crypt, tier, true).is_ok)


func _selected_tier_of(bar: DungeonBar) -> int:
	for button in bar.get_tier_buttons():
		if button.button_pressed:
			return int(button.text)
	return 0


func _enabled_tiers_of(bar: DungeonBar) -> Array[int]:
	var tiers: Array[int] = []
	for button in bar.get_tier_buttons():
		if not button.disabled:
			tiers.append(int(button.text))
	return tiers


func test_each_dungeon_is_a_bar_with_its_name_in_the_order_of_the_content() -> void:
	_build_panel()

	var bars := _panel.get_bars()

	assert_eq(bars.size(), 2)
	assert_eq((bars[0].get_node("%NameLabel") as Label).text, "Krypta")
	assert_eq((bars[1].get_node("%NameLabel") as Label).text, "Turm")


func test_a_fresh_character_can_choose_the_first_tier_and_sees_the_next_ones_locked() -> void:
	_build_panel()

	var crypt_bar := _panel.get_bars()[0]
	var buttons := crypt_bar.get_tier_buttons()

	assert_eq(_enabled_tiers_of(crypt_bar), [1] as Array[int])
	assert_eq(_selected_tier_of(crypt_bar), 1)
	assert_eq(buttons.size(), 3, "Stufe 1 und zwei gesperrte zur Vorschau")
	assert_true(buttons[1].disabled)
	assert_string_contains(
		buttons[1].tooltip_text, "2", "der Tooltip sagt, welche Stufe gesperrt ist"
	)
	assert_eq(crypt_bar.get_status_text(), "Noch keine Stufe geschafft")


func test_the_tier_buttons_are_big_enough_to_hit() -> void:
	_build_panel()

	var button := _panel.get_bars()[0].get_tier_buttons()[0]

	assert_gte(button.custom_minimum_size.x, 44.0)
	assert_gte(button.custom_minimum_size.y, 44.0)


func test_a_cleared_tier_unlocks_the_next_and_shows_the_best_tier() -> void:
	_build_panel()

	_clear_tier(1)

	var crypt_bar := _panel.get_bars()[0]
	assert_eq(_enabled_tiers_of(crypt_bar), [1, 2] as Array[int], "das Fenster aktualisiert sich")
	assert_eq(crypt_bar.get_status_text(), "Höchste Stufe: 1")


func test_choosing_a_tier_marks_it_and_shows_it_next_to_the_enter_button() -> void:
	_build_panel()
	_clear_tier(2)
	var crypt_bar := _panel.get_bars()[0]

	crypt_bar.get_tier_buttons()[1].pressed.emit()

	assert_eq(_selected_tier_of(crypt_bar), 2)
	assert_eq(
		(crypt_bar.get_node("%SelectedLabel") as Label).text,
		"Gewählt: Stufe 2 · Drop-Chance +10 Prozentpunkte"
	)


func test_the_rating_is_shown_as_a_word() -> void:
	_build_panel()

	var rating_text := _panel.get_bars()[0].get_rating_text()

	var words: Array[String] = ["Sehr schwer", "Schwer", "Angemessen", "Leicht"]
	var shows_a_word := false
	for word in words:
		shows_a_word = shows_a_word or rating_text.contains(word)
	assert_true(shows_a_word, rating_text)


func test_a_locked_dungeon_says_what_is_missing_and_cannot_be_entered() -> void:
	_build_panel()

	var tower_bar := _panel.get_bars()[1]

	assert_string_contains(tower_bar.get_status_text(), "Gesperrt")
	assert_string_contains(tower_bar.get_status_text(), "Krypta")
	assert_string_contains(tower_bar.get_status_text(), "5")
	assert_true(tower_bar.get_enter_button().disabled)
	assert_false((tower_bar.get_node("%TierStrip") as Control).visible)
	assert_lt(tower_bar.modulate.a, 1.0, "abgeblendet")


func test_entering_asks_for_the_world_and_remembers_dungeon_and_tier() -> void:
	_build_panel()
	_clear_tier(2)
	var crypt_bar := _panel.get_bars()[0]
	crypt_bar.get_tier_buttons()[1].pressed.emit()

	crypt_bar.get_enter_button().pressed.emit()

	assert_eq(_requested_scene, _panel.world_scene)
	assert_true(_requested_start_at_once, "ohne Start-Bildschirm")
	assert_eq(DungeonWorld.restart_dungeon_id, _crypt.id)
	assert_eq(DungeonWorld.restart_tier, 2)


func test_the_last_played_tier_is_selected_when_the_window_opens() -> void:
	_build_panel()
	_clear_tier(3)
	assert_true(GameState.record_dungeon_result(_crypt, 2, false).is_ok)

	_panel.refresh()

	assert_eq(_selected_tier_of(_panel.get_bars()[0]), 2)


func test_a_refresh_keeps_the_tier_chosen_in_the_window() -> void:
	_build_panel()
	_clear_tier(3)
	_panel.get_bars()[0].get_tier_buttons()[2].pressed.emit()

	GameState.stats_changed.emit()

	assert_eq(_selected_tier_of(_panel.get_bars()[0]), 3)


func test_a_long_row_shows_only_the_highest_tiers() -> void:
	var ui_config := (
		load("res://src/config/dungeon/dungeon_ui_config.tres").duplicate() as DungeonUiConfig
	)
	ui_config.tier_strip_max_buttons = 4
	ui_config.tier_strip_locked_preview_count = 1
	_build_panel(ui_config)
	_clear_tier(9)

	var tiers: Array[int] = []
	for button in _panel.get_bars()[0].get_tier_buttons():
		tiers.append(int(button.text))

	assert_eq(tiers, [8, 9, 10, 11] as Array[int], "vier Knöpfe insgesamt, die höchsten")


func test_without_a_loaded_game_a_hint_replaces_the_bars() -> void:
	_panel = PanelScene.instantiate() as DungeonPanel
	GameState.setup(game_content, SaveService)

	add_child_autofree(_panel)

	assert_eq(_panel.get_bars().size(), 0)
	assert_true((_panel.get_node("%NotLoadedLabel") as Label).visible)


# Die Info-Box (PRD Fähigkeiten-Upgrades 11.1 und 17.21)


func test_every_bar_has_an_info_button_with_the_texts_of_the_box() -> void:
	_build_panel()

	for bar in _panel.get_bars():
		assert_eq(bar.get_info_button().text, "i")
		assert_eq(bar.get_info_button().tooltip_text, "Regeln dieses Dungeons")
		assert_gte(bar.get_info_button().custom_minimum_size.x, 44.0)


func test_hovering_the_button_builds_the_box_for_the_selected_tier_as_a_tooltip() -> void:
	_build_panel()
	_clear_tier(2)
	var crypt_bar := _panel.get_bars()[0]
	crypt_bar.get_tier_buttons()[1].pressed.emit()

	var tooltip := crypt_bar.get_info_button()._make_custom_tooltip("") as DungeonInfoPanel
	add_child_autofree(tooltip)
	await get_tree().process_frame

	assert_not_null(tooltip)
	assert_eq((tooltip.get_node("%TitleLabel") as Label).text, "Krypta · Stufe 2")
	assert_true(tooltip.get_section_headings().has("Regeln"))


func test_clicking_the_button_pins_the_box_in_a_window_for_the_selected_tier() -> void:
	_build_panel()
	var crypt_bar := _panel.get_bars()[0]

	crypt_bar.get_info_button().pressed.emit()

	var popup := _panel.get_info_popup()
	assert_not_null(popup)
	assert_true(popup.visible)
	assert_eq((popup.get_panel().get_node("%TitleLabel") as Label).text, "Krypta · Stufe 1")
	popup.get_close_button().pressed.emit()
	assert_false(popup.visible)


func test_the_box_content_follows_the_tier_when_it_changes() -> void:
	_build_panel()
	_clear_tier(2)
	var crypt_bar := _panel.get_bars()[0]
	crypt_bar.get_tier_buttons()[1].pressed.emit()

	crypt_bar.get_info_button().pressed.emit()

	var title := _panel.get_info_popup().get_panel().get_node("%TitleLabel") as Label
	assert_eq(title.text, "Krypta · Stufe 2")
