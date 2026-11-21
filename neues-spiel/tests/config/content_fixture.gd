class_name ContentFixture
extends RefCounted
## Test-Hilfe: ein kleiner, gültiger `GameContent` zum gezielten Kaputtmachen (Ablehnungsfälle der
## Config-Tests). Domain-Tests laden dagegen die echte `game_content.tres`, wie die Referenz-Tests
## die echten Configs importieren. Eine geladene .tres wird nie verändert (der Cache ist geteilt).

const CHARACTER_CONFIG_PATH: String = "res://src/config/character_config.tres"
const QUALITY_CONFIG_PATH: String = "res://src/config/crafting/quality_config.tres"
const ARTWORK_EFFECT_POOL_PATH: String = "res://src/config/crafting/artwork_effect_pool.tres"
const MASTERY_POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const META_PROGRESSION_PATH: String = "res://src/config/meta/meta_progression_config.tres"
const PASSIVE_TREE_PATH: String = "res://src/config/meta/passive_tree.tres"


## 2 Rohstoffe, 1 Ausrüstung (iron_hat, ein Starter-Item, zwei Upgrade-Schritte), je 1 Schmelz- und
## Schmiede-Rezept, beide Skills bis Level 3, Raster in Referenzgröße (4 x 6 und 12 x 12), dazu ein
## kleiner Dungeon (`DungeonContentFixture`: ein Nahkämpfer mit einem Kupfererz-Drop).
static func build_content() -> GameContent:
	var content := GameContent.new()
	content.character_config = load(CHARACTER_CONFIG_PATH) as CharacterConfig
	content.game_config = GameConfig.new()
	content.quality_config = load(QUALITY_CONFIG_PATH) as QualityConfig
	content.artwork_effect_pool = load(ARTWORK_EFFECT_POOL_PATH) as ArtworkEffectPool
	content.mastery = load(MASTERY_POOL_PATH) as MasteryPoolConfig
	content.meta_progression = load(META_PROGRESSION_PATH) as MetaProgressionConfig
	content.passive_tree = load(PASSIVE_TREE_PATH) as PassiveTreeConfig
	content.smelting_skill = build_skill(3, [10, 20])
	content.smithing_skill = build_skill(3, [10, 20])
	content.jewelcrafting_skill = build_skill(3, [10, 20])
	content.items = [
		build_stackable("raw_ore_copper"),
		build_stackable("ingot_copper"),
		build_equipment("iron_hat"),
	]
	content.smelting_recipes = [
		build_smelting_recipe("smelt_ingot_copper", "ingot_copper", "raw_ore_copper")
	]
	content.smithing_recipes = [build_smithing_recipe("craft_iron_hat", "iron_hat", "ingot_copper")]
	content.inventory_grid_config = build_inventory_grid_config(["iron_hat"])
	content.item_upgrade_config = build_item_upgrade_config()
	content.feature_flags = FeatureFlags.new()
	content.loot_feedback = LootFeedbackConfig.new()
	content.consumables = (
		load("res://src/config/consumables/consumable_catalog.tres") as ConsumableCatalog
	)
	content.relics = load("res://src/config/relics/relic_catalog.tres") as RelicCatalog
	content.socket_config = SocketConfig.new()
	content.frame_types = load("res://src/config/frames/frame_types.tres") as FrameTypeConfig
	content.relic_imprint = (
		load("res://src/config/relics/relic_imprint_config.tres") as RelicImprintConfig
	)
	# Der Hinweis braucht ein Item, das es gibt; Eisenerz hat dieser kleine Inhalt nicht.
	content.loot_feedback.first_iron_item_id = "raw_ore_copper"
	content.dungeon = DungeonContentFixture.build_content()
	return content


static func build_inventory_grid_config(starter_item_ids: Array[String]) -> InventoryGridConfig:
	var grid_config := InventoryGridConfig.new()
	grid_config.starter_storage_item_ids = starter_item_ids
	return grid_config


## Ein Eintrag für iron_hat: Schritt 1 = +5 % für 2 Kupferbarren, Schritt 2 = +10 % für 4.
static func build_item_upgrade_config() -> ItemUpgradeConfig:
	var upgrade_def := ItemUpgradeDef.new()
	upgrade_def.item_id = "iron_hat"
	upgrade_def.steps = (
		[build_upgrade_step(5.0, "ingot_copper", 2), build_upgrade_step(10.0, "ingot_copper", 4)]
		as Array[ItemUpgradeStepDef]
	)
	var upgrade_config := ItemUpgradeConfig.new()
	upgrade_config.upgrades = [upgrade_def] as Array[ItemUpgradeDef]
	return upgrade_config


static func build_upgrade_step(
	bonus_percent: float, cost_item_id: String, cost_quantity: int
) -> ItemUpgradeStepDef:
	var step := ItemUpgradeStepDef.new()
	step.bonus_percent = bonus_percent
	step.cost = [RecipeInput.create(cost_item_id, cost_quantity)] as Array[RecipeInput]
	return step


static func build_skill(max_level: int, steps: Array[int]) -> SkillConfig:
	var skill_config := SkillConfig.new()
	skill_config.max_level = max_level
	skill_config.xp_per_level = steps
	return skill_config


static func build_stackable(item_id: String) -> StackableItemDef:
	var stackable := StackableItemDef.new()
	stackable.id = item_id
	stackable.display_name = item_id
	stackable.icon_ref = item_id
	return stackable


static func build_equipment(item_id: String) -> GridEquipmentItemDef:
	var equipment := GridEquipmentItemDef.new()
	equipment.id = item_id
	equipment.display_name = item_id
	equipment.icon_ref = item_id
	equipment.equipment_slot = GridEquipmentItemDef.EquipmentSlot.HEAD
	equipment.shape = ItemShape.from_rows(PackedStringArray(["XX", "XX"]))
	equipment.stats = StatBlock.with_values({Stats.StatKey.MAX_HP: 5.0})
	return equipment


static func build_smelting_recipe(
	recipe_id: String, output_item_id: String, input_item_id: String
) -> SmeltingRecipeDef:
	var recipe := SmeltingRecipeDef.new()
	recipe.id = recipe_id
	recipe.output_item_id = output_item_id
	recipe.required_level = 1
	recipe.xp_reward = 10
	recipe.inputs = [RecipeInput.create(input_item_id, 2)]
	return recipe


static func build_smithing_recipe(
	recipe_id: String, output_item_id: String, input_item_id: String
) -> SmithingRecipeDef:
	var recipe := SmithingRecipeDef.new()
	recipe.id = recipe_id
	recipe.output_item_id = output_item_id
	recipe.required_level = 1
	recipe.xp_reward = 30
	recipe.inputs = [RecipeInput.create(input_item_id, 3)]
	return recipe
