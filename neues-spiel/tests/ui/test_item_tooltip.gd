extends GutTest

# Portiert aus ItemTooltip.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): der Inhalt
# des Infokastens am Zeiger, Name des Items (mit der Stufe, ab Stufe 1), darunter seine Werte als
# `ItemStatList`, oder "Keine Werte", wenn alle 0 sind. Position, Größe und Rand zum Fenster setzt
# Godot (`_make_custom_tooltip` am Item, siehe `GridItemView`); der Rahmen steht im Theme
# (`TooltipPanel`). Der Baustein kennt den `GameState` nicht: Er bekommt das Item, seine Werte
# (schon mit dem Upgrade-Bonus, `CharacterStats.compute_item_stats`) und die Stufe und rechnet
# nichts.
#
# Erwartete Werte (aus der Config, von Hand): iron_hat heißt "Kupferhut" und hat +5 Leben und +0,05
# Regeneration; auf Stufe 1 (+5 %) sind es +5,25 Leben und +0,0525 (gerundet +0,05) Regeneration.

const ItemTooltipScene = preload("res://src/ui/item_tooltip.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func _instantiate() -> ItemTooltip:
	return ItemTooltipScene.instantiate() as ItemTooltip


func _item(item_id: String) -> GridEquipmentItemDef:
	return _game_content.get_item(item_id) as GridEquipmentItemDef


func _show(tooltip: ItemTooltip, item_id: String, upgrade_level: int) -> void:
	tooltip.show_item(
		_item(item_id),
		CharacterStats.compute_item_stats(item_id, upgrade_level, _game_content),
		upgrade_level
	)


func _stat_lines(tooltip: ItemTooltip) -> Array[String]:
	var lines: Array[String] = []
	for stat_label in tooltip.get_node("%StatList").get_children():
		lines.append((stat_label as Label).text)
	return lines


func test_the_tooltip_shows_the_name_of_the_item() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 0)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Kupferhut")


func test_an_item_without_upgrade_has_no_level_mark() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 0)

	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)


func test_an_upgraded_item_shows_its_level() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 2)

	var upgrade_label := tooltip.get_node("%UpgradeLabel") as Label
	assert_true(upgrade_label.visible)
	assert_eq(upgrade_label.text, "+2")


func test_the_level_mark_has_the_badge_color_of_the_config() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	var config := load(CONFIG_PATH) as InventoryGridUiConfig

	_show(tooltip, "iron_hat", 1)

	var upgrade_label := tooltip.get_node("%UpgradeLabel") as Label
	assert_eq(upgrade_label.get_theme_color(&"font_color"), config.upgrade_badge_color)


func test_the_tooltip_lists_the_values_of_the_item() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 0)

	assert_eq(_stat_lines(tooltip), ["+5 Leben", "+0,05 Lebensregeneration/s"] as Array[String])


func test_the_values_include_the_upgrade_bonus() -> void:
	# Stufe 1 = +5 %: 5 * 1,05 = 5,25 und 0,05 * 1,05 = 0,0525 (gerundet 0,05).
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 1)

	assert_eq(_stat_lines(tooltip), ["+5,25 Leben", "+0,05 Lebensregeneration/s"] as Array[String])


func test_the_values_grow_with_the_level() -> void:
	# Stufe 3 = +30 %: 5 * 1,3 = 6,5.
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 3)

	assert_eq(_stat_lines(tooltip)[0], "+6,5 Leben")


func test_percent_values_are_shown_as_percent() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "warlock_ring", 0)

	assert_eq(
		_stat_lines(tooltip),
		(
			["+5 % Kritische Trefferchance", "+5 % Lebensraub", "+5 % Abklingzeitverringerung"]
			as Array[String]
		)
	)


func test_an_item_with_values_hides_the_no_values_text() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 0)

	assert_true((tooltip.get_node("%StatList") as Control).visible)
	assert_false((tooltip.get_node("%NoStatsLabel") as Control).visible)


func test_an_item_without_values_says_so() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	var no_values := StatBlock.new()

	tooltip.show_item(_item("iron_hat"), no_values, 0)

	assert_false((tooltip.get_node("%StatList") as Control).visible)
	var no_stats_label := tooltip.get_node("%NoStatsLabel") as Label
	assert_true(no_stats_label.visible)
	assert_eq(no_stats_label.text, "Keine Werte")


func test_showing_another_item_replaces_the_values() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	_show(tooltip, "iron_hat", 2)

	_show(tooltip, "warlock_ring", 0)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Warlock-Ring")
	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)
	assert_eq(_stat_lines(tooltip).size(), 3)


func test_the_icon_has_the_tooltip_size_of_the_config() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	var config := load(CONFIG_PATH) as InventoryGridUiConfig

	_show(tooltip, "iron_hat", 0)

	var icon := tooltip.get_node("%Icon") as ItemIcon
	assert_eq(
		icon.custom_minimum_size, Vector2(config.tooltip_icon_size_px, config.tooltip_icon_size_px)
	)


func test_the_item_may_be_shown_before_the_tooltip_enters_the_tree() -> void:
	# `_make_custom_tooltip` baut den Baustein und füllt ihn, bevor Godot ihn einhängt.
	var tooltip := _instantiate()
	_show(tooltip, "iron_hat", 2)

	add_child_autofree(tooltip)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Kupferhut")
	assert_eq((tooltip.get_node("%UpgradeLabel") as Label).text, "+2")
	assert_eq(_stat_lines(tooltip).size(), 2)


func test_before_an_item_is_shown_nothing_is_listed() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	assert_eq(_stat_lines(tooltip).size(), 0)
	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)


# PRD Inventar 3.2 (Phase A): mit `show_details` steht unter dem Namen "Kategorie · Größe" und unter
# den Werten die Beschreibung. Erwartete Werte von Hand: iron_hat "XX","XX" = 2x2, Ausrüstung;
# copper_ring "X" = 1x1, Schmuck.


func _show_with_details(tooltip: ItemTooltip, item_id: String, description: String) -> void:
	var item := _item(item_id)
	item.description = description
	tooltip.show_item(
		item, CharacterStats.compute_item_stats(item_id, 0, _game_content), 0, [], null, true
	)


func test_the_details_show_category_and_size() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "iron_hat", "")

	var category_label := tooltip.get_node("%CategoryLabel") as Label
	assert_true(category_label.visible)
	assert_eq(category_label.text, "Ausrüstung · 2×2")


func test_jewelry_is_called_jewelry() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "copper_ring", "")

	assert_eq((tooltip.get_node("%CategoryLabel") as Label).text, "Schmuck · 1×1")


func test_the_details_show_the_description_when_there_is_one() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "iron_hat", "Ein stabiler Hut.")

	var description_label := tooltip.get_node("%DescriptionLabel") as Label
	assert_true(description_label.visible)
	assert_eq(description_label.text, "Ein stabiler Hut.")


func test_an_empty_description_shows_no_line() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "iron_hat", "")

	assert_false((tooltip.get_node("%DescriptionLabel") as Label).visible)


func test_without_details_the_tooltip_is_as_before() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "iron_hat", 0)

	assert_false((tooltip.get_node("%CategoryLabel") as Label).visible)
	assert_false((tooltip.get_node("%DescriptionLabel") as Label).visible)
