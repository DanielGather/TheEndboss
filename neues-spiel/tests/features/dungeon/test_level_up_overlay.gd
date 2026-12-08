extends GutTest

# Neu (die Referenz hat keine Tests zu LevelUpOverlay.tsx): das Overlay zeigt je angebotener Option
# eine Karte mit Name, Stärke und Beschreibung aus der echten Config (`dungeon_abilities.tres`),
# meldet die Wahl per Maus und Tastatur und läuft nur in der Pause. Wie viele Karten es gibt,
# entscheidet die Welt (`test_dungeon_world_level_up.gd`).

const OverlayScene = preload("res://src/features/dungeon/ui/level_up_overlay.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"


func after_each() -> void:
	get_tree().paused = false


## Ein Overlay ohne Eingabesperre (die meisten Tests klicken sofort; die Sperre prüfen eigene
## Tests mit `_build_overlay(true)`). Die Config wird kopiert, die echte bleibt unverändert.
func _build_overlay(keeps_input_lock: bool = false) -> LevelUpOverlay:
	var overlay := OverlayScene.instantiate() as LevelUpOverlay
	overlay.ui_config = overlay.ui_config.duplicate() as DungeonUiConfig
	if not keeps_input_lock:
		overlay.ui_config.level_up_input_lock_ms = 0.0
	add_child_autofree(overlay)
	return overlay


## Drei Optionen in dieser Reihenfolge: Mehrfachschuss, Durchschlag (beide seit den Runen keine
## Karten mehr, nachgebaut in `FormerCardFixture`) und das echte Große Kaliber.
func _three_options() -> Array[AbilityUpgradeOption]:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	return (
		[
			FormerCardFixture.build_multi_shot(),
			FormerCardFixture.build_piercing(),
			abilities.get_upgrade("fireball_base_damage_boost"),
		]
		as Array[AbilityUpgradeOption]
	)


## Die erste Taste der Action, gedrückt oder losgelassen (wie die echte Tastatur: Pfeiltasten,
## Enter).
func _key_of(action: StringName, is_pressed: bool) -> InputEvent:
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEvent
	(event as InputEventKey).pressed = is_pressed
	return event


## Wie im Lauf ist der Baum pausiert: Das Overlay läuft nur dann und bekommt nur dann Tasten.
func _press(action: StringName) -> void:
	get_tree().paused = true
	get_viewport().push_input(_key_of(action, true))
	get_viewport().push_input(_key_of(action, false))
	get_tree().paused = false


func test_the_overlay_starts_hidden_and_runs_only_while_paused() -> void:
	var overlay := _build_overlay()

	assert_false(overlay.visible)
	assert_eq(overlay.process_mode, Node.PROCESS_MODE_WHEN_PAUSED)


func test_every_option_gets_a_card_with_name_strength_and_description_of_the_config() -> void:
	var overlay := _build_overlay()
	var options := _three_options()

	overlay.show_choices(options, 3)

	assert_true(overlay.visible)
	var cards := overlay.get_cards()
	assert_eq(cards.size(), 3)
	for card_index in cards.size():
		var option := options[card_index]
		var card := cards[card_index]
		assert_eq(card.get_option_id(), option.id)
		assert_eq((card.get_node("%NameLabel") as Label).text, option.label)
		assert_eq((card.get_node("%DescriptionLabel") as Label).text, option.description)
		assert_eq(
			(card.get_node("%StrengthLabel") as Label).text,
			option.effect.describe_strength(overlay.ui_config.strength_texts)
		)


func test_the_strength_shows_the_numbers_of_the_effect() -> void:
	var overlay := _build_overlay()

	overlay.show_choices(_three_options(), 2)

	var cards := overlay.get_cards()
	assert_eq((cards[0].get_node("%StrengthLabel") as Label).text, "+2 Feuerbälle (±30°)")
	assert_eq((cards[1].get_node("%StrengthLabel") as Label).text, "+1 Gegner durchschlagen")
	assert_eq((cards[2].get_node("%StrengthLabel") as Label).text, "+12 % erhöhter Schaden")


func test_the_title_and_the_prompt_with_the_reached_level() -> void:
	var overlay := _build_overlay()

	overlay.show_choices(_three_options(), 4)

	assert_eq((overlay.get_node("%TitleLabel") as Label).text, "LEVEL UP!")
	assert_eq(
		(overlay.get_node("%PromptLabel") as Label).text, "Level 4 erreicht. Wähle ein Upgrade:"
	)


func test_a_click_on_a_card_chooses_its_upgrade() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)
	watch_signals(overlay)

	overlay.get_cards()[1].get_button().pressed.emit()

	assert_signal_emitted_with_parameters(overlay, "upgrade_chosen", ["fireball_piercing"])


func test_the_first_card_has_the_focus() -> void:
	var overlay := _build_overlay()

	overlay.show_choices(_three_options(), 2)

	assert_true(overlay.get_cards()[0].get_button().has_focus())


func test_the_arrow_keys_move_the_focus_and_accept_chooses() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)
	watch_signals(overlay)

	_press(&"ui_right")
	_press(&"ui_right")
	_press(&"ui_left")
	assert_true(overlay.get_cards()[1].get_button().has_focus(), "rechts, rechts, links")
	_press(&"ui_accept")

	assert_signal_emitted_with_parameters(overlay, "upgrade_chosen", ["fireball_piercing"])


func test_the_focus_stays_in_the_row_of_cards() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)

	_press(&"ui_left")
	assert_true(overlay.get_cards()[0].get_button().has_focus(), "links an der ersten Karte")
	_press(&"ui_up")
	_press(&"ui_down")
	assert_true(overlay.get_cards()[0].get_button().has_focus(), "oben und unten")
	for step in 4:
		_press(&"ui_right")

	assert_true(overlay.get_cards()[2].get_button().has_focus(), "rechts an der letzten Karte")


func test_the_hint_names_the_keys_of_the_input_map() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)

	var hint := (overlay.get_node("%HintLabel") as Label).text

	assert_eq(hint, "←/→: wechseln · 1-3: direkt wählen · Enter: wählen · oder klicken")


func test_hiding_removes_the_cards() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)

	overlay.hide_choices()

	assert_false(overlay.visible)
	assert_eq(overlay.get_cards().size(), 0)


func test_a_new_offer_replaces_the_cards() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)
	var two_options := _three_options().slice(0, 2)

	overlay.show_choices(two_options, 3)

	assert_eq(overlay.get_cards().size(), 2)
	assert_true(overlay.get_cards()[0].get_button().has_focus())


func test_without_the_pause_the_cards_get_no_keys() -> void:
	# `PROCESS_MODE_WHEN_PAUSED`: Läuft der Lauf (Baum nicht pausiert), wählt Enter nichts.
	var overlay := _build_overlay()
	overlay.show_choices(_three_options(), 2)
	watch_signals(overlay)

	get_viewport().push_input(_key_of(&"ui_accept", true))
	get_viewport().push_input(_key_of(&"ui_accept", false))

	assert_signal_not_emitted(overlay, "upgrade_chosen")


func test_the_cards_stand_side_by_side_with_the_gap_of_the_config() -> void:
	var overlay := _build_overlay()

	overlay.show_choices(_three_options(), 3)

	var cards_row := overlay.get_node("%Cards") as HBoxContainer
	assert_eq(cards_row.get_theme_constant(&"separation"), overlay.ui_config.level_up_card_gap_px)
	assert_eq(cards_row.size_flags_vertical, Control.SIZE_EXPAND_FILL, "bis nach unten")


func test_a_card_shows_its_kind_with_text_and_color_of_the_config() -> void:
	var overlay := _build_overlay()
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	var options: Array[AbilityUpgradeOption] = [
		abilities.get_upgrade("fire_wave"),
		FormerCardFixture.build_piercing(),
		abilities.get_upgrade("glowing_power"),
	]

	overlay.show_choices(options, 3)

	var expected_kinds: Array[UpgradeKind.Kind] = [
		UpgradeKind.Kind.NEW_ABILITY, UpgradeKind.Kind.IMPROVEMENT, UpgradeKind.Kind.STAT_BOOST
	]
	var cards := overlay.get_cards()
	for card_index in cards.size():
		var kind := expected_kinds[card_index]
		assert_eq(cards[card_index].get_kind(), kind)
		assert_eq(
			(cards[card_index].get_node("%KindLabel") as Label).text,
			overlay.ui_config.get_kind_text(kind)
		)
		assert_eq(
			(cards[card_index].get_node("%StrengthLabel") as Label).get_theme_color(&"font_color"),
			overlay.ui_config.get_kind_color(kind)
		)


func test_a_card_shows_how_often_its_upgrade_can_still_be_chosen() -> void:
	var overlay := _build_overlay()
	var options := _three_options()
	# Durchschlag erlaubt 3 Wahlen (Config); zweimal gewählt bleibt die letzte.
	var pick_counts: Dictionary[String, int] = {"fireball_piercing": 2}

	overlay.show_choices(options, 3, pick_counts)

	var cards := overlay.get_cards()
	for card_index in cards.size():
		var expected := overlay.ui_config.get_picks_text(
			options[card_index], pick_counts.get(options[card_index].id, 0)
		)
		assert_eq((cards[card_index].get_node("%PicksLabel") as Label).text, expected)
	assert_eq((cards[1].get_node("%PicksLabel") as Label).text, overlay.ui_config.picks_last_text)
