extends GutTest

# Neu (PRD Inventar 5.1, 5.2, 7.1): `StationItemDef` (Station mit Form und Fächern),
# `StationCompartmentDef` (ein Fach), `SmelterConfig` (Glutkohle) und der echte Schmelzofen samt
# Glutkohle (Regel 8: Selbstprüfung an Objekten im Speicher, dazu die echten `.tres`).

const SMELTER_PATH: String = "res://src/config/items/station_smelter.tres"
const SMELTER_CONFIG_PATH: String = "res://src/config/smelter_config.tres"
const COAL_PATH: String = "res://src/config/items/glow_coal.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _compartment(id: String, role: StationCompartmentDef.Role) -> StationCompartmentDef:
	var compartment := StationCompartmentDef.new()
	compartment.id = id
	compartment.caption = "Fach"
	compartment.role = role
	compartment.container_def = ContainerTestContent.build_def(Vector2i(3, 2))
	return compartment


func _station() -> StationItemDef:
	var station := StationItemDef.new()
	station.id = "station"
	station.display_name = "Ofen"
	station.icon_ref = "station"
	station.shape = ItemShape.from_rows(PackedStringArray(["XXXX", "XXXX", "XXXX"]))
	station.compartments = [
		_compartment("input", StationCompartmentDef.Role.INPUT),
		_compartment("output", StationCompartmentDef.Role.OUTPUT),
	]
	return station


func test_a_valid_station_has_no_problems() -> void:
	assert_eq(_station().validate(), [] as Array[String])


func test_a_station_needs_shape_and_compartments() -> void:
	var station := _station()
	station.shape = null
	station.compartments = []

	var problems := " ".join(station.validate())

	assert_string_contains(problems, "shape")
	assert_string_contains(problems, "compartments")


func test_a_station_refuses_double_compartment_names() -> void:
	var station := _station()
	station.compartments.append(_compartment("input", StationCompartmentDef.Role.ADDITIVE))

	assert_string_contains(" ".join(station.validate()), "doppelt")


func test_a_compartment_needs_a_name_without_a_slash_and_a_container() -> void:
	var compartment := _compartment("a/b", StationCompartmentDef.Role.INPUT)
	compartment.container_def = null

	var problems := " ".join(compartment.validate())

	assert_string_contains(problems, "darf kein")
	assert_string_contains(problems, "container_def")


func test_a_compartment_must_not_take_bags() -> void:
	var compartment := _compartment("input", StationCompartmentDef.Role.INPUT)
	compartment.container_def = ContainerTestContent.build_def(Vector2i(2, 2), [], [], true)

	assert_string_contains(" ".join(compartment.validate()), "keine Taschen")


func test_the_output_takes_no_quick_moves_and_the_others_do() -> void:
	assert_false(_compartment("o", StationCompartmentDef.Role.OUTPUT).accepts_quick_move())
	assert_true(_compartment("i", StationCompartmentDef.Role.INPUT).accepts_quick_move())
	assert_true(_compartment("a", StationCompartmentDef.Role.ADDITIVE).accepts_quick_move())


func test_a_station_finds_its_compartments_by_name_and_role() -> void:
	var station := _station()

	assert_eq(station.get_compartment("output").role, StationCompartmentDef.Role.OUTPUT)
	assert_null(station.get_compartment("nope"))
	assert_eq(station.get_compartment_by_role(StationCompartmentDef.Role.INPUT).id, "input")
	assert_null(station.get_compartment_by_role(StationCompartmentDef.Role.ADDITIVE))


func test_a_station_is_a_container_item_for_the_filters() -> void:
	assert_eq(ItemCategory.of(_station()), ItemCategory.Kind.STATION)
	assert_true(ItemCategory.is_container_kind(ItemCategory.Kind.STATION))


func test_the_smelter_config_checks_itself() -> void:
	var smelter_config := SmelterConfig.new()
	assert_eq(smelter_config.validate(), [] as Array[String])

	smelter_config.coal_ore_saving = 0
	smelter_config.coal_per_ingot = 0
	smelter_config.coal_item_id = ""

	assert_eq(smelter_config.validate().size(), 3)


func test_the_real_smelter_has_the_sizes_and_filters_of_the_prd() -> void:
	var smelter := load(SMELTER_PATH) as StationItemDef

	assert_eq(smelter.validate(), [] as Array[String])
	assert_eq(smelter.get_shape().get_cells().size(), 12, "4 x 3 Felder")
	var input := smelter.get_compartment_by_role(StationCompartmentDef.Role.INPUT)
	var additive := smelter.get_compartment_by_role(StationCompartmentDef.Role.ADDITIVE)
	var output := smelter.get_compartment_by_role(StationCompartmentDef.Role.OUTPUT)
	assert_eq(input.container_def.size, Vector2i(3, 2))
	assert_eq(additive.container_def.size, Vector2i(2, 1))
	assert_eq(output.container_def.size, Vector2i(3, 2))
	assert_eq(additive.container_def.accepted_item_ids, ["glow_coal"] as Array[String])


func test_the_real_smelter_config_and_coal_are_valid_and_match_the_prd() -> void:
	var smelter_config := load(SMELTER_CONFIG_PATH) as SmelterConfig
	var coal := load(COAL_PATH) as StackableItemDef

	assert_eq(smelter_config.validate(), [] as Array[String])
	assert_eq(smelter_config.coal_ore_saving, 3, "10 Erz -> 7 Erz")
	assert_eq(smelter_config.coal_per_ingot, 1)
	assert_eq(coal.id, smelter_config.coal_item_id)
	assert_eq(coal.stack_max, 20)


func test_the_real_game_content_knows_the_smelter_as_a_starter_station() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_eq(content.validate(), [] as Array[String])
	assert_eq(
		content.inventory_grid_config.starter_station_item_ids,
		["station_smelter", "station_forge", "station_jeweler"] as Array[String]
	)
	assert_true(content.get_item_shapes_by_item_id().has("station_smelter"))


func test_a_starter_station_that_is_no_station_is_a_content_problem() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate()
	content.inventory_grid_config = (
		content.inventory_grid_config.duplicate() as InventoryGridConfig
	)
	content.inventory_grid_config.starter_station_item_ids = ["ingot_copper"] as Array[String]

	assert_string_contains(" ".join(content.validate()), "keine Station")
