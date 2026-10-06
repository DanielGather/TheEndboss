extends GutTest

# Portiert aus dungeon-dev.config.ts (DUNGEON_DEV_CONFIG, TheIdle, features/dungeon/config/), ohne
# TS-Test (die Referenz hat keinen). Nur zum lokalen Testen: `disabledAbilityIds` schaltet
# Fähigkeiten ab, `startingXp` vergibt EXP zum Start. Beides steht in der Referenz leer
# ("NICHT für den Release befüllt lassen") und wirkt hier nur im Debug-Build
# (`OS.is_debug_build()`, Regel 10). Die Domain ruft `OS` nicht selbst auf (Regel 5): Der Aufrufer
# gibt den Wert als `is_debug_build` mit. Config-Test nach Regel 8 plus die Werte der Referenz.

const CONFIG_DIRECTORY: String = "res://src/config/dungeon"
const CONFIG_PATH: String = "res://src/config/dungeon/dungeon_dev_config.tres"


func _build_config() -> DungeonDevConfig:
	var config := DungeonDevConfig.new()
	config.disabled_ability_ids = (
		[DungeonAbility.Id.FIREBALL, DungeonAbility.Id.METEOR_SHOWER] as Array[DungeonAbility.Id]
	)
	config.starting_xp = 50
	return config


func test_all_dev_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, DungeonDevConfig)

	assert_gt(all_configs.size(), 0, "Keine DungeonDevConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(
			(config as DungeonDevConfig).validate(), [] as Array[String], config.resource_path
		)


func test_the_real_config_disables_nothing_and_gives_no_starting_xp() -> void:
	# DUNGEON_DEV_CONFIG: disabledAbilityIds [], startingXp 0 (nichts für den Release befüllt).
	var config := load(CONFIG_PATH) as DungeonDevConfig
	assert_not_null(config, "%s lässt sich nicht als DungeonDevConfig laden" % CONFIG_PATH)
	if config == null:
		return

	assert_eq(config.disabled_ability_ids.size(), 0)
	assert_eq(config.starting_xp, 0)


func test_a_default_config_is_valid() -> void:
	assert_eq(DungeonDevConfig.new().validate(), [] as Array[String])


func test_negative_starting_xp_is_rejected_but_zero_is_valid() -> void:
	var config := DungeonDevConfig.new()
	config.starting_xp = -1
	assert_string_contains(" ".join(config.validate()), "starting_xp")

	config.starting_xp = 0
	assert_eq(config.validate(), [] as Array[String])


func test_the_debug_build_uses_the_disabled_abilities_and_the_starting_xp() -> void:
	var config := _build_config()

	assert_eq(
		config.get_disabled_ability_ids(true),
		[DungeonAbility.Id.FIREBALL, DungeonAbility.Id.METEOR_SHOWER] as Array[DungeonAbility.Id]
	)
	assert_eq(config.get_starting_xp(true), 50)


func test_a_release_build_ignores_both_so_a_forgotten_value_cannot_reach_players() -> void:
	var config := _build_config()

	assert_eq(config.get_disabled_ability_ids(false).size(), 0)
	assert_eq(config.get_starting_xp(false), 0)


func test_the_returned_list_is_a_copy() -> void:
	var config := _build_config()

	config.get_disabled_ability_ids(true).clear()

	assert_eq(config.disabled_ability_ids.size(), 2)
