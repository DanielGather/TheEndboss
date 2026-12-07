extends GutTest

# Neu, ohne TS-Vorlage (PRD Einschmelzen 3.1, Regel 8): `SalvageConfig` und die sechs Essenzen.
# Werte von Daniel (22.11.2026): 20 % Barren. Essenz nach dem besten Tier des Stücks (PRD
# Item-Affixe 4.10, Item-Umbau Teil 2): T1 glorreich bis T6 klein, ohne Werte klein.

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
		"essence_glorious",
		"essence_superior",
		"essence_splendid",
		"essence_large",
		"essence_medium",
		"essence_small",
	]
	for best_tier in range(1, 7):
		var piece := SaveFixture.rolled_piece(&"life", best_tier, 0.0)
		assert_eq(config.get_essence_item_id(piece), expected[best_tier - 1], "T%d" % best_tier)
	assert_eq(config.get_essence_item_id(null), "essence_small", "Stab, Rahmen")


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
	config.essence_by_best_tier[2] = ""

	assert_string_contains(" ".join(config.validate()), "T3")


func test_six_essences_are_needed_one_per_tier() -> void:
	var config := _valid_config()
	config.essence_by_best_tier.pop_back()

	assert_string_contains(" ".join(config.validate()), "essence_by_best_tier")


func test_the_real_content_knows_the_config_and_all_six_essences() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_not_null(content.salvage_config)
	for essence_id in ESSENCE_IDS:
		assert_true(content.get_item(essence_id) is StackableItemDef, essence_id)


func test_the_content_refuses_an_essence_that_is_no_material() -> void:
	var content := ContentFixture.build_content()
	content.salvage_config = _valid_config()
	content.salvage_config.essence_by_best_tier[5] = "gear_head"

	assert_string_contains(" ".join(content.validate()), "gear_head")
