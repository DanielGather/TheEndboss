extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD_Rahmen_Umrandung 3.2 und 5, Etappe 1): die Typen der Rahmen.
# Jeder Typ nennt einen oder zwei verschiedene Werte und hat ein Gewicht über 0; die IDs sind
# eindeutig. Die echte Config hat die 13 Typen des PRDs (8 mit einem Wert, 5 mit zwei) und seit PRD
# Elemente und Zustände 8 (Etappe 5) Weite und Nachwirkung mit festem Bonus je Feld.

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


func test_the_real_config_is_valid_and_has_the_16_types() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.types.size(), 16)
	var single := config.types.filter(
		func(type_def: FrameTypeDef) -> bool: return type_def.stats.size() == 1
	)
	assert_eq(single.size(), 11, "ein Wert")
	assert_eq(
		config.get_type("krit").stats,
		[Stats.StatKey.CRIT_CHANCE, Stats.StatKey.CRIT_DAMAGE] as Array[Stats.StatKey]
	)
	assert_eq(config.get_type("leben").weight, 10.0)


# PRD Elemente und Zustände 8.1 bis 8.3: Weite und Nachwirkung geben ihren Wert je belegtem Feld,
# haben das Gewicht der Typen mit einem Wert und nehmen nicht am festen Wurf alter Rahmen teil.
func test_weite_and_nachwirkung_give_area_and_status_power_per_cell() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig
	var weite := config.get_type("weite")
	var nachwirkung := config.get_type("nachwirkung")

	assert_eq(weite.stats, [Stats.StatKey.AREA_OF_EFFECT] as Array[Stats.StatKey])
	assert_eq(nachwirkung.stats, [Stats.StatKey.STATUS_POWER] as Array[Stats.StatKey])
	assert_almost_eq(weite.flat_bonus_per_cell, 0.025, 0.00001)
	assert_almost_eq(nachwirkung.flat_bonus_per_cell, 0.05, 0.00001)
	for type_def: FrameTypeDef in [weite, nachwirkung]:
		assert_true(type_def.is_flat(), type_def.id)
		assert_false(type_def.in_fixed_roll, type_def.id)
		assert_eq(type_def.weight, config.get_type("leben").weight, type_def.id)
		assert_eq(config.get_value_bonus(type_def), 0.0, "kein Prozent-Bonus auf Items")
	for old_type: FrameTypeDef in config.types.slice(0, 13):
		assert_true(old_type.in_fixed_roll, old_type.id)
		assert_false(old_type.is_flat(), old_type.id)


# PRD Barriere, Schwarzglut und Verderben 4.2: Schutz gibt Barriere je belegtem Feld wie Weite und
# Nachwirkung (Gewicht 10, nicht im festen Wurf alter Rahmen); Startwert von Claude Code: 5 je Feld.
func test_schutz_gives_barrier_per_cell() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig
	var schutz := config.get_type("schutz")

	assert_eq(schutz.display_name, "Schutz")
	assert_eq(schutz.stats, [Stats.StatKey.BARRIER] as Array[Stats.StatKey])
	assert_almost_eq(schutz.flat_bonus_per_cell, 5.0, 0.00001)
	assert_true(schutz.is_flat())
	assert_false(schutz.in_fixed_roll)
	assert_eq(schutz.weight, config.get_type("leben").weight)


func test_the_flat_bonus_counts_filled_cells_and_the_full_area() -> void:
	var config := _config([_type("a", [Stats.StatKey.AREA_OF_EFFECT])] as Array[FrameTypeDef])
	config.types[0].flat_bonus_per_cell = 0.025
	config.complete_bonus = 0.1

	assert_almost_eq(config.get_flat_bonus(config.types[0], 4, false), 0.1, 0.00001)
	assert_almost_eq(config.get_flat_bonus(config.types[0], 9, true), 0.225 * 1.1, 0.00001)


func test_a_config_needs_a_type_in_the_fixed_roll() -> void:
	var config := _config([_type("a", [Stats.StatKey.AREA_OF_EFFECT])] as Array[FrameTypeDef])
	config.types[0].in_fixed_roll = false

	assert_has(
		config.validate(),
		"Kein Typ hat in_fixed_roll: Rahmen ohne gespeicherten Typ hätten keinen."
	)


func test_a_negative_flat_bonus_is_rejected() -> void:
	var type_def := _type("a", [Stats.StatKey.AREA_OF_EFFECT])
	type_def.flat_bonus_per_cell = -0.1

	assert_eq(type_def.validate().size(), 1)
	assert_string_contains(type_def.validate()[0], "flat_bonus_per_cell")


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


# Neu (Daniel 24.11.2026): Jeder Typ hat seine eigene Farbe, deutlich anders als die der anderen und
# auf dem dunklen Grund des Griffs lesbar (Regel 14: mindestens 4,5 : 1).
func test_each_type_has_its_own_readable_color() -> void:
	var config := load(CONFIG_PATH) as FrameTypeConfig
	var ui_config := load("res://src/config/frame_ui_config.tres") as FrameUiConfig

	for index in config.types.size():
		var type_def := config.types[index]
		assert_gte(
			_contrast(type_def.accent_color, ui_config.handle_background_color), 4.5, type_def.id
		)
		for other_type: FrameTypeDef in config.types.slice(index + 1):
			var difference := _distance(type_def.accent_color, other_type.accent_color)
			assert_gt(difference, 0.2, "%s und %s" % [type_def.id, other_type.id])


func test_a_transparent_type_color_is_rejected() -> void:
	var type_def := _type("a", [Stats.StatKey.MAX_HP])
	type_def.accent_color = Color.TRANSPARENT

	assert_has(
		type_def.validate(), "accent_color ist durchsichtig: Die Umrandung wäre nicht zu sehen."
	)


func _distance(first: Color, second: Color) -> float:
	return Vector3(first.r, first.g, first.b).distance_to(Vector3(second.r, second.g, second.b))


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)
