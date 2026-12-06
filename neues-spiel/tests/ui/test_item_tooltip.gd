extends GutTest

# Portiert aus ItemTooltip.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): der Inhalt
# des Infokastens am Zeiger, Name des Items (mit der Stufe, ab Stufe 1), darunter seine Werte als
# `ItemStatList`, oder "Keine Werte", wenn alle 0 sind. Position, Größe und Rand zum Fenster setzt
# Godot (`_make_custom_tooltip` am Item, siehe `GridItemView`); der Rahmen steht im Theme
# (`TooltipPanel`). Der Baustein kennt den `GameState` nicht: Er bekommt das Item, seine Werte
# (schon mit dem Upgrade-Bonus, `CharacterStats.compute_item_stats`) und die Stufe und rechnet
# nichts.
#
# Erwartete Werte (aus der Config, von Hand): gear_head heißt "Helm". Helm und Warlock-Helm der
# Tests würfeln +9 Leben und +0,04 Regeneration (`SaveFixture.hat_values`); der Warlock-Helm hat
# Upgrade-Schritte mit je +5 %: auf Stufe 1 sind es +9,45 Leben und +0,042 (gerundet +0,04)
# Regeneration. Der Warlock-Ring der Tests würfelt den Grundwert Krit-Chance T4 (0,024 * 1,5 =
# 3,6 %) und den Affix Abklingzeitverringerung T4 (2,4 %), beide mit Wurf 0.

const ItemTooltipScene = preload("res://src/ui/item_tooltip.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func _instantiate() -> ItemTooltip:
	return ItemTooltipScene.instantiate() as ItemTooltip


func _item(item_id: String) -> GridEquipmentItemDef:
	return _game_content.get_item(item_id) as GridEquipmentItemDef


## Die gewürfelten Werte des Stücks der Tests (siehe oben).
func _values_of(item_id: String) -> ItemAffixes:
	if item_id == "warlock_ring":
		return SaveFixture.rolled_piece(
			&"crit_chance", 4, 0.0, [SaveFixture.rolled(&"cooldown_reduction", 4, 0.0)]
		)
	return SaveFixture.hat_values()


func _item_stats(item_id: String, upgrade_level: int) -> StatBlock:
	return CharacterStats.compute_item_stats(
		item_id, upgrade_level, _game_content, null, 1.0, null, _values_of(item_id)
	)


func _show(tooltip: ItemTooltip, item_id: String, upgrade_level: int) -> void:
	tooltip.show_item(_item(item_id), _item_stats(item_id, upgrade_level), upgrade_level)


func _stat_lines(tooltip: ItemTooltip) -> Array[String]:
	var lines: Array[String] = []
	for stat_label in tooltip.get_node("%StatList").get_children():
		lines.append((stat_label as Label).text)
	return lines


func test_the_tooltip_shows_the_name_of_the_item() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "gear_head", 0)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Helm")


func test_an_item_without_upgrade_has_no_level_mark() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "gear_head", 0)

	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)


func test_an_upgraded_item_shows_its_level() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "gear_head", 2)

	var upgrade_label := tooltip.get_node("%UpgradeLabel") as Label
	assert_true(upgrade_label.visible)
	assert_eq(upgrade_label.text, "+2")


func test_the_level_mark_has_the_badge_color_of_the_config() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	var config := load(CONFIG_PATH) as InventoryGridUiConfig

	_show(tooltip, "gear_head", 1)

	var upgrade_label := tooltip.get_node("%UpgradeLabel") as Label
	assert_eq(upgrade_label.get_theme_color(&"font_color"), config.upgrade_badge_color)


func test_the_tooltip_lists_the_values_of_the_item() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "gear_head", 0)

	assert_eq(_stat_lines(tooltip), ["+9 Leben", "+0,04 Lebensregeneration/s"] as Array[String])


func test_the_values_include_the_upgrade_bonus() -> void:
	# Stufe 1 = +5 %: 9 * 1,05 = 9,45 und 0,04 * 1,05 = 0,042 (gerundet 0,04).
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "warlock_helm", 1)

	assert_eq(_stat_lines(tooltip), ["+9,45 Leben", "+0,04 Lebensregeneration/s"] as Array[String])


func test_the_values_grow_with_the_level() -> void:
	# Stufe 3 = +15 %: 9 * 1,15 = 10,35.
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "warlock_helm", 3)

	assert_eq(_stat_lines(tooltip)[0], "+10,35 Leben")


func test_percent_values_are_shown_as_percent() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "warlock_ring", 0)

	assert_eq(
		_stat_lines(tooltip),
		["+3,6 % Kritische Trefferchance", "+2,4 % Abklingzeitverringerung"] as Array[String]
	)


func test_an_item_with_values_hides_the_no_values_text() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "gear_head", 0)

	assert_true((tooltip.get_node("%StatList") as Control).visible)
	assert_false((tooltip.get_node("%NoStatsLabel") as Control).visible)


func test_an_item_without_values_says_so() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	var no_values := StatBlock.new()

	tooltip.show_item(_item("gear_head"), no_values, 0)

	assert_false((tooltip.get_node("%StatList") as Control).visible)
	var no_stats_label := tooltip.get_node("%NoStatsLabel") as Label
	assert_true(no_stats_label.visible)
	assert_eq(no_stats_label.text, "Keine Werte")


func test_showing_another_item_replaces_the_values() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	_show(tooltip, "warlock_helm", 2)

	_show(tooltip, "warlock_ring", 0)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Warlock-Ring")
	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)
	assert_eq(
		_stat_lines(tooltip),
		["+3,6 % Kritische Trefferchance", "+2,4 % Abklingzeitverringerung"] as Array[String]
	)


func test_the_icon_has_the_tooltip_size_of_the_config() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip
	var config := load(CONFIG_PATH) as InventoryGridUiConfig

	_show(tooltip, "gear_head", 0)

	var icon := tooltip.get_node("%Icon") as ItemIcon
	assert_eq(
		icon.custom_minimum_size, Vector2(config.tooltip_icon_size_px, config.tooltip_icon_size_px)
	)


func test_the_item_may_be_shown_before_the_tooltip_enters_the_tree() -> void:
	# `_make_custom_tooltip` baut den Baustein und füllt ihn, bevor Godot ihn einhängt.
	var tooltip := _instantiate()
	_show(tooltip, "warlock_helm", 2)

	add_child_autofree(tooltip)

	assert_eq((tooltip.get_node("%NameLabel") as Label).text, "Warlock-Helm")
	assert_eq((tooltip.get_node("%UpgradeLabel") as Label).text, "+2")
	assert_eq(_stat_lines(tooltip).size(), 2)


func test_before_an_item_is_shown_nothing_is_listed() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	assert_eq(_stat_lines(tooltip).size(), 0)
	assert_false((tooltip.get_node("%UpgradeLabel") as Label).visible)


# PRD Inventar 3.2 (Phase A): mit `show_details` steht unter dem Namen "Kategorie · Größe" und unter
# den Werten die Beschreibung. Erwartete Werte von Hand: gear_head "XX","XX" = 2x2, Ausrüstung;
# gear_ring "X" = 1x1, Schmuck.


func _show_with_details(tooltip: ItemTooltip, item_id: String, description: String) -> void:
	var item := _item(item_id)
	item.description = description
	tooltip.show_item(item, _item_stats(item_id, 0), 0, [], null, true)


func test_the_details_show_category_and_size() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "gear_head", "")

	var category_label := tooltip.get_node("%CategoryLabel") as Label
	assert_true(category_label.visible)
	assert_eq(category_label.text, "Ausrüstung · 2×2")


func test_jewelry_is_called_jewelry() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "gear_ring", "")

	assert_eq((tooltip.get_node("%CategoryLabel") as Label).text, "Schmuck · 1×1")


func test_the_details_show_the_description_when_there_is_one() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "gear_head", "Ein stabiler Hut.")

	var description_label := tooltip.get_node("%DescriptionLabel") as Label
	assert_true(description_label.visible)
	assert_eq(description_label.text, "Ein stabiler Hut.")


func test_an_empty_description_shows_no_line() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show_with_details(tooltip, "gear_head", "")

	assert_false((tooltip.get_node("%DescriptionLabel") as Label).visible)


func test_without_details_the_tooltip_is_as_before() -> void:
	var tooltip := add_child_autofree(_instantiate()) as ItemTooltip

	_show(tooltip, "gear_head", 0)

	assert_false((tooltip.get_node("%CategoryLabel") as Label).visible)
	assert_false((tooltip.get_node("%DescriptionLabel") as Label).visible)
