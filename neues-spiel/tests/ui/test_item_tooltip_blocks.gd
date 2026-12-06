extends GutTest

# Neu (PRD GUI-Untermenüs P1, Nachbesserung C): Der Infokasten ist in feste Blöcke gegliedert, die
# eine dünne Linie trennt: Kopf (Name, Kategorie · Größe), Werte, Beschreibung, Eigenschaften
# (Stab-Eigenschaft, Qualität, Sockel, Rahmen, Tascheninhalt) und Fuß (Verkaufswert in Goldfarbe,
# Bedienhinweise, „Alt halten“). Ein leerer Block fällt samt Linie weg. „Keine Werte“ steht nur bei
# Ausrüstung und Schmuck. Lange Zeilen brechen bei `tooltip_max_width_px` um, kurze nicht.
# Ein umbrechender Infokasten bleibt so hoch wie sein Text (Fehler 01.12.: Godot legte ihn in ein
# Popup, bevor die Zeilen ihre Breite hatten, und das Popup wurde bildschirmhoch).
#
# Erwartete Werte: gear_head ist Ausrüstung, das Stück der Tests würfelt +9 Leben
# (`SaveFixture.hat_values`); bag_ore ist eine Tasche ohne Werte.

const ItemTooltipScene = preload("res://src/ui/item_tooltip.tscn")
const CONFIG_PATH: String = "res://src/config/inventory_grid_ui_config.tres"
const GOLD: Color = Color("f2b84b")

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func _tooltip() -> ItemTooltip:
	return add_child_autofree(ItemTooltipScene.instantiate()) as ItemTooltip


func _show(
	tooltip: ItemTooltip,
	item_id: String,
	lines: Array[String] = [],
	footer: Array[String] = [],
	description: String = ""
) -> void:
	var item := _game_content.get_item(item_id)
	item.description = description
	tooltip.show_item(item, _item_stats(item_id), 0, lines, null, true, [], footer)


## Die Werte dieses Items; Ausrüstung trägt die Würfe von `SaveFixture.hat_values`.
func _item_stats(item_id: String) -> StatBlock:
	var item_affixes: ItemAffixes = null
	if _game_content.get_item(item_id) is GridEquipmentItemDef:
		item_affixes = SaveFixture.hat_values()
	return CharacterStats.compute_item_stats(
		item_id, 0, _game_content, null, 1.0, null, item_affixes
	)


func test_a_full_tooltip_has_all_blocks_in_a_fixed_order() -> void:
	var tooltip := _tooltip()
	tooltip.set_sale_line("Verkaufswert: 6 Gold", GOLD)

	_show(tooltip, "gear_head", ["Sockel: ◇ frei"], ["Doppelklick öffnet"], "Ein stabiler Hut.")

	assert_eq(
		tooltip.get_visible_blocks(),
		["head", "stats", "description", "properties", "footer"] as Array[String]
	)
	assert_eq(tooltip.get_separator_count(), 4, "eine Linie zwischen je zwei Blöcken")


func test_empty_blocks_and_their_lines_disappear() -> void:
	var tooltip := _tooltip()

	_show(tooltip, "gear_head")

	assert_eq(tooltip.get_visible_blocks(), ["head", "stats"] as Array[String])
	assert_eq(tooltip.get_separator_count(), 1)


func test_property_lines_and_footer_lines_go_to_their_own_blocks() -> void:
	var tooltip := _tooltip()
	tooltip.set_sale_line("Verkaufswert: 6 Gold", GOLD)

	_show(tooltip, "gear_head", ["Sockel: ◇ frei"], ["Doppelklick öffnet"])

	assert_eq(tooltip.get_property_texts(), ["Sockel: ◇ frei"] as Array[String])
	assert_eq(
		tooltip.get_footer_texts(), ["Verkaufswert: 6 Gold", "Doppelklick öffnet"] as Array[String]
	)
	assert_eq(
		tooltip.get_line_texts(),
		["Sockel: ◇ frei", "Verkaufswert: 6 Gold", "Doppelklick öffnet"] as Array[String],
		"alle Zeilen unter den Werten, von oben nach unten"
	)


func test_the_sale_line_is_gold() -> void:
	var tooltip := _tooltip()
	tooltip.set_sale_line("Verkaufswert: 6 Gold", GOLD)

	_show(tooltip, "gear_head")

	assert_eq(tooltip.get_sale_label().get_theme_color(&"font_color"), GOLD)


func test_a_bag_does_not_say_it_has_no_values() -> void:
	var tooltip := _tooltip()

	_show(tooltip, "bag_ore", ["Innen 5×4 · Material"], ["Doppelklick öffnet"])

	assert_false((tooltip.get_node("%NoStatsLabel") as Control).visible)
	assert_eq(tooltip.get_visible_blocks(), ["head", "properties", "footer"] as Array[String])


func test_gear_without_values_still_says_so() -> void:
	var tooltip := _tooltip()

	tooltip.show_item(_game_content.get_item("gear_head"), StatBlock.new(), 0)

	assert_true((tooltip.get_node("%NoStatsLabel") as Control).visible)


func test_a_long_line_wraps_at_the_maximum_width() -> void:
	var tooltip := _tooltip()
	var config := load(CONFIG_PATH) as InventoryGridUiConfig
	var long_line := (
		"Innen 4×3 · " + ", ".join(["Kleine Essenz", "Mittlere Essenz", "Große Essenz"])
	)
	long_line += ", Prächtige Essenz, Überragende Essenz, Glorreiche Essenz"

	_show(tooltip, "bag_ore", [long_line, "Kurz"])

	var labels := tooltip.get_property_labels()
	assert_eq(labels[0].autowrap_mode, TextServer.AUTOWRAP_WORD_SMART)
	assert_eq(labels[0].custom_minimum_size.x, float(config.tooltip_max_width_px))
	assert_eq(labels[1].autowrap_mode, TextServer.AUTOWRAP_OFF, "kurze Zeilen bleiben schmal")


func test_the_alt_hint_stays_the_last_line_of_the_footer() -> void:
	var tooltip := _tooltip()
	tooltip.set_sale_line("Verkaufswert: 6 Gold", GOLD)
	var item := _game_content.get_item("gear_head")

	tooltip.show_item(
		item, _item_stats("gear_head"), 0, ["Sockel: Glutsplitter"], null, false, ["Wurf 70 %"]
	)

	assert_eq(tooltip.get_footer_texts()[-1], "Alt halten: mehr Infos")
	tooltip.set_details_held(true)
	assert_eq(
		tooltip.get_property_texts(),
		["Sockel: Glutsplitter", "Wurf 70 %"] as Array[String],
		"die Details stehen bei den Eigenschaften"
	)
	assert_eq(tooltip.get_footer_texts(), ["Verkaufswert: 6 Gold"] as Array[String])


func test_a_wrapping_tooltip_in_its_popup_is_only_as_high_as_its_text() -> void:
	var long_line := (
		"Innen 4×3 · Kleine Essenz, Mittlere Essenz, Große Essenz, Prächtige Essenz,"
		+ " Überragende Essenz, Glorreiche Essenz"
	)
	var tooltip := ItemTooltipScene.instantiate() as ItemTooltip
	_show(tooltip, "bag_ore", [long_line], [], long_line)

	var height := await _popup_height(tooltip)

	assert_lt(height, 400.0, "zwei lange Zeilen brechen in je wenige Zeilen um")


## Legt den schon gefüllten Infokasten in ein Popup wie Godots Tooltip und misst dessen Höhe.
func _popup_height(tooltip: ItemTooltip) -> float:
	var panel := PopupPanel.new()
	panel.theme_type_variation = &"TooltipPanel"
	panel.wrap_controls = true
	panel.add_child(tooltip)
	add_child_autofree(panel)
	var min_size := panel.get_contents_minimum_size()
	panel.popup(Rect2i(Vector2i.ZERO, Vector2i(min_size.ceil())))
	await wait_frames(2)
	var height := float(panel.size.y)
	panel.hide()
	return height
