extends GutTest

# Die Config der Meta-Progression (seit 15.11.2026 nur noch das Reset-Verhalten; die
# Account-Meilensteine sind entfallen, Level und Baum stehen in der `PassiveTreeConfig`).
# Regel 8: Config-Test, der alle `.tres` der Klassen lädt und `validate()` aufruft.

const CONFIG_DIRECTORY: String = "res://src/config"
const CONFIG_PATH: String = "res://src/config/meta/meta_progression_config.tres"


func test_all_meta_progression_config_files_are_valid() -> void:
	for config_class: Script in [MetaProgressionConfig, MetaProgressionResetConfig]:
		var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, config_class)
		assert_gt(all_configs.size(), 0, "Keine .tres der Klasse %s" % config_class)
		for config in all_configs:
			assert_eq(config.call("validate"), [] as Array[String], config.resource_path)


func test_level_and_tree_survive_neither_reset() -> void:
	var reset := (load(CONFIG_PATH) as MetaProgressionConfig).reset

	assert_false(reset.level_survives_soft_reset)
	assert_false(reset.level_survives_hard_reset)


func test_a_missing_reset_config_is_reported() -> void:
	assert_eq(
		MetaProgressionConfig.new().validate(),
		["reset fehlt.", "vocations fehlt."] as Array[String]
	)
