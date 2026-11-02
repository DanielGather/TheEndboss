extends GutTest

# Neu (PRD_Dungeon_Skalierung 14.1 und 14.2): Dungeon-Karten (frei, gesperrt mit Hinweis, höchste
# Stufe), Stufenwahl mit Grenzen und Direkteingabe, Stärke, Empfehlung und Bewertung als Wort und
# in der Farbe.

const StartScreenScene = preload("res://src/features/dungeon/ui/dungeon_start_screen.tscn")

var _screen: DungeonStartScreen
var _config: DungeonUiConfig
var _crypt: DungeonDef
var _tower: DungeonDef


func before_each() -> void:
	_screen = StartScreenScene.instantiate() as DungeonStartScreen
	add_child_autofree(_screen)
	_config = _screen.ui_config
	_crypt = DungeonConfigFixture.build_dungeon("crypt")
	_crypt.display_name = "Krypta"
	_tower = DungeonConfigFixture.build_dungeon("tower")
	_tower.display_name = "Turm"
	_tower.unlock_requirement = DungeonUnlockRequirement.new()
	_tower.unlock_requirement.dungeon_id = "crypt"
	_tower.unlock_requirement.tier = 5


func _choices(progress: Dictionary[String, DungeonProgressEntry]) -> Array[DungeonChoice]:
	var dungeons: Array[DungeonDef] = [_crypt, _tower]
	var choices: Array[DungeonChoice] = []
	for dungeon in dungeons:
		choices.append(DungeonChoice.create(dungeon, progress, dungeons))
	return choices


func _assessment(rating: RecommendedPower.Rating) -> TierAssessment:
	var assessment := TierAssessment.new()
	assessment.player = PlayerPowerResult.create(120.0, 40.0, 360.0)
	assessment.recommended_power = 100.0
	assessment.rating = rating
	return assessment


func test_each_dungeon_is_a_card_with_its_name() -> void:
	_screen.show_dungeons(_choices({}), _crypt)

	var cards := _screen.get_dungeon_cards()

	assert_eq(cards.size(), 2)
	assert_string_contains(cards[0].text, "Krypta")
	assert_string_contains(cards[1].text, "Turm")


func test_a_card_shows_the_highest_cleared_tier_or_that_there_is_none() -> void:
	_screen.show_dungeons(_choices({}), _crypt)
	assert_string_contains(_screen.get_dungeon_cards()[0].text, "Noch keine Stufe geschafft")

	var progress: Dictionary[String, DungeonProgressEntry] = {
		"crypt": DungeonProgressEntry.create(7, 7)
	}
	_screen.show_dungeons(_choices(progress), _crypt)
	assert_string_contains(_screen.get_dungeon_cards()[0].text, "Höchste Stufe: 7")


func test_a_locked_dungeon_says_in_words_what_is_missing_and_cannot_be_chosen() -> void:
	_screen.show_dungeons(_choices({}), _crypt)

	var tower_card := _screen.get_dungeon_cards()[1]

	assert_true(tower_card.disabled)
	assert_string_contains(tower_card.text, "Gesperrt – freischalten: Krypta Stufe 5")
	assert_false(_screen.get_dungeon_cards()[0].disabled)


func test_a_dungeon_becomes_free_when_its_requirement_is_cleared() -> void:
	var progress: Dictionary[String, DungeonProgressEntry] = {
		"crypt": DungeonProgressEntry.create(5, 5)
	}
	_screen.show_dungeons(_choices(progress), _crypt)

	assert_false(_screen.get_dungeon_cards()[1].disabled)


func test_the_selected_dungeon_is_pressed() -> void:
	_screen.show_dungeons(_choices({}), _crypt)

	assert_true(_screen.get_dungeon_cards()[0].button_pressed)
	assert_false(_screen.get_dungeon_cards()[1].button_pressed)


func test_choosing_a_card_asks_for_that_dungeon_with_the_current_tier() -> void:
	var progress: Dictionary[String, DungeonProgressEntry] = {
		"crypt": DungeonProgressEntry.create(5, 5)
	}
	_screen.show_dungeons(_choices(progress), _crypt)
	_screen.show_tier_range(1, 6, 3)
	watch_signals(_screen)

	_screen.get_dungeon_cards()[1].pressed.emit()

	assert_signal_emitted_with_parameters(_screen, "selection_changed", [_tower, 3])


func test_the_tier_range_limits_the_buttons_and_the_input() -> void:
	_screen.show_dungeons(_choices({}), _crypt)
	var spin_box := _screen.get_node("%TierSpinBox") as SpinBox
	var minus := _screen.get_node("%TierMinusButton") as Button
	var plus := _screen.get_node("%TierPlusButton") as Button

	_screen.show_tier_range(1, 4, 1)
	assert_true(minus.disabled, "unten am Anfang")
	assert_false(plus.disabled)
	assert_eq(spin_box.max_value, 4.0)

	_screen.show_tier_range(1, 4, 4)
	assert_false(minus.disabled)
	assert_true(plus.disabled, "oben am Ende")


func test_the_buttons_change_the_tier_by_one_and_ask_for_it() -> void:
	_screen.show_dungeons(_choices({}), _crypt)
	_screen.show_tier_range(1, 4, 2)
	watch_signals(_screen)

	(_screen.get_node("%TierPlusButton") as Button).pressed.emit()
	assert_signal_emitted_with_parameters(_screen, "selection_changed", [_crypt, 3])
	(_screen.get_node("%TierMinusButton") as Button).pressed.emit()

	assert_eq(_screen.get_selected_tier(), 2)


func test_typing_a_tier_asks_for_it_and_showing_a_range_does_not() -> void:
	_screen.show_dungeons(_choices({}), _crypt)
	watch_signals(_screen)

	_screen.show_tier_range(1, 9, 5)
	assert_signal_not_emitted(_screen, "selection_changed")

	(_screen.get_node("%TierSpinBox") as SpinBox).value = 7.0
	assert_signal_emitted_with_parameters(_screen, "selection_changed", [_crypt, 7])


func test_the_hint_names_the_highest_free_tier_and_is_hidden_when_all_are_free() -> void:
	_screen.show_tier_range(1, 4, 1)
	var hint := _screen.get_node("%TierHintLabel") as Label
	assert_true(hint.visible)
	assert_eq(hint.text, "Wählbar bis Stufe 4")

	_screen.show_tier_range(1, DungeonProgress.UNLIMITED_TIER, 1)
	assert_false(hint.visible)


func test_power_recommendation_and_rating_are_shown_with_numbers() -> void:
	_screen.show_assessment(_assessment(RecommendedPower.Rating.FAIR))

	assert_eq((_screen.get_node("%PlayerPowerLabel") as Label).text, "Deine Stärke: 120")
	assert_eq((_screen.get_node("%RecommendedPowerLabel") as Label).text, "Empfohlen: 100")
	assert_eq(_screen.get_rating_text(), "Bewertung: Angemessen")


func test_the_power_tooltip_explains_dps_and_ehp() -> void:
	_screen.show_assessment(_assessment(RecommendedPower.Rating.FAIR))

	var tooltip := (_screen.get_node("%PlayerPowerLabel") as Label).tooltip_text

	assert_string_contains(tooltip, "Schaden pro Sekunde: 40")
	assert_string_contains(tooltip, "Effektive Lebenspunkte: 360")


func test_every_rating_has_its_own_word_and_its_own_color() -> void:
	var seen_words: Array[String] = []
	var seen_colors: Array[Color] = []
	for rating: RecommendedPower.Rating in RecommendedPower.Rating.values():
		_screen.show_assessment(_assessment(rating))
		var label := _screen.get_node("%RatingLabel") as Label

		assert_string_contains(label.text, _config.get_rating_text(rating))
		assert_eq(label.get_theme_color(&"font_color"), _config.get_rating_color(rating))
		seen_words.append(_config.get_rating_text(rating))
		seen_colors.append(_config.get_rating_color(rating))

	assert_eq(seen_words, ["Sehr schwer", "Schwer", "Angemessen", "Leicht"] as Array[String])
	for color_index in seen_colors.size():
		assert_eq(seen_colors.count(seen_colors[color_index]), 1, "vier verschiedene Farben")


func test_the_ui_config_is_valid() -> void:
	assert_eq(_config.validate(), [] as Array[String])
