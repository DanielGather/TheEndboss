extends GutTest

# Neu, ohne TS-Test: inventoryGrid.config.ts hat in TheIdle keinen eigenen Test. Die Werte (4 x 6,
# 12 x 12, drei Starter-Items) stehen dort als Konstanten ACTIVE_GRID_SIZE, STORAGE_GRID_SIZE und
# STARTER_STORAGE_ITEM_IDS. Dass die Starter-Items Ausrüstung sind und jede Form ins leere Raster
# passt (validateInventoryGridConfig), prüft `GameContent.validate()`, siehe
# test_game_content_references.gd.

const CONFIG_DIRECTORY: String = "res://src/config"
const INVENTORY_GRID_CONFIG_PATH: String = "res://src/config/inventory_grid_config.tres"


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


func test_all_inventory_grid_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, InventoryGridConfig)

	assert_gt(
		configs.size(), 0, "Keine InventoryGridConfig-.tres unter %s gefunden" % CONFIG_DIRECTORY
	)
	for config in configs:
		assert_eq(
			(config as InventoryGridConfig).validate(), [] as Array[String], config.resource_path
		)


func test_inventory_grid_config_has_the_values_of_the_reference_project() -> void:
	# Erwartung: ACTIVE_GRID_SIZE = 4 x 6 und STORAGE_GRID_SIZE = 12 x 12 in TheIdle
	# (shared/game-rules/inventoryGrid.config.ts). Bewusst anders (Wunsch von Daniel): keine
	# Starter-Items, ein neuer Charakter beginnt mit leerem Lager, und das aktive Raster ist 8 x 6,
	# damit der Keilrahmen des Juwelier (PRD Juwelier) hineinpasst.
	var config := load(INVENTORY_GRID_CONFIG_PATH) as InventoryGridConfig
	assert_not_null(
		config, "%s lässt sich nicht als InventoryGridConfig laden" % INVENTORY_GRID_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.active_grid_size, Vector2i(8, 6))
	assert_eq(config.storage_grid_size, Vector2i(12, 12))
	assert_eq(config.starter_storage_item_ids, [] as Array[String])


func test_the_default_config_is_valid_and_has_no_starter_items() -> void:
	var config := InventoryGridConfig.new()

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.starter_storage_item_ids, [] as Array[String])


func test_a_grid_size_without_columns_or_rows_is_rejected() -> void:
	for invalid_size: Vector2i in [
		Vector2i(0, 6), Vector2i(4, 0), Vector2i(-1, 6), Vector2i(4, -2)
	]:
		var config := InventoryGridConfig.new()
		config.active_grid_size = invalid_size

		_assert_single_problem(config.validate(), "active_grid_size")


func test_the_storage_size_is_checked_like_the_active_size() -> void:
	var config := InventoryGridConfig.new()
	config.storage_grid_size = Vector2i(0, 0)

	_assert_single_problem(config.validate(), "storage_grid_size")


func test_a_blank_starter_item_id_is_rejected() -> void:
	var config := InventoryGridConfig.new()
	config.starter_storage_item_ids = ["gear_head", ""] as Array[String]

	_assert_single_problem(config.validate(), "starter_storage_item_ids[1]")


func test_the_same_starter_item_may_be_listed_twice() -> void:
	# Die Instanz-ID enthält den Index (`starter-<index>-<item_id>`), doppelte Einträge sind erlaubt.
	var config := InventoryGridConfig.new()
	config.starter_storage_item_ids = ["gear_head", "gear_head"] as Array[String]

	assert_eq(config.validate(), [] as Array[String])


func test_the_size_of_each_grid_is_found_by_its_name() -> void:
	var config := InventoryGridConfig.new()
	config.active_grid_size = Vector2i(3, 5)
	config.storage_grid_size = Vector2i(7, 9)

	assert_eq(config.get_grid_size(GridLayouts.GridName.ACTIVE), Vector2i(3, 5))
	assert_eq(config.get_grid_size(GridLayouts.GridName.STORAGE), Vector2i(7, 9))


func test_mirroring_is_allowed_by_default() -> void:
	assert_true(InventoryGridConfig.new().allow_mirror)
