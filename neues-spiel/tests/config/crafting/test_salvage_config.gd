extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.1, Regel 8): `SalvageConfig` und die sechs Essenzen.
# Werte von Daniel (22.11.2026): 20 % Barren, Essenz je Qualität.

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const CONFIG_PATH: String = "res://src/config/crafting/salvage_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const ESSENCE_IDS: Array[String] = [
	"essence_small",
	"essence_medium",
	"essence_large",
	"essence_splendid",
	"essence_superior",
	"essence_glorious",
]


func _valid_config() -> SalvageConfig:
	return (load(CONFIG_PATH) as SalvageConfig).duplicate(true) as SalvageConfig


func test_all_salvage_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SalvageConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as SalvageConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as SalvageConfig

	assert_almost_eq(config.ingot_refund_share, 0.2, 0.0001)
	assert_false("xp_refund_share" in config, "Einschmelzen gibt keine Berufs-XP mehr")
	var expected: Array[String] = [
		"essence_small", "essence_small", "essence_medium", "essence_large", "essence_splendid"
	]
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		assert_eq(config.get_essence_item_id(tier), expected[tier], ItemQuality.get_key_name(tier))


func test_a_full_ingot_refund_is_refused() -> void:
	var config := _valid_config()
	config.ingot_refund_share = 1.0

	assert_string_contains(" ".join(config.validate()), "ingot_refund_share")


func test_a_share_outside_zero_to_one_is_refused() -> void:
	var config := _valid_config()
	config.ingot_refund_share = -0.1

	assert_string_contains(" ".join(config.validate()), "ingot_refund_share")


func test_a_missing_essence_is_refused() -> void:
	var config := _valid_config()
	config.essence_fine_item_id = ""

	assert_string_contains(" ".join(config.validate()), "FINE")


func test_the_real_content_knows_the_config_and_all_six_essences() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_not_null(content.salvage_config)
	for essence_id in ESSENCE_IDS:
		assert_true(content.get_item(essence_id) is StackableItemDef, essence_id)


func test_the_content_refuses_an_essence_that_is_no_material() -> void:
	var content := ContentFixture.build_content()
	content.salvage_config = _valid_config()
	content.salvage_config.essence_normal_item_id = "gear_head"

	assert_string_contains(" ".join(content.validate()), "gear_head")
