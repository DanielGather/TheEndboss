extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 3.2 und 5, Etappe 1): die Typen der Rahmen.
# Jeder Typ nennt einen oder zwei verschiedene Werte und hat ein Gewicht über 0; die IDs sind
# eindeutig. Die echte Config hat die 13 Typen des PRDs (8 mit einem Wert, 5 mit zwei).

const CONFIG_PATH: String = "res://src/config/frames/frame_types.tres"


func _type(
	id: String, stats: Array[Stats.StatKey], weight: float = 10.0, name: String = "Typ"
) -> FrameTypeDef:
	var type_def := FrameTypeDef.new()
	type_def.id = id
	type_def.display_name = name
	type_def.stats = stats
	type_def.weight = weight
	return type_def


func _config(types: Array[FrameTypeDef]) -> FrameTypeConfig:
	var config := FrameTypeConfig.new()
	config.types = types
	return config


func test_the_real_config_is_valid_and_has_the_13_types_of_the_prd() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.types.size(), 13)
	var single := config.types.filter(
		func(type_def: FrameTypeDef) -> bool: return type_def.stats.size() == 1
	)
	assert_eq(single.size(), 8, "ein Wert")
	assert_eq(
		config.get_type("krit").stats,
		[Stats.StatKey.CRIT_CHANCE, Stats.StatKey.CRIT_DAMAGE] as Array[Stats.StatKey]
	)
	assert_eq(config.get_type("leben").weight, 10.0)


func test_the_game_content_has_the_frame_types() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent

	assert_not_null(content.frame_types)
	assert_eq(content.frame_types.resource_path, CONFIG_PATH)


func test_get_type_finds_a_type_or_null() -> void:
	var config := _config([_type("a", [Stats.StatKey.MAX_HP])] as Array[FrameTypeDef])

	assert_eq(config.get_type("a").id, "a")
	assert_null(config.get_type("b"))


func test_a_type_needs_an_id_a_name_and_a_weight_above_zero() -> void:
	var config := _config([_type("", [Stats.StatKey.MAX_HP], 0.0, "")] as Array[FrameTypeDef])

	var problems := config.validate()

	assert_has(problems, "types[0]: id fehlt.")
	assert_has(problems, "types[0]: display_name fehlt.")
	assert_has(problems, "types[0]: weight muss endlich und größer als 0 sein (ist 0.0).")


func test_a_type_names_one_or_two_different_values() -> void:
	var none := _config([_type("a", [] as Array[Stats.StatKey])] as Array[FrameTypeDef])
	var three := _config(
		(
			[_type("a", [Stats.StatKey.MAX_HP, Stats.StatKey.HP_REGEN, Stats.StatKey.LIFESTEAL])]
			as Array[FrameTypeDef]
		)
	)
	var twice := _config(
		[_type("a", [Stats.StatKey.MAX_HP, Stats.StatKey.MAX_HP])] as Array[FrameTypeDef]
	)

	assert_has(none.validate(), "types[0]: stats braucht einen oder zwei Werte (hat 0).")
	assert_has(three.validate(), "types[0]: stats braucht einen oder zwei Werte (hat 3).")
	assert_has(twice.validate(), "types[0]: stats nennt einen Wert doppelt.")


func test_ids_are_unique_and_there_is_at_least_one_type() -> void:
	var twice := _config(
		(
			[_type("a", [Stats.StatKey.MAX_HP]), _type("a", [Stats.StatKey.HP_REGEN])]
			as Array[FrameTypeDef]
		)
	)

	assert_has(twice.validate(), 'types[1]: doppelte id "a".')
	assert_has(_config([] as Array[FrameTypeDef]).validate(), "types ist leer.")
