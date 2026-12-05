extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 5, Etappe 3): Die Quellen der Schwarzglut und das Zerlegen
# stehen in `BlackEmberConfig` (am Runen-Katalog). Die echte .tres ist gültig und trägt die
# Startwerte des PRDs; das Item gibt es als stapelbares Material.

const CONFIG_PATH: String = "res://src/config/runes/black_ember_config.tres"
const ICON_CONFIG_PATH: String = "res://src/config/item_icon_config.tres"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _load() -> BlackEmberConfig:
	return load(CONFIG_PATH) as BlackEmberConfig


func test_the_shipped_config_is_valid_and_hangs_on_the_catalog() -> void:
	var config := _load()

	assert_eq(config.validate(_content.runes), [] as Array[String])
	assert_eq(_content.runes.black_ember, config)
	assert_eq(RuneContentCheck.find_problems(_content), [] as Array[String])


func test_the_shipped_config_has_the_start_values_of_the_prd() -> void:
	var config := _load()

	assert_eq(config.item_id, "black_ember")
	assert_eq([config.boss_min_tier, config.boss_quantity], [3, 1])
	# PRD: ab Stufe 5 zwei; die Bosse haben 4 Stufen, deshalb gibt die höchste zwei (NOTES).
	assert_eq([config.boss_higher_from_tier, config.boss_higher_quantity], [4, 2])
	assert_eq(config.untiered_boss_quantity, 1, "der Archivar (ohne Stufen) gibt 1")
	assert_almost_eq(config.elite_chance, 0.01, 0.00001)
	assert_almost_eq(config.goblin_chance, 0.1, 0.00001)
	assert_eq([config.dismantle_min_level, config.dismantle_quantity], [3, 1])


func test_the_item_is_a_stackable_material_with_icon() -> void:
	var item := _content.get_item("black_ember") as StackableItemDef

	assert_not_null(item)
	assert_eq(item.display_name, "Schwarzglut")
	assert_eq(item.description, "Glut, die nicht wärmt, sondern frisst.")
	assert_eq(ItemCategory.of(item), ItemCategory.Kind.MATERIAL)
	var icons := load(ICON_CONFIG_PATH) as ItemIconConfig
	assert_not_null(icons.get_texture(item.icon_ref), item.icon_ref)


func test_the_accent_color_is_a_dark_crimson() -> void:
	# Regel 14: Dunkelkarmesin – rot überwiegt klar, dunkel, nicht Feuer-Orange.
	var accent := _load().accent_color

	assert_gt(accent.r, accent.g * 3.0)
	assert_gt(accent.r, accent.b * 2.0)
	assert_lt(accent.get_luminance(), 0.35)


func test_invalid_values_are_reported() -> void:
	var config := BlackEmberConfig.new()
	config.item_id = ""
	config.elite_chance = 1.5
	config.goblin_chance = -0.1
	config.boss_min_tier = 0
	config.boss_higher_from_tier = 0
	config.boss_quantity = -1
	config.boss_higher_quantity = -1
	config.untiered_boss_quantity = -1
	config.dismantle_min_level = 4
	config.dismantle_quantity = 0

	var problems := config.validate(_content.runes)

	for field: String in [
		"item_id",
		"elite_chance",
		"goblin_chance",
		"boss_min_tier",
		"boss_higher_from_tier",
		"boss_quantity",
		"boss_higher_quantity",
		"untiered_boss_quantity",
		"dismantle_min_level",
		"dismantle_quantity",
	]:
		assert_true(
			problems.any(func(problem: String) -> bool: return problem.begins_with(field)), field
		)


func test_the_higher_boss_tier_may_not_lie_below_the_first() -> void:
	var config := BlackEmberConfig.new()
	config.boss_min_tier = 4
	config.boss_higher_from_tier = 3

	assert_eq(config.validate(_content.runes).size(), 1)


func test_the_catalog_needs_the_config() -> void:
	var catalog := _content.runes.duplicate() as RuneCatalog
	catalog.black_ember = null

	assert_has(catalog.validate(), "black_ember fehlt.")
