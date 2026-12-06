extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier v2, Abschnitt 4): die Kosten der Rahmen. Erwartung aus den
# Tabellen des PRDs, nicht aus den Configs: Kosten je Gruppe (Klein 10 Barren, Mehrfach 15, Groß
# inklusive Keilrahmen 20). Freischalt-Level und XP gibt es nicht mehr (Daniel, 06.12.2026): Alle
# 19 Rahmen sind ohne Voraussetzung herstellbar.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"

const EXPECTED_FRAME_IDS: Array[String] = [
	"copper_setting_frame",
	"copper_rail_frame",
	"copper_rod_frame",
	"copper_wedge_frame",
	"copper_angle_frame",
	"copper_octagon_frame",
	"copper_double_setting_frame",
	"copper_zigzag_frame",
	"copper_tee_frame",
	"copper_boot_frame",
	"copper_cross_frame",
	"copper_bar_frame",
	"copper_diagonal_double_setting_frame",
	"copper_crystal_frame",
	"copper_triple_setting_frame",
	"copper_stairs_frame",
	"copper_chest_and_ring_frame",
	"copper_pillar_frame",
	"copper_lightning_frame",
]

# Gruppe -> Kupferbarren.
const EXPECTED_COST: Dictionary[FrameDef.CatalogGroup, int] = {
	FrameDef.CatalogGroup.SMALL: 10,
	FrameDef.CatalogGroup.MULTI: 15,
	FrameDef.CatalogGroup.LARGE: 20,
}

var _content: GameContent


func before_all() -> void:
	_content = load(GAME_CONTENT_PATH) as GameContent


func _recipe_for_frame(frame_id: String) -> JewelcraftingRecipeDef:
	for recipe in _content.jewelcrafting_recipes:
		if recipe.output_item_id == frame_id:
			return recipe
	return null


func test_every_frame_has_a_recipe_without_any_requirement() -> void:
	assert_eq(EXPECTED_FRAME_IDS.size(), 19)
	assert_eq(_content.jewelcrafting_recipes.size(), 19)
	for frame_id in EXPECTED_FRAME_IDS:
		var recipe := _recipe_for_frame(frame_id)
		assert_not_null(recipe, frame_id)
		if recipe != null:
			assert_null(recipe.unlock_requirement, frame_id)
			assert_false(recipe.is_locked, frame_id)


func test_every_frame_costs_by_its_catalog_group() -> void:
	for frame_id in EXPECTED_FRAME_IDS:
		var recipe := _recipe_for_frame(frame_id)
		if recipe == null:
			continue
		var frame := (_content.get_item(frame_id) as GridEquipmentItemDef).frame
		assert_eq(recipe.inputs.size(), 1, frame_id)
		assert_eq(recipe.inputs[0].item_id, "ingot_copper", frame_id)
		assert_eq(recipe.inputs[0].quantity, EXPECTED_COST[frame.catalog_group], frame_id)


func test_the_wedge_frame_belongs_to_the_large_group_and_costs_20_ingots() -> void:
	var recipe := _recipe_for_frame("copper_wedge_frame")

	assert_eq(
		(_content.get_item("copper_wedge_frame") as GridEquipmentItemDef).frame.catalog_group,
		FrameDef.CatalogGroup.LARGE
	)
	assert_eq(recipe.inputs[0].quantity, 20)
