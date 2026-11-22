extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier): `FrameDef` macht ein Item zum Rahmen, der Kupferne Keilrahmen
# (`copper_wedge_frame`) ist der erste: 11 Rahmenfelder, 9 Bonusfelder (PRD, Abschnitt 7). Die Boni
# hängen seit PRD_Rahmen_Umrandung am gewürfelten Typ (test_frame_type_config.gd).

const WEDGE_PATH: String = "res://src/config/items/copper_wedge_frame.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _wedge() -> GridEquipmentItemDef:
	return load(WEDGE_PATH) as GridEquipmentItemDef


func test_the_wedge_frame_is_valid() -> void:
	assert_eq(_wedge().validate(), [] as Array[String])


func test_the_wedge_frame_has_the_values_of_the_prd() -> void:
	var wedge := _wedge()

	assert_eq(wedge.id, "copper_wedge_frame")
	assert_eq(wedge.display_name, "Kupferner Keilrahmen")
	assert_eq(wedge.equipment_slot, GridEquipmentItemDef.EquipmentSlot.FRAME)
	assert_eq(wedge.shape.get_cells().size(), 11)
	assert_eq(wedge.shape.get_bonus_cells().size(), 9)


func test_the_wedge_frame_gives_no_stats_by_itself() -> void:
	assert_eq(_wedge().stats.validate(), [] as Array[String])
	assert_eq(_wedge().stats.max_hp, 0.0)
	assert_eq(_wedge().stats.attack_damage, 0.0)


func test_the_game_content_with_the_wedge_frame_is_valid() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent

	assert_true(content.get_item("copper_wedge_frame") is GridEquipmentItemDef)
	assert_eq(content.validate(), [] as Array[String])


func test_the_default_frame_is_valid() -> void:
	assert_eq(FrameDef.new().validate(), [] as Array[String])


func test_a_frame_without_bonus_cells_in_its_shape_is_rejected() -> void:
	var item := _wedge().duplicate(true) as GridEquipmentItemDef
	item.shape = ItemShape.from_rows(PackedStringArray(["XX", "XX"]))

	assert_string_contains("\n".join(item.validate()), "keine Bonusfelder")


func test_bonus_cells_without_a_frame_are_rejected() -> void:
	var item := _wedge().duplicate(true) as GridEquipmentItemDef
	item.frame = null

	assert_string_contains("\n".join(item.validate()), "frame fehlt")


func test_an_open_frame_is_reported_with_the_item() -> void:
	var item := _wedge().duplicate(true) as GridEquipmentItemDef
	item.shape = ItemShape.from_rows(PackedStringArray(["XXX", "XOO", "XXX"]))

	assert_string_contains("\n".join(item.validate()), "offen")


func test_the_frame_slot_has_a_german_label() -> void:
	assert_eq(EquipmentSlotLabels.get_label(GridEquipmentItemDef.EquipmentSlot.FRAME), "Rahmen")
