extends GutTest

# Neu, ohne TS-Vorlage (PRD Essenzen 2, 3, Regel 8): `EssenceConfig` mit den sechs Stufen und die
# Essenz-Tasche. Werte aus der Tabelle in PRD Essenzen 2 (Daniel, 22.11.2026).

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const CONFIG_PATH: String = "res://src/config/crafting/essence_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const ESSENCE_IDS: Array[String] = [
	"essence_small",
	"essence_medium",
	"essence_large",
	"essence_splendid",
	"essence_superior",
	"essence_glorious",
]


func _valid_config() -> EssenceConfig:
	return (load(CONFIG_PATH) as EssenceConfig).duplicate(true) as EssenceConfig


func _problems(config: EssenceConfig) -> String:
	return " ".join(config.validate())


func test_all_essence_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, EssenceConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as EssenceConfig).validate(), [] as Array[String], config.resource_path)


func test_the_six_tiers_follow_each_other_from_small_to_glorious() -> void:
	var config := load(CONFIG_PATH) as EssenceConfig

	var ids: Array[String] = []
	for essence in config.essences:
		ids.append(essence.item_id)
	assert_eq(ids, ESSENCE_IDS)
	for tier_index in ESSENCE_IDS.size() - 1:
		assert_eq(config.essences[tier_index].next_item_id, ESSENCE_IDS[tier_index + 1])
	assert_eq(config.essences[5].next_item_id, "", "glorreich ist die höchste Stufe")


func test_one_glorious_essence_is_worth_thirty_two_small_ones() -> void:
	var config := load(CONFIG_PATH) as EssenceConfig

	var small_count := 1
	var current := config.get_essence("essence_small")
	for _step in ESSENCE_IDS.size():
		if current.next_item_id.is_empty():
			break
		small_count *= 2
		current = config.get_essence(current.next_item_id)
	assert_eq(current.item_id, "essence_glorious")
	assert_eq(small_count, 32)


func test_the_quality_bonuses_are_those_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as EssenceConfig
	# [Erlesen, Meisterwerk, Kunstwerk] je Stufe; Gut bekommt nirgends einen Bonus.
	var expected: Array[Array] = [
		[0.05, 0.0, 0.0],
		[0.10, 0.0, 0.0],
		[0.0, 0.05, 0.0],
		[0.0, 0.08, 0.0],
		[0.0, 0.12, 0.0],
		[0.0, 0.15, 0.01],
	]
	for tier_index in expected.size():
		var essence := config.essences[tier_index]
		assert_almost_eq(essence.good_bonus, 0.0, 0.0001, essence.item_id)
		assert_almost_eq(
			essence.fine_bonus, expected[tier_index][0] as float, 0.0001, essence.item_id
		)
		assert_almost_eq(
			essence.masterwork_bonus, expected[tier_index][1] as float, 0.0001, essence.item_id
		)
		assert_almost_eq(
			essence.artwork_bonus, expected[tier_index][2] as float, 0.0001, essence.item_id
		)


func test_the_refinement_is_that_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as EssenceConfig
	# [Chance, Anzahl Werte, Bonus] je Stufe.
	var expected: Array[Array] = [
		[0.0, 0, 0.0],
		[0.25, 1, 0.10],
		[0.5, 1, 0.10],
		[1.0, 2, 0.05],
		[1.0, 2, 0.10],
		[1.0, 3, 0.20],
	]
	for tier_index in expected.size():
		var essence := config.essences[tier_index]
		assert_almost_eq(
			essence.refine_chance, expected[tier_index][0] as float, 0.0001, essence.item_id
		)
		assert_eq(essence.refine_stat_count, expected[tier_index][1] as int, essence.item_id)
		assert_almost_eq(
			essence.refine_bonus, expected[tier_index][2] as float, 0.0001, essence.item_id
		)


func test_the_extra_sockets_are_those_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as EssenceConfig
	# [Chance auf +1, Chance auf +2] je Stufe; glorreich: 25 % auf +2, sonst +1.
	var expected: Array[Array] = [
		[0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.15, 0.0], [0.30, 0.0], [0.75, 0.25]
	]
	for tier_index in expected.size():
		var essence := config.essences[tier_index]
		assert_almost_eq(
			essence.extra_socket_one_chance,
			expected[tier_index][0] as float,
			0.0001,
			essence.item_id
		)
		assert_almost_eq(
			essence.extra_socket_two_chance,
			expected[tier_index][1] as float,
			0.0001,
			essence.item_id
		)


func test_get_essence_finds_a_tier_and_nothing_for_other_items() -> void:
	var config := load(CONFIG_PATH) as EssenceConfig

	assert_eq(config.get_essence("essence_large").item_id, "essence_large")
	assert_null(config.get_essence("bone_dust"))


func test_quality_bonuses_above_one_are_refused() -> void:
	var config := _valid_config()
	config.essences[0].fine_bonus = 0.6
	config.essences[0].masterwork_bonus = 0.6

	assert_string_contains(_problems(config), "Qualitäts-Boni")


func test_socket_chances_above_one_are_refused() -> void:
	var config := _valid_config()
	config.essences[5].extra_socket_one_chance = 0.9

	assert_string_contains(_problems(config), "Extra-Sockel")


func test_a_refinement_chance_without_stats_is_refused() -> void:
	var config := _valid_config()
	config.essences[1].refine_stat_count = 0

	assert_string_contains(_problems(config), "refine_stat_count")


func test_an_unknown_next_tier_is_refused() -> void:
	var config := _valid_config()
	config.essences[2].next_item_id = "bone_dust"

	assert_string_contains(_problems(config), "bone_dust")


func test_a_cycle_of_tiers_is_refused() -> void:
	var config := _valid_config()
	config.essences[5].next_item_id = "essence_small"

	assert_string_contains(_problems(config), "Kreis")


func test_two_top_tiers_are_refused() -> void:
	var config := _valid_config()
	config.essences[4].next_item_id = ""

	assert_string_contains(_problems(config), "höchste Stufe")


func test_a_duplicate_tier_is_refused() -> void:
	var config := _valid_config()
	config.essences[1].item_id = "essence_small"

	assert_string_contains(_problems(config), "doppelt")


func test_the_real_content_knows_the_essences() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_not_null(content.essence_config)
	assert_eq(content.essence_config.essences.size(), 6)


func test_the_content_refuses_an_essence_that_is_no_material() -> void:
	var content := ContentFixture.build_content()
	content.essence_config = _valid_config()
	content.essence_config.essences[0].item_id = "iron_hat"
	content.essence_config.essences[0].next_item_id = "essence_medium"

	assert_string_contains(" ".join(content.validate()), "iron_hat")


# Die Essenz-Tasche (PRD Essenzen 3): nimmt nur Essenzen, liegt von Anfang an im Lager.


func test_the_essence_bag_takes_all_six_essences_and_nothing_else() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var bag := content.get_item("bag_essence") as BagItemDef

	assert_not_null(bag)
	assert_eq(bag.validate(), [] as Array[String])
	for essence_id in ESSENCE_IDS:
		assert_true(bag.container_def.accepts(content.get_item(essence_id)), essence_id)
	for other_id: String in [
		"spirit_essence", "bone_dust", "ingot_copper", "copper_ring", "bag_ore"
	]:
		assert_false(bag.container_def.accepts(content.get_item(other_id)), other_id)


func test_the_essence_bag_is_a_starter_bag() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_has(content.inventory_grid_config.starter_bag_item_ids, "bag_essence")
