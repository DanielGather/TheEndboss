extends UiStateTestCase

# Neu (Wunsch von Daniel): Unter den Stufen stehen Schalter für wählbare Modifikatoren. Wer sie
# zuschaltet, macht den Lauf schwerer und bekommt mehr Beute. Das Detailfenster des Dungeons zeigt
# die Wahl und den Bonus und gibt sie beim Betreten an die Welt weiter.

const PanelScene = preload("res://src/features/dungeon/panel/dungeon_panel.tscn")

var _panel: DungeonPanel


func before_each() -> void:
	super.before_each()
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()


func after_each() -> void:
	DungeonWorld.restart_dungeon_id = ""
	DungeonWorld.restart_tier = 0
	DungeonWorld.restart_modifier_ids = PackedStringArray()
	super.after_each()


func _build_panel() -> DungeonPanel:
	start_game_with(SaveData.create_new(game_content))
	_panel = PanelScene.instantiate() as DungeonPanel
	return add_child_autofree(_panel) as DungeonPanel


## Öffnet das Detailfenster der Krypta und gibt seine linke Spalte zurück.
func _crypt_bar() -> DungeonBar:
	_panel.get_tiles()[0].activated.emit()
	return _panel.get_detail_window().get_bar()


func _button_of(bar: DungeonBar, label: String) -> Button:
	for button in bar.get_modifier_buttons():
		if button.text == label:
			return button
	return null


func test_the_window_has_a_switch_per_selectable_modifier_under_the_tiers() -> void:
	_build_panel()

	var crypt_bar := _crypt_bar()
	var labels: Array[String] = []
	for button in crypt_bar.get_modifier_buttons():
		labels.append(button.text)

	assert_eq(labels, ["Gebündelte Magie", "Schwarm", "Zerbrechlich"] as Array[String])
	assert_false(crypt_bar.get_modifier_buttons()[0].button_pressed, "am Anfang alle aus")
	assert_false(crypt_bar.get_node("%ModifiersLabel").visible, "ohne Wahl keine Modifikator-Zeile")
	assert_true(crypt_bar.get_node("%ModifierChoice").visible)


func test_a_switch_explains_its_effect_and_its_loot_bonus_in_the_tooltip() -> void:
	_build_panel()

	var swarm := _button_of(_crypt_bar(), "Schwarm")

	assert_string_contains(swarm.tooltip_text, "Nahkämpfer")
	assert_string_contains(swarm.tooltip_text, "+25 %")


func test_switching_modifiers_on_shows_them_and_the_added_loot_bonus() -> void:
	_build_panel()
	var crypt_bar := _crypt_bar()

	_button_of(crypt_bar, "Schwarm").button_pressed = true
	_button_of(crypt_bar, "Zerbrechlich").button_pressed = true

	assert_string_contains(crypt_bar.get_modifiers_text(), "Schwarm, Zerbrechlich")
	assert_string_contains(crypt_bar.get_modifiers_text(), "Item-Menge +45 %")

	_button_of(crypt_bar, "Schwarm").button_pressed = false

	assert_string_contains(crypt_bar.get_modifiers_text(), "Item-Menge +20 %")


func test_the_choice_survives_a_refresh_and_changing_the_tier() -> void:
	_build_panel()
	_panel.refresh()
	var crypt_bar := _crypt_bar()
	_button_of(crypt_bar, "Schwarm").button_pressed = true

	_panel.refresh()
	crypt_bar = _crypt_bar()

	assert_true(_button_of(crypt_bar, "Schwarm").button_pressed)
	assert_string_contains(crypt_bar.get_modifiers_text(), "Item-Menge +25 %")


func test_entering_hands_the_chosen_modifiers_of_that_dungeon_to_the_world() -> void:
	_build_panel()
	var crypt_bar := _crypt_bar()
	_button_of(crypt_bar, "Zerbrechlich").button_pressed = true

	crypt_bar.get_enter_button().pressed.emit()

	assert_eq(DungeonWorld.restart_modifier_ids, PackedStringArray(["fragile"]))


func test_without_a_choice_the_world_gets_no_modifiers() -> void:
	_build_panel()

	_crypt_bar().get_enter_button().pressed.emit()

	assert_eq(DungeonWorld.restart_modifier_ids, PackedStringArray())
