extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.2, Regel 8): `GoldConfig`. Werte aus dem PRD (24.11.2026).

const CONFIG_DIRECTORY: String = "res://src/config/economy"
const CONFIG_PATH: String = "res://src/config/economy/gold_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _valid_config() -> GoldConfig:
	return (load(CONFIG_PATH) as GoldConfig).duplicate(true) as GoldConfig


func test_all_gold_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, GoldConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as GoldConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as GoldConfig

	assert_eq(config.material_values["ingot_copper"], 2)
	assert_eq(config.material_values["ingot_iron"], 10)
	assert_eq(config.material_values["ingot_mithril"], 50)
	var expected: Array[float] = [1.0, 1.25, 1.75, 3.0, 8.0]
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		assert_eq(config.get_quality_factor(tier), expected[tier], ItemQuality.get_key_name(tier))


func test_the_real_content_gives_every_equipment_a_value() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	for item in content.items:
		if item is GridEquipmentItemDef:
			var sale_value := ItemSaleValue.get_value(item.id, ItemQuality.Tier.NORMAL, content)
			assert_gt(sale_value, 1, item.id)


func test_a_value_or_factor_below_the_minimum_is_refused() -> void:
	var config := _valid_config()
	config.material_values = {"ingot_copper": 0}
	config.quality_factor_good = 0.5

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "ingot_copper")
	assert_string_contains(problems, "quality_factor_good")


func test_the_content_refuses_unknown_items_and_equipment_without_a_value() -> void:
	var content := ContentFixture.build_content()
	content.items.append(ContentFixture.build_equipment("boss_hat"))
	content.gold_config = GoldConfig.new()
	content.gold_config.material_values = {"ingot_copper": 2, "unbekannt": 2}

	var problems := " ".join(content.validate())

	assert_string_contains(problems, "unbekannt")
	assert_string_contains(problems, "boss_hat")
