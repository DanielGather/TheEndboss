extends GutTest

# Neu, ohne TS-Vorlage: In TheIdle ruft main.tsx die validate*-Funktionen einzeln im Dev-Modus
# auf. Hier prüft `GameContent.validate()` alle Configs. Die Verweise untereinander (doppelte IDs,
# unbekannte Items, Level-Bereich) und die dazugehörigen Ablehnungsfälle der Referenz-Tests stehen
# in test_game_content_references.gd.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const CONFIG_DIRECTORY: String = "res://src/config"
const CLOSE_ENOUGH: float = 0.0001

# Alle 50 Ausrüstungs-Items, alphabetisch: 5 Kupferteile, 5 Eisenteile (Beute im Dungeon,
# PRD_Beute_Fortschrittskette 11), 19 Rahmen (Kupferner Keilrahmen und die 18 des Rahmenkatalogs,
# Juwelier), 10 Warlock-Teile und 8 Deathknight-Teile (Boss-Beute).
const ALL_EQUIPMENT_IDS: Array[String] = [
	"copper_angle_frame",
	"copper_bar_frame",
	"copper_boot_frame",
	"copper_boots",
	"copper_chest_and_ring_frame",
	"copper_cross_frame",
	"copper_crystal_frame",
	"copper_diagonal_double_setting_frame",
	"copper_double_setting_frame",
	"copper_gloves",
	"copper_legs",
	"copper_lightning_frame",
	"copper_necklace",
	"copper_octagon_frame",
	"copper_pillar_frame",
	"copper_rail_frame",
	"copper_ring",
	"copper_rod_frame",
	"copper_setting_frame",
	"copper_signet_ring",
	"copper_staff",
	"copper_stairs_frame",
	"copper_tee_frame",
	"copper_triple_setting_frame",
	"copper_wedge_frame",
	"copper_zigzag_frame",
	"deathknight_amulet",
	"deathknight_boots",
	"deathknight_gauntlets",
	"deathknight_greaves",
	"deathknight_harness",
	"deathknight_helm",
	"deathknight_pauldrons",
	"deathknight_rune_staff",
	"deathknight_signet",
	"deathknight_staff",
	"gear_chest",
	"gear_feet",
	"gear_hands",
	"gear_head",
	"gear_legs",
	"gear_neck",
	"gear_ring",
	"gear_shoulders",
	"iron_boots",
	"iron_gloves",
	"iron_greaves",
	"iron_hat",
	"iron_helmet",
	"iron_pauldrons",
	"iron_shoulders",
	"iron_staff_resonance",
	"iron_staff_volley",
	"novice_staff",
	"soul_shepherd_staff",
	"warlock_boots",
	"warlock_chestplate",
	"warlock_claws",
	"warlock_gloves",
	"warlock_helm",
	"warlock_necklace",
	"warlock_pauldrons",
	"warlock_ring",
	"warlock_staff",
	"warlock_treads",
	"warlock_trousers",
]


func _load_real_content() -> GameContent:
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content, "%s lässt sich nicht als GameContent laden" % GAME_CONTENT_PATH)
	return content


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


# Die echte Config


func test_all_game_content_files_are_valid() -> void:
	var contents := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, GameContent)

	assert_gt(contents.size(), 0, "Keine GameContent-.tres unter %s gefunden" % CONFIG_DIRECTORY)
	for content in contents:
		assert_eq((content as GameContent).validate(), [] as Array[String], content.resource_path)


func test_the_real_content_bundles_all_configs() -> void:
	var content := _load_real_content()
	if content == null:
		return

	assert_not_null(content.character_config)
	assert_not_null(content.game_config)
	assert_not_null(content.smelting_skill)
	assert_not_null(content.smithing_skill)
	assert_not_null(content.inventory_grid_config)
	assert_not_null(content.item_upgrade_config)
	assert_not_null(content.feature_flags)
	assert_not_null(content.dungeon)
	assert_eq(
		content.items.size(),
		90,
		(
			"6 Ressourcen, 5 Kupferteile, 5 Eisenteile, 3 Schmuckstücke, 8 neutrale Teile "
			+ "(PRD Item-Affixe 4.2), 19 Rahmen, 10 Warlock-Teile, "
			+ "8 Deathknight-Teile, 8 Stäbe, 4 Taschen, Schmelzofen, Schmiede, Juwelier und die "
			+ "Materialien Glutkohle, Knochen, Geisteressenz, sechs Essenzen, Schwarzglut und "
			+ "Runentafel"
		)
	)
	assert_eq(content.smelting_recipes.size(), 3)
	assert_eq(content.smithing_recipes.size(), 0, "Ausrüstung fällt im Dungeon (Item-Umbau)")


func test_every_item_and_recipe_file_is_part_of_the_real_content() -> void:
	# Eine neue .tres, die niemand in GameContent einträgt, wäre sonst im Spiel unsichtbar.
	var content := _load_real_content()
	if content == null:
		return

	var item_ids: Array[String] = []
	for item in content.items:
		item_ids.append(item.id)
	for loaded_item in (
		ResourceScan.load_all_of_class(CONFIG_DIRECTORY, StackableItemDef)
		+ ResourceScan.load_all_of_class(CONFIG_DIRECTORY, GridEquipmentItemDef)
	):
		assert_has(item_ids, (loaded_item as ItemDef).id, loaded_item.resource_path)

	var smelting_ids: Array[String] = []
	for smelting_recipe in content.smelting_recipes:
		smelting_ids.append(smelting_recipe.id)
	for loaded_recipe in ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SmeltingRecipeDef):
		assert_has(smelting_ids, (loaded_recipe as RecipeDef).id, loaded_recipe.resource_path)

	var smithing_ids: Array[String] = []
	for smithing_recipe in content.smithing_recipes:
		smithing_ids.append(smithing_recipe.id)
	for loaded_recipe in ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SmithingRecipeDef):
		assert_has(smithing_ids, (loaded_recipe as RecipeDef).id, loaded_recipe.resource_path)

	var boss_ids: Array[String] = []
	for loot_table in content.boss_loot_tables:
		boss_ids.append(loot_table.boss_id)
	for loaded_table in ResourceScan.load_all_of_class(CONFIG_DIRECTORY, BossLootTable):
		assert_has(boss_ids, (loaded_table as BossLootTable).boss_id, loaded_table.resource_path)


# Nachschlagen


func test_items_and_recipes_are_found_by_id_and_unknown_ids_give_null() -> void:
	var content := ContentFixture.build_content()

	assert_same(content.get_item("ingot_copper"), content.items[1])
	assert_same(content.get_item("iron_hat"), content.items[2])
	assert_null(content.get_item("does_not_exist"))
	assert_same(content.get_smelting_recipe("smelt_ingot_copper"), content.smelting_recipes[0])
	assert_null(content.get_smelting_recipe("craft_iron_hat"))
	assert_same(content.get_smithing_recipe("craft_iron_hat"), content.smithing_recipes[0])
	assert_null(content.get_smithing_recipe("smelt_ingot_copper"))


func test_each_skill_has_its_own_config_and_level_curve() -> void:
	var content := ContentFixture.build_content()
	content.smithing_skill = ContentFixture.build_skill(4, [60, 120, 180])

	assert_same(content.get_skill_config(Skills.SkillType.SMELTING), content.smelting_skill)
	assert_same(content.get_skill_config(Skills.SkillType.SMITHING), content.smithing_skill)
	assert_eq(content.get_level_curve(Skills.SkillType.SMELTING).max_level, 3)
	assert_eq(content.get_level_curve(Skills.SkillType.SMITHING).max_level, 4)
	assert_eq(content.get_level_curve(Skills.SkillType.SMITHING).xp_to_reach_level(3), 180)


func test_the_equipment_stats_are_listed_by_item_id_without_resources() -> void:
	var content := ContentFixture.build_content()

	var stats_by_item_id := content.get_equipment_stats_by_item_id()

	assert_eq(stats_by_item_id.keys(), ["iron_hat"])
	assert_eq(stats_by_item_id["iron_hat"].max_hp, 5.0)


func test_the_real_equipment_stats_cover_all_equipment_items() -> void:
	var content := _load_real_content()
	if content == null:
		return

	var stats_by_item_id := content.get_equipment_stats_by_item_id()
	var item_ids := stats_by_item_id.keys()
	item_ids.sort()

	assert_eq(item_ids, ALL_EQUIPMENT_IDS)
	assert_almost_eq(stats_by_item_id["iron_hat"].max_hp, 5.0, CLOSE_ENOUGH)


func test_the_equipment_shapes_are_listed_by_item_id_without_resources() -> void:
	var content := ContentFixture.build_content()

	var shape_by_item_id := content.get_equipment_shapes_by_item_id()

	assert_eq(shape_by_item_id.keys(), ["iron_hat"])
	assert_eq(shape_by_item_id["iron_hat"].rows, PackedStringArray(["XX", "XX"]))


func test_the_real_equipment_shapes_cover_all_equipment_items() -> void:
	var content := _load_real_content()
	if content == null:
		return

	var item_ids := content.get_equipment_shapes_by_item_id().keys()
	item_ids.sort()

	assert_eq(item_ids, ALL_EQUIPMENT_IDS)


# validate()


func test_the_fixture_content_is_valid() -> void:
	assert_eq(ContentFixture.build_content().validate(), [] as Array[String])


func test_missing_configs_are_reported() -> void:
	var content := ContentFixture.build_content()
	content.character_config = null
	content.game_config = null
	content.smelting_skill = null
	content.smithing_skill = null
	content.inventory_grid_config = null
	content.item_upgrade_config = null
	content.feature_flags = null

	var problems := content.validate()

	assert_eq(problems.size(), 7, "Probleme: %s" % [problems])


func test_missing_or_broken_talent_trees_are_reported() -> void:
	var content := ContentFixture.build_content()
	content.mastery = null
	assert_eq(content.validate(), ["mastery fehlt."] as Array[String])

	content.mastery = MasteryPoolConfig.new()
	content.mastery.trees = [null] as Array[AbilityMasteryTreeDef]
	assert_eq(content.validate(), ["mastery: trees[0] fehlt."] as Array[String])


func test_problems_of_a_child_are_prefixed_with_its_id() -> void:
	var content := ContentFixture.build_content()
	content.items[2].icon_ref = ""
	content.smelting_recipes[0].xp_reward = 0

	var problems := content.validate()

	assert_eq(problems.size(), 2, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "iron_hat")
	assert_string_contains(problems[0], "icon_ref")
	assert_string_contains(problems[1], "smelt_ingot_copper")
	assert_string_contains(problems[1], "xp_reward")


func test_invalid_feature_flags_are_reported_with_their_name() -> void:
	var content := ContentFixture.build_content()
	content.feature_flags.smelting = false
	content.feature_flags.smithing = false
	content.feature_flags.jewelcrafting = false
	content.feature_flags.boss = false
	content.feature_flags.dungeon = false
	content.feature_flags.character = false
	content.feature_flags.profile = false
	content.feature_flags.talents = false
	content.feature_flags.passive_tree = false
	content.feature_flags.shop = false
	content.feature_flags.encyclopedia = false
	content.feature_flags.vocations = false

	_assert_single_problem(content.validate(), "feature_flags")


func test_an_invalid_skill_config_is_reported_with_the_skill_name() -> void:
	var content := ContentFixture.build_content()
	content.smithing_skill = ContentFixture.build_skill(3, [10])

	_assert_single_problem(content.validate(), "SMITHING")


func test_an_empty_slot_in_a_list_is_reported() -> void:
	var content := ContentFixture.build_content()
	content.items.append(null)

	_assert_single_problem(content.validate(), "items")


func test_a_missing_or_broken_meta_progression_is_reported() -> void:
	var content := ContentFixture.build_content()
	content.meta_progression = null
	assert_eq(content.validate(), ["meta_progression fehlt."] as Array[String])

	content.meta_progression = MetaProgressionConfig.new()
	assert_eq(
		content.validate(),
		["meta_progression: reset fehlt.", "meta_progression: vocations fehlt."] as Array[String]
	)
