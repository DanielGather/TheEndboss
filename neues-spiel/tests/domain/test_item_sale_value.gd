extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.2): `ItemSaleValue`. gear_head kostet hier (Rezept des Tests)
# 3 Kupferbarren, bei 2 Gold je Barren also 6; boss_hat hat kein Rezept und einen eigenen Wert (40).
# Faktoren 1 / 1,25 / 1,75 / 3 / 8, abgerundet: 6, 7 (7,5), 10 (10,5), 18, 48.

const TIER := ItemQuality.Tier


func _content() -> GameContent:
	var content := ContentFixture.build_content()
	content.items.append_array(
		[ContentFixture.build_equipment("boss_hat"), ContentFixture.build_equipment("junk")]
	)
	content.jewelcrafting_recipes = [
		ContentFixture.build_jewelcrafting_recipe("craft_hat", "gear_head", "ingot_copper", 3)
	]
	var config := GoldConfig.new()
	config.material_values = {"ingot_copper": 2}
	config.loot_values = {"boss_hat": 40}
	content.gold_config = config
	return content


func test_a_crafted_item_is_worth_its_ingots_times_the_quality() -> void:
	var content := _content()
	var expected: Array[int] = [6, 7, 10, 18, 48]

	for tier: ItemQuality.Tier in TIER.values():
		assert_eq(
			ItemSaleValue.get_value("gear_head", tier, content),
			expected[tier],
			ItemQuality.get_key_name(tier)
		)


func test_loot_without_a_recipe_has_its_own_value() -> void:
	assert_eq(ItemSaleValue.get_value("boss_hat", TIER.NORMAL, _content()), 40)


func test_an_item_without_any_value_is_worth_one_gold() -> void:
	assert_eq(ItemSaleValue.get_value("junk", TIER.ARTWORK, _content()), 1)
