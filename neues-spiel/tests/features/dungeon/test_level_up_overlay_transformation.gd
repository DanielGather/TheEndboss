extends GutTest

# Neu (PRD Fähigkeiten-Wandlung 7.1): Das Wandlungs-Angebot im Level-up-Overlay: Ablehnen statt
# Neu würfeln (mit Bestätigung), Aufforderung mit dem Namen der Fähigkeit, Hinweis auf der Karte.

const OverlayScene = preload("res://src/features/dungeon/ui/level_up_overlay.tscn")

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


func _label_of(card: LevelUpCard, node_name: String) -> Label:
	return card.get_node("%" + node_name) as Label


func _three_rarities() -> Array[AbilityUpgradeOption]:
	return [
		UpgradeRollFixture.option("legendary", UpgradeRarity.Rarity.LEGENDARY),
		UpgradeRollFixture.option("rare", UpgradeRarity.Rarity.RARE),
		UpgradeRollFixture.option("common", UpgradeRarity.Rarity.COMMON),
	]


func _offer_state(options: Array[AbilityUpgradeOption]) -> RunLeveling:
	var leveling := RunLeveling.new()
	leveling.get_upgrades().configure(options, UpgradeRollFixture.tags_of_the_abilities())
	return leveling


func _offer() -> Array[AbilityUpgradeOption]:
	var base := UpgradeRollFixture.option("wave", UpgradeRarity.Rarity.COMMON, 5)
	base.label = "Feuerwelle"
	var partner := UpgradeRollFixture.option("cloak", UpgradeRarity.Rarity.COMMON, 5)
	var storm := UpgradeRollFixture.fusion("storm", PackedStringArray(["wave", "cloak"]))
	storm.label = "Feuersturm"
	return [
		base,
		partner,
		storm,
		UpgradeRollFixture.transformation("wave_t0", "wave"),
		UpgradeRollFixture.transformation("wave_t1", "wave"),
	]


func test_an_offer_shows_decline_instead_of_reroll_and_names_the_ability() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()
	var all_options := _offer()
	var cards: Array[AbilityUpgradeOption] = [all_options[3], all_options[4]]

	overlay.show_run_choices(cards, _offer_state(all_options), true, all_options)

	assert_true(overlay.is_decline_shown())
	assert_false((overlay.get_node("%RerollButton") as Button).visible)
	assert_string_contains((overlay.get_node("%PromptLabel") as Label).text, "Feuerwelle")
	assert_eq(_label_of(overlay.get_cards()[0], "RarityLabel").text, "WANDLUNG")


func test_a_transformation_card_warns_about_the_fusion_it_ends() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()
	var all_options := _offer()

	overlay.show_run_choices(
		[all_options[3]] as Array[AbilityUpgradeOption],
		_offer_state(all_options),
		true,
		all_options
	)

	assert_eq(overlay.get_cards()[0].get_note(), "Feuersturm ist danach nicht mehr möglich.")


func test_decline_needs_a_second_press_within_the_confirm_time() -> void:
	_ui_config.level_up_input_lock_ms = 0.0
	var overlay := _build_overlay()
	var all_options := _offer()
	overlay.show_run_choices(
		[all_options[3]] as Array[AbilityUpgradeOption],
		_offer_state(all_options),
		true,
		all_options
	)
	watch_signals(overlay)
	var button := overlay.get_node("%DeclineButton") as Button

	button.pressed.emit()
	assert_true(overlay.is_decline_armed())
	assert_signal_not_emitted(overlay, "decline_requested")
	overlay.advance(_ui_config.decline_confirm_ms + 1.0)
	assert_false(overlay.is_decline_armed(), "die Bestätigung läuft ab")
	button.pressed.emit()
	button.pressed.emit()

	assert_signal_emit_count(overlay, "decline_requested", 1)


func test_a_normal_level_up_has_no_decline_button() -> void:
	var overlay := _build_overlay()
	var options := _three_rarities()

	overlay.show_run_choices(options, _offer_state(options), true, options)

	assert_false(overlay.is_decline_shown())
