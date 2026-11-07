extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 4): Freischalt-Level, Kosten und XP der Rahmen.
# Erwartung aus den Tabellen des PRDs, nicht aus den Configs: Kosten und XP je Gruppe (Klein 10
# Barren / 25 XP, Mehrfach 15 / 35, Groß inklusive Keilrahmen 20 / 60) und das Level je Rahmen.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

# Rahmen-ID -> benötigtes Juwelier-Level.
const EXPECTED_LEVELS: Dictionary[String, int] = {
	"copper_setting_frame": 1,
	"copper_rail_frame": 1,
	"copper_rod_frame": 1,
	"copper_wedge_frame": 1,
	"copper_angle_frame": 2,
	"copper_octagon_frame": 2,
	"copper_double_setting_frame": 3,
	"copper_zigzag_frame": 3,
	"copper_tee_frame": 4,
	"copper_boot_frame": 4,
	"copper_cross_frame": 5,
	"copper_bar_frame": 5,
	"copper_diagonal_double_setting_frame": 7,
	"copper_crystal_frame": 7,
	"copper_triple_setting_frame": 9,
	"copper_stairs_frame": 9,
	"copper_chest_and_ring_frame": 11,
	"copper_pillar_frame": 11,
	"copper_lightning_frame": 13,
}

# Gruppe -> [Kupferbarren, XP].
const EXPECTED_COST_AND_XP: Dictionary[FrameDef.CatalogGroup, Array] = {
	FrameDef.CatalogGroup.SMALL: [10, 25],
	FrameDef.CatalogGroup.MULTI: [15, 35],
	FrameDef.CatalogGroup.LARGE: [20, 60],
}

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _recipe_for_frame(frame_id: String) -> JewelcraftingRecipeDef:
	for recipe in _content.jewelcrafting_recipes:
		if recipe.output_item_id == frame_id:
			return recipe
	return null


func test_every_frame_unlocks_at_the_level_of_the_prd() -> void:
	assert_eq(EXPECTED_LEVELS.size(), 19)
	for frame_id in EXPECTED_LEVELS:
		var recipe := _recipe_for_frame(frame_id)
		assert_not_null(recipe, frame_id)
		if recipe != null:
			assert_eq(recipe.required_level, EXPECTED_LEVELS[frame_id], frame_id)


func test_every_frame_costs_and_gives_by_its_catalog_group() -> void:
	for frame_id in EXPECTED_LEVELS:
		var recipe := _recipe_for_frame(frame_id)
		if recipe == null:
			continue
		var frame := (_content.get_item(frame_id) as GridEquipmentItemDef).frame
		var expected: Array = EXPECTED_COST_AND_XP[frame.catalog_group]
		assert_eq(recipe.inputs.size(), 1, frame_id)
		assert_eq(recipe.inputs[0].item_id, "ingot_copper", frame_id)
		assert_eq(recipe.inputs[0].quantity, expected[0], frame_id)
		assert_eq(recipe.xp_reward, expected[1], frame_id)


func test_the_wedge_frame_belongs_to_the_large_group_and_costs_20_ingots() -> void:
	var recipe := _recipe_for_frame("copper_wedge_frame")

	assert_eq(
		(_content.get_item("copper_wedge_frame") as GridEquipmentItemDef).frame.catalog_group,
		FrameDef.CatalogGroup.LARGE
	)
	assert_eq(recipe.inputs[0].quantity, 20)
	assert_eq(recipe.xp_reward, 60)


func test_levels_14_to_20_stay_free_for_later_frames() -> void:
	for recipe in _content.jewelcrafting_recipes:
		assert_lt(recipe.required_level, 14, recipe.id)
