extends GutTest

# Zu test_inventory_grid_ui_config.gd: die Selbstprüfung von `InventoryGridUiConfig` (Regel 8).
# Eine Zeile je Ablehnungsfall: Maße größer als 0, Rahmen nicht negativ, Deckkraft in (0, 1], eine
# sichtbare Vorschau und jeder Text gesetzt mit den Platzhaltern, die der Code einsetzt.


func _valid_config() -> InventoryGridUiConfig:
	return InventoryGridUiConfig.new()


func _problems_text(config: InventoryGridUiConfig) -> String:
	return " ".join(config.validate())


func test_a_size_of_zero_or_less_is_rejected() -> void:
	for property_name: String in [
		"cell_size_px", "drag_icon_size_px", "cell_icon_size_px", "tooltip_icon_size_px"
	]:
		for bad_size: int in [0, -1]:
			var config := _valid_config()
			config.set(property_name, bad_size)

			assert_string_contains(_problems_text(config), property_name)


func test_a_negative_frame_width_is_rejected() -> void:
	for property_name: String in [
		"grid_border_width_px",
		"grid_line_width_px",
		"tile_border_width_px",
		"upgrade_badge_outline_px",
		"upgrade_badge_inset_px"
	]:
		var config := _valid_config()
		config.set(property_name, -1)

		assert_string_contains(_problems_text(config), property_name)


func test_a_frame_width_of_zero_is_accepted() -> void:
	var config := _valid_config()
	config.grid_border_width_px = 0
	config.grid_line_width_px = 0
	config.tile_border_width_px = 0

	assert_eq(config.validate(), [] as Array[String])


func test_an_opacity_outside_zero_to_one_is_rejected() -> void:
	for opacity: float in [-0.1, 0.0, 1.1]:
		var config := _valid_config()
		config.dragged_opacity = opacity

		assert_string_contains(_problems_text(config), "dragged_opacity")


func test_an_opacity_of_one_is_accepted() -> void:
	var config := _valid_config()
	config.dragged_opacity = 1.0

	assert_eq(config.validate(), [] as Array[String])


func test_a_badge_font_size_of_zero_is_rejected() -> void:
	var config := _valid_config()
	config.upgrade_badge_font_size_px = 0

	assert_string_contains(_problems_text(config), "upgrade_badge_font_size_px")


func test_an_empty_text_is_rejected() -> void:
	for property_name: String in [
		"active_grid_title",
		"storage_grid_title",
		"no_stats_text",
		"hint_format",
		"move_failed_format"
	]:
		var config := _valid_config()
		config.set(property_name, "  ")

		assert_string_contains(_problems_text(config), property_name)


func test_a_hint_without_a_key_placeholder_is_rejected() -> void:
	var config := _valid_config()
	config.hint_format = "Item ziehen und mit R drehen."

	assert_string_contains(_problems_text(config), "hint_format")


func test_a_move_failed_text_without_a_reason_placeholder_is_rejected() -> void:
	var config := _valid_config()
	config.move_failed_format = "Verschieben fehlgeschlagen."

	assert_string_contains(_problems_text(config), "move_failed_format")


func test_an_invisible_color_is_rejected() -> void:
	# Eine Vorschau mit Deckkraft 0 wäre unsichtbar: Der Spieler sähe nicht, ob das Item passt.
	for property_name: String in ["preview_valid_color", "preview_invalid_color"]:
		var config := _valid_config()
		config.set(property_name, Color(1, 1, 1, 0))

		assert_string_contains(_problems_text(config), property_name)


func test_a_mirror_hint_without_a_key_placeholder_is_rejected() -> void:
	var config := _valid_config()
	config.mirror_hint_format = " Mit F spiegeln."

	assert_string_contains(_problems_text(config), "mirror_hint_format")


func test_a_label_size_of_zero_is_rejected() -> void:
	for property_name: String in [
		"label_font_size_px", "label_single_cell_font_size_px", "short_label_max_cells"
	]:
		var config := _valid_config()
		config.set(property_name, 0)

		assert_string_contains(_problems_text(config), property_name)


func test_a_duration_of_zero_is_rejected() -> void:
	for property_name: String in ["window_flash_duration_s", "toast_duration_s", "toast_fade_s"]:
		var config := _valid_config()
		config.set(property_name, 0.0)

		assert_string_contains(_problems_text(config), property_name)


func test_the_new_texts_need_their_placeholders() -> void:
	var cases: Dictionary[String, String] = {
		"occupancy_format": "Belegt",
		"tooltip_category_format": "{category}",
		"open_mode_button_format": "Öffnen",
		"window_location_format": "in",
	}
	for property_name in cases:
		var config := _valid_config()
		config.set(property_name, cases[property_name])

		assert_string_contains(_problems_text(config), property_name)


func test_the_category_text_follows_the_equipment_slot() -> void:
	var config := _valid_config()
	var item := GridEquipmentItemDef.new()
	var expected_texts: Dictionary[GridEquipmentItemDef.EquipmentSlot, String] = {
		GridEquipmentItemDef.EquipmentSlot.HEAD: config.category_gear_text,
		GridEquipmentItemDef.EquipmentSlot.FEET: config.category_gear_text,
		GridEquipmentItemDef.EquipmentSlot.NECK: config.category_jewel_text,
		GridEquipmentItemDef.EquipmentSlot.RING: config.category_jewel_text,
		GridEquipmentItemDef.EquipmentSlot.FRAME: config.category_frame_text,
	}
	for equipment_slot in expected_texts:
		item.equipment_slot = equipment_slot

		assert_eq(config.get_category_text(item), expected_texts[equipment_slot])
