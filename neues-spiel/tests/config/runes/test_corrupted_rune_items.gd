extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.6, Etappe 5): Eine verderbte Rune ist im Lager ein
# eigenes, nicht stapelbares Item (`CorruptedRuneItemDef`, Muster `RelicItemDef`). Es entsteht je
# Rune und Stufe bis `RuneConfig.max_item_level` aus dem Katalog.

var _content: GameContent
var _catalog: RuneCatalog


func before_all() -> void:
	_content = SaveFixture.load_content()
	_catalog = _content.runes


func _item(rune_id: StringName, level: int) -> CorruptedRuneItemDef:
	return _catalog.get_corrupted_item(CorruptedRuneItemDef.item_id_for(rune_id, level))


func test_every_support_rune_has_a_corrupted_item_up_to_the_highest_item_level() -> void:
	for rune in _catalog.support_runes:
		for level in range(1, _catalog.config.max_item_level + 1):
			var item := _item(rune.id, level)
			assert_not_null(item, "%s %d" % [rune.id, level])
			if item != null:
				assert_eq(item.support_rune, rune)
				assert_eq(item.level, level)
		assert_null(_item(rune.id, _catalog.config.max_item_level + 1))
	assert_null(_catalog.get_corrupted_item("corrupted_rune_fireball_1"), "keine Fertigkeits-Rune")


func test_the_item_is_named_after_the_rune_and_its_level() -> void:
	var item := _item(&"pierce", 4)

	assert_eq(_catalog.config.corrupted_item_name_format, "Verderbte Rune: {name} (Stufe {level})")
	assert_eq(item.id, "corrupted_rune_pierce_4")
	assert_eq(item.display_name, "Verderbte Rune: %s (Stufe 4)" % item.support_rune.display_name)
	assert_eq(item.short_name, item.support_rune.display_name)
	assert_eq(item.color, item.support_rune.accent_color)


func test_the_item_shows_the_picture_of_the_rune_also_on_level_four() -> void:
	var icons := load("res://src/config/item_icon_config.tres") as ItemIconConfig
	for level in range(1, _catalog.config.max_item_level + 1):
		var item := _item(&"heavy_ember", level)
		assert_not_null(icons.get_icon(item.icon_ref), "Stufe %d" % level)
	assert_eq(_item(&"heavy_ember", 4).icon_ref, RuneItemDef.support_item_id(&"heavy_ember", 3))


func test_the_item_is_a_single_piece_of_one_cell() -> void:
	var item := _item(&"pierce", 2)
	var as_item: ItemDef = item

	assert_false(as_item is StackableItemDef, "nicht stapelbar")
	assert_eq(item.get_shape().get_cells().size(), 1)
	assert_eq(item.validate(), [] as Array[String])
	assert_eq(ItemCategory.of(item), ItemCategory.Kind.MATERIAL, "wie die Runen-Stapel")


func test_the_content_knows_the_item_and_its_shape() -> void:
	var item_id := CorruptedRuneItemDef.item_id_for(&"burst", 4)

	assert_true(_content.get_item(item_id) is CorruptedRuneItemDef)
	assert_true(_content.get_item_shapes_by_item_id().has(item_id))
	assert_true(_content.get_item("rune_burst_3") is RuneItemDef, "die Stapel bleiben")


func test_the_item_ids_of_the_stacks_stay_without_the_corrupted_items() -> void:
	for item_id in _catalog.get_item_ids():
		assert_false(item_id.begins_with(CorruptedRuneItemDef.ID_PREFIX), item_id)


func test_the_storage_takes_the_item_and_the_active_grid_does_not() -> void:
	var item := _item(&"pierce", 3)
	var grid_config := _content.inventory_grid_config

	assert_true(grid_config.get_container_def(GridLayouts.GridName.STORAGE).accepts(item))
	assert_false(grid_config.get_container_def(GridLayouts.GridName.ACTIVE).accepts(item))


func test_a_name_format_without_placeholders_is_reported() -> void:
	var config := _catalog.config.duplicate() as RuneConfig
	config.corrupted_item_name_format = "Verderbt"

	assert_false(config.validate().is_empty())


func test_a_reference_figure_may_carry_a_rune_up_to_the_highest_item_level() -> void:
	var content := _content.duplicate() as GameContent
	content.balancing = _content.balancing.duplicate() as BalancingLadderConfig
	var figure := ReferenceCharacterDef.new()
	figure.display_name = "Probe"
	figure.staff_item_id = "iron_staff_volley"
	var rune := ReferenceRuneDef.new()
	rune.rune_id = &"pierce"
	figure.support_runes = [rune] as Array[ReferenceRuneDef]
	content.balancing.reference_characters = [figure] as Array[ReferenceCharacterDef]

	rune.level = _catalog.config.max_item_level
	assert_eq(RuneContentCheck.find_problems(content), [] as Array[String])
	rune.level = _catalog.config.max_item_level + 1
	assert_string_contains(" ".join(RuneContentCheck.find_problems(content)), "auf Stufe")
