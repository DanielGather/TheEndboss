extends GutTest

# Neu (PRD Inventar 5.3, Regel 8): `ForgeAdditiveDef`, `ForgeConfig`, `ForgeUiConfig` und die echte
# Schmiede samt Zusätzen.

const FORGE_PATH: String = "res://src/config/items/station_forge.tres"
const FORGE_CONFIG_PATH: String = "res://src/config/forge_config.tres"
const FORGE_UI_PATH: String = "res://src/config/forge_ui_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _additive(item_id: String, good: float) -> ForgeAdditiveDef:
	var additive := ForgeAdditiveDef.new()
	additive.item_id = item_id
	additive.good_chance = good
	return additive


func test_an_additive_with_sane_chances_is_valid() -> void:
	assert_eq(_additive("", 0.5).validate(), [] as Array[String])


func test_chances_over_one_together_are_refused() -> void:
	var additive := _additive("", 0.7)
	additive.fine_chance = 0.4

	assert_string_contains(" ".join(additive.validate()), "übersteigen")


func test_a_chance_outside_zero_to_one_is_refused() -> void:
	var additive := _additive("", 1.5)

	assert_false(additive.validate().is_empty())


func test_the_config_needs_the_entry_without_additive() -> void:
	var config := ForgeConfig.new()
	config.additives = [_additive("bone_dust", 0.1)]

	assert_string_contains(" ".join(config.validate()), "kein Zusatz")


func test_the_config_refuses_double_additives() -> void:
	var config := ForgeConfig.new()
	config.additives = [_additive("", 0.1), _additive("", 0.2)]

	assert_string_contains(" ".join(config.validate()), "doppelt")


func test_the_real_config_is_valid_and_lists_both_additives() -> void:
	var config := load(FORGE_CONFIG_PATH) as ForgeConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.get_additive_item_ids(), ["bone_dust", "spirit_essence"] as Array[String])


func test_the_real_forge_has_the_sizes_and_filters_of_the_prd() -> void:
	var forge := load(FORGE_PATH) as StationItemDef

	assert_eq(forge.validate(), [] as Array[String])
	assert_eq(forge.station_type, StationItemDef.StationType.FORGE)
	assert_eq(forge.get_shape().get_cells().size(), 9, "3 x 3 Felder")
	var input := forge.get_compartment_by_role(StationCompartmentDef.Role.INPUT)
	var output := forge.get_compartment_by_role(StationCompartmentDef.Role.OUTPUT)
	assert_eq(input.container_def.size, Vector2i(2, 2))
	# PRD Essenzen 4: kein Zusatzfach mehr, der Zusatz kommt aus Taschen und Lager.
	assert_null(forge.get_compartment_by_role(StationCompartmentDef.Role.ADDITIVE))
	assert_eq(output.container_def.size, Vector2i(4, 4))
	assert_eq(
		output.container_def.accepted_categories,
		[ItemCategory.Kind.GEAR] as Array[ItemCategory.Kind]
	)


func test_the_real_content_is_valid_with_the_forge() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_not_null(content.forge_config)


func test_the_additives_are_materials_with_the_stack_sizes_of_the_prd() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq((content.get_item("bone_dust") as StackableItemDef).stack_max, 20)
	assert_eq((content.get_item("spirit_essence") as StackableItemDef).stack_max, 10)


func test_the_real_ui_config_is_valid_and_has_the_texts_of_the_prd() -> void:
	var config := load(FORGE_UI_PATH) as ForgeUiConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.fill_button_text, "Barren einfüllen")
	assert_eq(config.forge_format, "Schmieden · {cost}")
	assert_eq(config.empty_button_text, "Fertiges → Lager")


func test_the_ui_config_needs_its_placeholders() -> void:
	var config := ForgeUiConfig.new()
	config.stock_format = "Barren"
	config.filled_format = "eingefüllt"

	var problems := " ".join(config.validate())

	assert_string_contains(problems, "stock_format braucht den Platzhalter {ingots}")
	assert_string_contains(problems, "filled_format")
