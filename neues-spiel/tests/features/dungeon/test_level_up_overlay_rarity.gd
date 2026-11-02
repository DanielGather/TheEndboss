extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 12.1): Die Karten zeigen die Seltenheit (Rahmen, Beschriftung),
# die Stufe ("NEU", "Stufe 2 → 3"), legendäre Karten und Verschmelzungen glänzen und fliegen ein,
# kurz nach dem Erscheinen sind die Karten gesperrt, und die Zifferntasten wählen direkt.

const OverlayScene = preload("res://src/features/dungeon/ui/level_up_overlay.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _ui_config: DungeonUiConfig


func before_each() -> void:
	_ui_config = (
		(load("res://src/config/dungeon/dungeon_ui_config.tres") as DungeonUiConfig).duplicate()
	)


func after_each() -> void:
	get_tree().paused = false


func _build_overlay() -> LevelUpOverlay:
	var overlay := OverlayScene.instantiate() as LevelUpOverlay
	overlay.ui_config = _ui_config
	add_child_autofree(overlay)
	return overlay


func _option(option_id: String, rarity: UpgradeRarity.Rarity) -> AbilityUpgradeOption:
	var option := UpgradeRollFixture.option(option_id, rarity)
	option.label = "Name %s" % option_id
	return option


func _three_rarities() -> Array[AbilityUpgradeOption]:
	return [
		_option("legendary", UpgradeRarity.Rarity.LEGENDARY),
		_option("rare", UpgradeRarity.Rarity.RARE),
		_option("common", UpgradeRarity.Rarity.COMMON),
	]


func _label_of(card: LevelUpCard, node_name: String) -> Label:
	return card.get_node("%" + node_name) as Label


func _press_number(action: StringName) -> void:
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	get_viewport().push_input(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	get_viewport().push_input(release)


# Seltenheit und Stufe


func test_every_card_names_its_rarity_in_the_text_of_the_config() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()

	overlay.show_choices(_three_rarities(), 5)

	var cards := overlay.get_cards()
	assert_eq(_label_of(cards[0], "RarityLabel").text, "LEGENDÄR")
	assert_eq(_label_of(cards[1], "RarityLabel").text, "SELTEN")
	assert_eq(_label_of(cards[2], "RarityLabel").text, "NORMAL")


func test_the_rarity_label_has_the_color_of_the_pool() -> void:
	var overlay := _build_overlay()
	overlay.show_choices(_three_rarities(), 5)

	var cards := overlay.get_cards()

	for card_index in cards.size():
		var label := _label_of(cards[card_index], "RarityLabel")
		var expected := overlay.upgrade_pool.get_color(cards[card_index].get_rarity())
		assert_eq(label.get_theme_color(&"font_color"), expected, str(card_index))


func test_a_new_upgrade_says_new_and_a_chosen_one_names_the_next_stage() -> void:
	var overlay := _build_overlay()
	var options: Array[AbilityUpgradeOption] = [
		_option("fresh", UpgradeRarity.Rarity.COMMON), _option("again", UpgradeRarity.Rarity.COMMON)
	]

	overlay.show_choices(options, 3, {"again": 2} as Dictionary[String, int])

	var cards := overlay.get_cards()
	assert_eq(_label_of(cards[0], "StageLabel").text, "NEU")
	assert_eq(_label_of(cards[1], "StageLabel").text, "Stufe 2 → 3")


func test_the_card_shows_the_strength_of_the_next_stage() -> void:
	var overlay := _build_overlay()
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	var options: Array[AbilityUpgradeOption] = [abilities.get_upgrade("multi_shot")]

	overlay.show_choices(options, 4, {"multi_shot": 1} as Dictionary[String, int])

	assert_eq(_label_of(overlay.get_cards()[0], "StrengthLabel").text, "+2 Feuerbälle (±60°)")


# Glanz und Einflug


func test_only_legendary_cards_and_fusions_shimmer() -> void:
	var overlay := _build_overlay()
	var options := _three_rarities()
	options.append(_option("fusion", UpgradeRarity.Rarity.FUSION))

	overlay.show_choices(options, 5)

	var visible_shimmer: Array[bool] = []
	for card in overlay.get_cards():
		visible_shimmer.append((card.get_node("%Shimmer") as ColorRect).visible)
	assert_eq(visible_shimmer, [true, false, false, true] as Array[bool])


func test_the_shimmer_uses_the_values_of_the_config() -> void:
	_ui_config.shimmer_width = 0.4
	_ui_config.shimmer_period_ms = 3000.0
	_ui_config.shimmer_strength = 0.2
	var overlay := _build_overlay()

	overlay.show_choices(_three_rarities(), 5)

	var material := (
		(overlay.get_cards()[0].get_node("%Shimmer") as ColorRect).material as ShaderMaterial
	)
	assert_eq(material.get_shader_parameter(&"band_width"), 0.4)
	assert_eq(material.get_shader_parameter(&"period_s"), 3.0)
	assert_eq(material.get_shader_parameter(&"strength"), 0.2)


func test_a_legendary_card_flies_in_and_a_common_one_does_not() -> void:
	var overlay := _build_overlay()

	overlay.show_choices(_three_rarities(), 5)

	var cards := overlay.get_cards()
	assert_eq(cards[0].modulate.a, 0.0, "beginnt durchsichtig")
	assert_lt(cards[0].scale.x, 1.0, "und kleiner")
	assert_eq(cards[2].modulate.a, 1.0)
	assert_eq(cards[2].scale, Vector2.ONE)


func test_without_an_entry_duration_the_legendary_card_is_there_at_once() -> void:
	_ui_config.card_entry_duration_ms = 0.0
	var overlay := _build_overlay()

	overlay.show_choices(_three_rarities(), 5)

	assert_eq(overlay.get_cards()[0].modulate.a, 1.0)


# Sperre gegen versehentliche Klicks


func test_the_cards_are_locked_right_after_appearing_and_free_after_the_time() -> void:
	_ui_config.level_up_input_lock_ms = 300.0
	var overlay := _build_overlay()
	overlay.show_choices(_three_rarities(), 5)

	assert_eq(overlay.get_lock_remaining_ms(), 300.0)
	assert_true(overlay.get_cards()[0].get_button().disabled)

	overlay.advance(299.0)
	assert_true(overlay.get_cards()[0].get_button().disabled)
	overlay.advance(1.0)

	assert_false(overlay.get_cards()[0].get_button().disabled)
	assert_true(overlay.get_cards()[0].get_button().has_focus(), "die erste Karte hat den Fokus")


func test_a_click_during_the_lock_chooses_nothing() -> void:
	_ui_config.level_up_input_lock_ms = 300.0
	var overlay := _build_overlay()
	overlay.show_choices(_three_rarities(), 5)
	watch_signals(overlay)

	overlay.get_cards()[0].get_button().pressed.emit()
	_press_number(&"level_up_choice_1")

	assert_signal_not_emitted(overlay, "upgrade_chosen")


func test_without_a_lock_the_cards_react_at_once() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()

	overlay.show_choices(_three_rarities(), 5)

	assert_eq(overlay.get_lock_remaining_ms(), 0.0)
	assert_false(overlay.get_cards()[0].get_button().disabled)


# Zifferntasten


func test_the_number_keys_choose_the_card_with_that_number() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()
	overlay.show_choices(_three_rarities(), 5)
	watch_signals(overlay)

	get_tree().paused = true
	_press_number(&"level_up_choice_2")
	_press_number(&"level_up_choice_3")
	get_tree().paused = false

	assert_signal_emit_count(overlay, "upgrade_chosen", 2)
	assert_eq(get_signal_parameters(overlay, "upgrade_chosen", 0), ["rare"])
	assert_eq(get_signal_parameters(overlay, "upgrade_chosen", 1), ["common"])


func test_a_number_without_a_card_chooses_nothing() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()
	var options: Array[AbilityUpgradeOption] = [_option("only", UpgradeRarity.Rarity.COMMON)]
	overlay.show_choices(options, 5)
	watch_signals(overlay)

	get_tree().paused = true
	_press_number(&"level_up_choice_2")
	get_tree().paused = false

	assert_signal_not_emitted(overlay, "upgrade_chosen")


# Sound


func test_a_legendary_card_plays_the_sound_of_the_pool_if_there_is_one() -> void:
	var overlay := _build_overlay()
	overlay.upgrade_pool = overlay.upgrade_pool.duplicate() as UpgradePoolConfig
	overlay.upgrade_pool.legendary_sound = AudioStreamGenerator.new()

	overlay.show_choices(_three_rarities(), 5)

	var player := overlay.get_node("%LegendarySoundPlayer") as AudioStreamPlayer
	assert_eq(player.stream, overlay.upgrade_pool.legendary_sound)


func test_without_a_sound_or_without_a_legendary_card_nothing_is_played() -> void:
	var overlay := _build_overlay()
	overlay.upgrade_pool = overlay.upgrade_pool.duplicate() as UpgradePoolConfig
	overlay.upgrade_pool.legendary_sound = AudioStreamGenerator.new()
	var commons: Array[AbilityUpgradeOption] = [_option("c", UpgradeRarity.Rarity.COMMON)]

	overlay.show_choices(commons, 5)

	assert_null((overlay.get_node("%LegendarySoundPlayer") as AudioStreamPlayer).stream)


# Config


func test_the_texts_of_the_config_are_found_by_rarity_and_stage() -> void:
	assert_eq(_ui_config.get_rarity_text(UpgradeRarity.Rarity.FUSION), "VERSCHMELZUNG")
	assert_eq(_ui_config.get_stage_text(0), "NEU")
	assert_eq(_ui_config.get_stage_text(4), "Stufe 4 → 5")


func test_invalid_values_of_the_new_group_are_rejected() -> void:
	_ui_config.level_up_input_lock_ms = -1.0
	_ui_config.shimmer_period_ms = 0.0
	_ui_config.stage_format = "Stufe {current}"

	var problems := " ".join(_ui_config.validate())

	assert_string_contains(problems, "level_up_input_lock_ms")
	assert_string_contains(problems, "shimmer_period_ms")
	assert_string_contains(problems, "stage_format")


func test_the_number_keys_exist_in_the_input_map() -> void:
	for number in range(1, 7):
		assert_true(InputMap.has_action(StringName("level_up_choice_%d" % number)), str(number))
