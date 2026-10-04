extends GutTest

# Neu, ohne TS-Vorlage (Beschluss 23): Der Debug-Item-Geber gibt Rohstoffe und Barren, damit
# Schmelze und Schmiede vor dem Dungeon testbar sind. Wie viel ein Klick gibt, ist ein Spielwert
# und steht in dieser Config (Regel 8), nicht in der Szene.
#
# Regel 8: Config-Test, der alle `.tres` der Klasse lädt und `validate()` aufruft.

const CONFIG_DIRECTORY: String = "res://src/config"
const GIVER_CONFIG_PATH: String = "res://src/config/debug_item_giver_config.tres"


func test_all_debug_item_giver_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DebugItemGiverConfig)

	assert_gt(all_configs.size(), 0, "Keine DebugItemGiverConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		var problems := (config as DebugItemGiverConfig).validate()
		assert_eq(problems, [] as Array[String], config.resource_path)


func test_the_real_config_gives_ten_items_per_click() -> void:
	# Zehn Kupfererz sind genau ein Kupferbarren (recipes.config.ts).
	var config := load(GIVER_CONFIG_PATH) as DebugItemGiverConfig
	assert_not_null(
		config, "%s lässt sich nicht als DebugItemGiverConfig laden" % GIVER_CONFIG_PATH
	)
	if config == null:
		return

	assert_eq(config.quantity_per_click, 10)


func test_a_quantity_of_zero_or_less_is_rejected() -> void:
	for quantity: int in [0, -5]:
		var config := DebugItemGiverConfig.new()
		config.quantity_per_click = quantity

		assert_string_contains(" ".join(config.validate()), "quantity_per_click")


func test_a_positive_quantity_is_valid() -> void:
	var config := DebugItemGiverConfig.new()
	config.quantity_per_click = 1

	assert_eq(config.validate(), [] as Array[String])
