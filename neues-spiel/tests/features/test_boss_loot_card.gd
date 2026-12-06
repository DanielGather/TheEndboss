extends GutTest

# Portiert aus BossLootChoice.tsx (TheIdle), ohne TS-Test für die einzelne Karte: Eine angebotene
# Beute ist dort eine Karte mit Symbol, Name, Ausrüstungsart ("Kopf", "Ring"), den Werten als
# `ItemStatList` und einem Knopf "Auswählen". Hier ist die Karte eine eigene Szene (`BossLootCard`),
# die Auswahl (`BossLootChoice`) setzt sie zusammen. Die Karte kennt weder `GameState` noch das
# Angebot: Sie zeigt das Item, das sie bekommt, und meldet den Klick mit `chosen(item_id)`.
#
# Erwartete Werte (von Hand aus `gear_affix_config.tres`): Boss-Beute hat keine festen Werte mehr,
# die Karte zeigt die gewürfelten Charakterwerte des Stücks. Warlock-Ring (Art Ring) mit
# `_ring_values`: Grundwert Krit-Chance T4, Wurf 0 = 0,024 * 1,5 = 3,6 %; Lebensraub T4 = 2,4 %;
# Abklingzeitverringerung T4 = 2,4 %. Warlock-Helm (Art Kopf) mit `SaveFixture.hat_values`: 9 Leben,
# 0,04 Lebensregeneration.

const BossLootCardScene = preload("res://src/features/boss_arena/boss_loot_card.tscn")

var game_content: GameContent
var ui_config: BossEncounterUiConfig


func before_all() -> void:
	game_content = SaveFixture.load_content()
	ui_config = load("res://src/config/boss_encounter_ui_config.tres") as BossEncounterUiConfig


func _item(item_id: String) -> GridEquipmentItemDef:
	return game_content.get_item(item_id) as GridEquipmentItemDef


func _card() -> BossLootCard:
	return add_child_autofree(BossLootCardScene.instantiate()) as BossLootCard


func _ring_values() -> ItemAffixes:
	return (
		SaveFixture
		. rolled_piece(
			&"crit_chance",
			4,
			0.0,
			[
				SaveFixture.rolled(&"lifesteal", 4, 0.0),
				SaveFixture.rolled(&"cooldown_reduction", 4, 0.0),
			]
		)
	)


func _show_ring(card: BossLootCard) -> void:
	card.show_item(
		_item("warlock_ring"), true, ItemQuality.Tier.NORMAL, game_content, _ring_values()
	)


func _show_helm(card: BossLootCard) -> void:
	card.show_item(
		_item("warlock_helm"), true, ItemQuality.Tier.NORMAL, game_content, SaveFixture.hat_values()
	)


func _label_text(card: BossLootCard, node_name: String) -> String:
	return (card.get_node("%" + node_name) as Label).text


func _stat_texts(card: BossLootCard) -> Array[String]:
	var texts: Array[String] = []
	for entry in card.get_node("%StatList").get_children():
		texts.append((entry as Label).text)
	return texts


func test_it_shows_the_name_and_the_equipment_slot() -> void:
	var card := _card()

	card.show_item(_item("warlock_helm"), true)

	assert_eq(_label_text(card, "NameLabel"), "Warlock-Helm")
	assert_eq(_label_text(card, "SlotLabel"), "Kopf")


func test_it_shows_the_stats_of_the_item() -> void:
	var card := _card()

	_show_ring(card)

	assert_eq(_label_text(card, "SlotLabel"), "Ring")
	assert_eq(
		_stat_texts(card),
		(
			[
				"+3,6 % Kritische Trefferchance",
				"+2,4 % Lebensraub",
				"+2,4 % Abklingzeitverringerung",
			]
			as Array[String]
		)
	)


func test_the_stats_include_the_quality() -> void:
	# Meisterwerk x 1,2: 3,6 % * 1,2 = 4,32 % (angezeigt 4,3 %), 2,4 % * 1,2 = 2,88 % (2,9 %).
	var card := _card()

	card.show_item(
		_item("warlock_ring"), true, ItemQuality.Tier.MASTERWORK, game_content, _ring_values()
	)

	assert_eq(
		_stat_texts(card),
		(
			[
				"+4,3 % Kritische Trefferchance",
				"+2,9 % Lebensraub",
				"+2,9 % Abklingzeitverringerung",
			]
			as Array[String]
		)
	)


func test_a_piece_without_rolled_values_shows_no_stats() -> void:
	var card := _card()

	card.show_item(_item("warlock_ring"), true)

	assert_eq(_stat_texts(card), [] as Array[String])


func test_the_button_has_the_text_of_the_config() -> void:
	var card := _card()

	card.show_item(_item("warlock_ring"), true)

	assert_eq((card.get_node("%ChooseButton") as Button).text, ui_config.choose_button)


func test_the_icon_has_the_size_of_the_config() -> void:
	var card := _card()

	card.show_item(_item("warlock_ring"), true)

	var icon := card.get_node("%Icon") as ItemIcon
	var icon_size := float(ui_config.loot_icon_size_px)
	assert_eq(icon.custom_minimum_size, Vector2(icon_size, icon_size))


func test_pressing_the_button_reports_the_item() -> void:
	var card := _card()
	card.show_item(_item("warlock_ring"), true)
	watch_signals(card)

	(card.get_node("%ChooseButton") as Button).pressed.emit()

	assert_signal_emit_count(card, "chosen", 1)
	assert_signal_emitted_with_parameters(card, "chosen", ["warlock_ring"])


func test_a_card_that_is_not_enabled_has_a_disabled_button() -> void:
	var card := _card()

	card.show_item(_item("warlock_ring"), false)
	assert_true((card.get_node("%ChooseButton") as Button).disabled)

	card.show_item(_item("warlock_ring"), true)
	assert_false((card.get_node("%ChooseButton") as Button).disabled)


func test_showing_another_item_replaces_everything_of_the_first() -> void:
	var card := _card()
	_show_ring(card)

	_show_helm(card)

	assert_eq(_label_text(card, "NameLabel"), "Warlock-Helm")
	assert_eq(_label_text(card, "SlotLabel"), "Kopf")
	# Helm: 9 Leben, 0,04 Lebensregeneration; nichts mehr vom Ring.
	assert_eq(_stat_texts(card), ["+9 Leben", "+0,04 Lebensregeneration/s"] as Array[String])


func test_the_button_reports_the_item_that_is_shown_now() -> void:
	var card := _card()
	card.show_item(_item("warlock_ring"), true)
	card.show_item(_item("warlock_helm"), true)
	watch_signals(card)

	(card.get_node("%ChooseButton") as Button).pressed.emit()

	assert_signal_emitted_with_parameters(card, "chosen", ["warlock_helm"])


func test_a_card_that_was_never_filled_does_not_report_anything() -> void:
	var card := _card()
	watch_signals(card)

	(card.get_node("%ChooseButton") as Button).pressed.emit()

	assert_signal_not_emitted(card, "chosen")


func test_a_better_quality_shows_the_name_with_the_tier_and_the_raised_values() -> void:
	# PRD Balancing-Leiter 7.3: Ab Boss-Stufe 3 kommt die Beute in "Gut" (+5 % auf alle Werte).
	var card := _card()

	card.show_item(_item("warlock_ring"), true, ItemQuality.Tier.GOOD, game_content)

	assert_eq(_label_text(card, "NameLabel"), "%s (Gut)" % _item("warlock_ring").display_name)
	assert_true((card.get_node("%NameLabel") as Label).has_theme_color_override(&"font_color"))
	card.show_item(_item("warlock_ring"), true)
	assert_eq(_label_text(card, "NameLabel"), _item("warlock_ring").display_name)
	assert_false((card.get_node("%NameLabel") as Label).has_theme_color_override(&"font_color"))
