extends GutTest

# Neu (PRD Inventar 5.5, Regel 8): die echte Juwelier-Station (`station_jeweler.tres`) und
# `JewelerUiConfig` mit ihrer Selbstprüfung.

const JEWELER_PATH: String = "res://src/config/items/station_jeweler.tres"
const JEWELER_UI_PATH: String = "res://src/config/jeweler_ui_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_the_real_station_is_valid_with_two_compartments_and_no_additive() -> void:
	var station := load(JEWELER_PATH) as StationItemDef

	assert_eq(station.validate(), [] as Array[String])
	assert_eq(station.station_type, StationItemDef.StationType.JEWELER)
	assert_eq(station.compartments.size(), 2)
	assert_null(station.get_compartment_by_role(StationCompartmentDef.Role.ADDITIVE))


func test_the_real_station_has_the_sizes_and_filters_of_the_prd() -> void:
	var station := load(JEWELER_PATH) as StationItemDef
	var input := station.get_compartment_by_role(StationCompartmentDef.Role.INPUT)
	var output := station.get_compartment_by_role(StationCompartmentDef.Role.OUTPUT)

	assert_eq(station.get_shape().get_cells().size(), 9, "3 x 3 Felder")
	assert_eq(input.container_def.size, Vector2i(2, 2))
	assert_eq(
		input.container_def.accepted_item_ids,
		["ingot_copper", "ingot_iron", "ingot_mithril"] as Array[String]
	)
	assert_eq(output.container_def.size, Vector2i(7, 6))


func test_every_jeweler_output_fits_into_the_output_compartment() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var station := load(JEWELER_PATH) as StationItemDef
	var output := station.get_compartment_by_role(StationCompartmentDef.Role.OUTPUT)
	var container := ItemContainer.create(output.container_def, [] as Array[GridItemEntry])
	var id_source := InstanceIdSource.create("stack", 0)

	for recipe in content.jewelcrafting_recipes:
		var insertion := container.insert_entry(
			GridItemEntry.create("probe", recipe.output_item_id, 0, 0, 0), content, id_source
		)
		assert_eq(insertion.leftover_count, 0, recipe.output_item_id)


func test_the_real_content_is_valid_with_the_jeweler() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_not_null(content.get_item("station_jeweler"))


func test_the_real_ui_config_is_valid() -> void:
	var config := load(JEWELER_UI_PATH) as JewelerUiConfig

	assert_eq(config.validate(), [] as Array[String])


func test_the_ui_config_needs_its_placeholders() -> void:
	var config := JewelerUiConfig.new()
	config.stock_format = "ohne Platzhalter"
	config.filled_format = "ohne Menge"
	config.crafted_frame_format = ""
	config.craft_format = "Herstellen"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "stock_format")
	assert_string_contains(problems, "filled_format")
	assert_string_contains(problems, "crafted_frame_format")
	assert_string_contains(problems, "craft_format braucht")
