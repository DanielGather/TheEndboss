extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.1, Regel 8): `SalvageConfig` und die Schmelzessenz.

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const CONFIG_PATH: String = "res://src/config/crafting/salvage_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _valid_config() -> SalvageConfig:
	return (load(CONFIG_PATH) as SalvageConfig).duplicate(true) as SalvageConfig


func test_all_salvage_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SalvageConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as SalvageConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as SalvageConfig

	assert_almost_eq(config.ingot_refund_share, 0.4, 0.0001)
	assert_almost_eq(config.xp_refund_share, 0.25, 0.0001)
	assert_eq(config.essence_item_id, "smelt_essence")
	var expected: Array[int] = [1, 1, 2, 4, 8]
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		assert_eq(config.get_essence(tier), expected[tier], ItemQuality.get_key_name(tier))


func test_a_full_ingot_refund_is_refused() -> void:
	var config := _valid_config()
	config.ingot_refund_share = 1.0

	assert_string_contains(" ".join(config.validate()), "ingot_refund_share")


func test_a_share_outside_zero_to_one_is_refused() -> void:
	var config := _valid_config()
	config.xp_refund_share = 1.5

	assert_string_contains(" ".join(config.validate()), "xp_refund_share")


func test_negative_essence_is_refused() -> void:
	var config := _valid_config()
	config.essence_fine = -1

	assert_string_contains(" ".join(config.validate()), "essence_fine")


func test_a_missing_essence_id_is_refused() -> void:
	var config := _valid_config()
	config.essence_item_id = ""

	assert_string_contains(" ".join(config.validate()), "essence_item_id")


func test_the_real_content_knows_the_config_and_the_essence() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_not_null(content.salvage_config)
	assert_true(content.get_item("smelt_essence") is StackableItemDef)


func test_the_content_refuses_an_essence_that_is_no_material() -> void:
	var content := ContentFixture.build_content()
	content.salvage_config = _valid_config()
	content.salvage_config.essence_item_id = "iron_hat"

	assert_string_contains(" ".join(content.validate()), "essence_item_id")
