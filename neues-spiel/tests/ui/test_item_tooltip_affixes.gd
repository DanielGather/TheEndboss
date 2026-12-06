extends GutTest
## Der Infokasten eines gewürfelten Stücks (PRD Item-Affixe 7, Etappe 10): Grundwert abgesetzt oben,
## eine Linie, darunter die Affixe, je mit Tier und Bereich in der Farbe des Tiers. Der Block
## ersetzt die Werte-Liste, sonst stünde jeder Wert doppelt da. Ein Stück ohne Würfe (Stab) zeigt
## wie bisher die Werte-Liste.
##
## Erwartung von Hand aus `gear_affix_config.tres`: Leben T1 Wurf 1 als Grundwert = 45 × 1,5 = 67,5
## → 68, Bereich 54–68; Barriere T6 Wurf 0 = 4 (Bereich 4–10); Frostschaden T3 Wurf 0,5 = 9,5 %
## (Bereich 8–11).

const ItemTooltipScene = preload("res://src/ui/item_tooltip.tscn")

var _game_content: GameContent


func before_all() -> void:
	_game_content = SaveFixture.load_content()


func _piece() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"life",
		1,
		1.0,
		[SaveFixture.rolled(&"barrier", 6, 0.0), SaveFixture.rolled(&"frost_damage", 3, 0.5)]
	)


func _tooltip_with_piece() -> ItemTooltip:
	var tooltip := add_child_autofree(ItemTooltipScene.instantiate()) as ItemTooltip
	var item_affixes := _piece()
	tooltip.set_affix_lines(GearAffixLines.build(item_affixes, _game_content.gear_affixes))
	tooltip.show_item(
		_game_content.get_item("gear_head"),
		CharacterStats.compute_item_stats("gear_head", _game_content, null, 1.0, item_affixes)
	)
	return tooltip


func test_the_rows_replace_the_value_list() -> void:
	var tooltip := _tooltip_with_piece()

	assert_true(tooltip.get_affix_block().visible)
	assert_false((tooltip.get_node("%StatList") as Control).visible, "kein Wert doppelt")
	assert_false((tooltip.get_node("%NoStatsLabel") as Control).visible)
	assert_eq(tooltip.get_visible_blocks(), ["head", "stats"] as Array[String])


func test_the_base_value_stands_on_top_and_the_affixes_below_a_line() -> void:
	var block := _tooltip_with_piece().get_affix_block()

	assert_eq(
		block.get_row_texts(),
		(
			["Leben +68 (T1, 54–68)", "Barriere +4 (T6, 4–10)", "+9,5 % Frostschaden (T3, 8–11)"]
			as Array[String]
		)
	)
	assert_true(block.get_child(1) is HSeparator, "der Grundwert ist abgesetzt")
	assert_eq(
		block.get_children().filter(func(child: Node) -> bool: return child is HSeparator).size(), 1
	)


func test_the_tier_marker_has_the_colour_of_its_tier() -> void:
	var block := _tooltip_with_piece().get_affix_block()
	var config := _game_content.gear_affixes

	var tier_labels := block.get_tier_labels()

	assert_eq(tier_labels.size(), 3)
	assert_eq(tier_labels[0].get_theme_color(&"font_color"), config.get_tier_color(1))
	assert_eq(tier_labels[1].get_theme_color(&"font_color"), config.get_tier_color(6))
	assert_string_contains(tier_labels[0].text, "T1", "die Farbe ist nie der einzige Träger")


func test_a_piece_without_rolls_keeps_the_value_list() -> void:
	var tooltip := add_child_autofree(ItemTooltipScene.instantiate()) as ItemTooltip
	var stats := StatBlock.with_values(
		{Stats.StatKey.MAX_HP: 5.0} as Dictionary[Stats.StatKey, float]
	)

	tooltip.show_item(_game_content.get_item("gear_head"), stats)

	assert_false(tooltip.get_affix_block().visible)
	assert_true((tooltip.get_node("%StatList") as Control).visible)
