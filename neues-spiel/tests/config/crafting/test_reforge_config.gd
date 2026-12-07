extends GutTest

# Item-Umbau Teil 2, Etappe 2 (PRD Item-Umschmieden 4.3, 7, Regel 8): `ReforgeConfig`. Werte aus dem
# PRD: 2 Barren je Wurf, Kupfer für Krypta und Warlock, Eisen für Friedhof und Deathknight, 2 : 1.

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const CONFIG_PATH: String = "res://src/config/crafting/reforge_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _valid_config() -> ReforgeConfig:
	return (load(CONFIG_PATH) as ReforgeConfig).duplicate(true) as ReforgeConfig


func _problems(config: ReforgeConfig) -> String:
	return " ".join(config.validate())


func test_all_reforge_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ReforgeConfig)

	assert_eq(configs.size(), 1)
	for config in configs:
		assert_eq((config as ReforgeConfig).validate(), [] as Array[String], config.resource_path)


func test_the_real_config_has_the_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as ReforgeConfig

	assert_eq(config.reroll_ingot_count, 2)
	assert_almost_eq(config.better_tier_weight_factor, 0.5, 0.0001)
	assert_eq(config.get_ingot_item_id("crypt"), "ingot_copper")
	assert_eq(config.get_ingot_item_id("warlock"), "ingot_copper")
	assert_eq(config.get_ingot_item_id("graveyard"), "ingot_iron")
	assert_eq(config.get_ingot_item_id("deathknight"), "ingot_iron")
	assert_eq(config.get_ingot_item_id("archivist"), "", "ohne Eintrag")
	assert_not_null(config.get_action(&"reroll"))
	assert_eq(config.get_action(&"corrupt").display_name, "Verderben", "Etappe 6")
	# Item-Umbau Teil 3 (PRD Boss-Ressourcen und Unikate 4.1): je Schritt 1 Ressource, 3 zur Wahl.
	assert_eq(
		config.get_boss_resource_ids(),
		["hell_spark", "frost_seal", "bound_soul", "forbidden_page"] as Array[String]
	)
	assert_eq(config.boss_resource_cost, 1)
	assert_eq(config.choice_option_count, 3)


func test_boss_resource_fields_are_checked() -> void:
	var config := _valid_config()
	config.hold_item_id = ""
	config.boss_resource_cost = 0
	config.choice_option_count = 0

	assert_string_contains(_problems(config), "hold_item_id")
	assert_string_contains(_problems(config), "boss_resource_cost")
	assert_string_contains(_problems(config), "choice_option_count")


func test_a_negative_ingot_count_is_refused() -> void:
	var config := _valid_config()
	config.reroll_ingot_count = -1

	assert_string_contains(_problems(config), "reroll_ingot_count")


func test_a_weight_factor_outside_0_to_1_is_refused() -> void:
	for factor: float in [0.0, 1.5]:
		var config := _valid_config()
		config.better_tier_weight_factor = factor

		assert_string_contains(_problems(config), "better_tier_weight_factor")


func test_a_doubled_origin_or_action_is_refused() -> void:
	var config := _valid_config()
	config.origin_ingots.append(config.origin_ingots[0])
	config.actions.append(config.actions[0])

	assert_string_contains(_problems(config), '"crypt" kommt doppelt vor')
	assert_string_contains(_problems(config), '"reroll" kommt doppelt vor')


func test_an_action_needs_id_name_and_description() -> void:
	var config := _valid_config()
	config.actions[0].display_name = ""

	assert_string_contains(_problems(config), "display_name")


func test_the_real_content_knows_the_config() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_not_null(content.reforge_config)
	assert_eq(ReforgeContentCheck.find_problems(content), [] as Array[String])


func test_every_origin_with_gear_needs_ingots() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.reforge_config = _valid_config()
	content.reforge_config.origin_ingots.remove_at(2)

	assert_string_contains(
		" ".join(ReforgeContentCheck.find_problems(content)), '"graveyard" hat keine Barren'
	)


func test_ingots_must_be_a_material() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.reforge_config = _valid_config()
	content.reforge_config.origin_ingots[0].ingot_item_id = "gear_head"

	assert_string_contains(" ".join(ReforgeContentCheck.find_problems(content)), "gear_head")


func test_the_count_affixes_of_the_essences() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var with_projectile: Array[String] = []
	for essence in content.essence_config.essences:
		assert_has(essence.count_affix_ids, &"extra_pierce", essence.item_id)
		assert_has(essence.count_affix_ids, &"extra_chain_jump", essence.item_id)
		if essence.count_affix_ids.has(&"extra_projectile"):
			with_projectile.append(essence.item_id)

	assert_eq(with_projectile, ["essence_superior", "essence_glorious"] as Array[String])


func test_an_essence_count_affix_that_is_none_is_reported() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.essence_config = content.essence_config.duplicate(true) as EssenceConfig
	content.essence_config.essences[0].count_affix_ids = [&"life"]

	assert_string_contains(" ".join(ReforgeContentCheck.find_problems(content)), '"life"')


func test_sockets_and_quality_have_the_values_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as ReforgeConfig

	assert_eq(config.socket_item_id, "spirit_essence")
	assert_eq(config.socket_costs, [1, 2, 4, 8] as Array[int])
	assert_eq(config.quality_item_id, "bone_dust")
	assert_eq(config.quality_cost, 3)
	assert_eq(config.quality_confirm_from, ItemQuality.Tier.MASTERWORK)
	for action_id: StringName in [&"reroll", &"add_socket", &"reroll_quality"]:
		assert_not_null(config.get_action(action_id), action_id)


func test_a_socket_cost_below_one_and_a_quality_cost_below_one_are_refused() -> void:
	var config := _valid_config()
	config.socket_costs[1] = 0
	config.quality_cost = 0

	assert_string_contains(_problems(config), "socket_costs[1]")
	assert_string_contains(_problems(config), "quality_cost")


func test_the_socket_costs_must_match_the_socket_limit() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.reforge_config = _valid_config()
	content.reforge_config.socket_costs = [1, 2, 4] as Array[int]

	assert_string_contains(" ".join(ReforgeContentCheck.find_problems(content)), "socket_costs")


func test_the_socket_and_quality_items_must_be_materials() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.reforge_config = _valid_config()
	content.reforge_config.quality_item_id = "gear_head"

	assert_string_contains(" ".join(ReforgeContentCheck.find_problems(content)), "gear_head")
