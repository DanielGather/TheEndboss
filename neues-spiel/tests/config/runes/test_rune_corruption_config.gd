extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.2 und 6.4, Etappe 6): Die Config des Verderbens hängt
# am Runen-Katalog, prüft sich selbst und hat die Startwerte des PRD: fünf Ausgänge 40/15/10/25/10,
# 1 Schwarzglut, 15 Zusatzboni (9 gewöhnliche teilen sich 60, 6 zweischneidige 40).

const COMMON_IDS: Array[StringName] = [
	&"unleashed",
	&"element_imprint",
	&"afterburner",
	&"coup_de_grace",
	&"first_strike",
	&"big_game_hunter",
	&"shield_spark",
	&"blood_spring",
	&"gold_vein",
]
const DOUBLE_EDGED_IDS: Array[StringName] = [
	&"bloodletting", &"unstable", &"glass_core", &"loner", &"guide_rune", &"voracious"
]

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _config() -> RuneCorruptionConfig:
	return _content.runes.corruption


func test_the_shipped_config_is_valid_and_hangs_on_the_catalog() -> void:
	var config := load("res://src/config/runes/corruption/rune_corruption_config.tres")
	assert_true(config is RuneCorruptionConfig)
	assert_eq((config as RuneCorruptionConfig).validate(_content.runes), [] as Array[String])
	assert_eq(_config().resource_path, config.resource_path)


func test_the_shipped_config_has_the_start_values_of_the_prd() -> void:
	var config := _config()
	assert_eq(config.black_ember_cost, 1)
	assert_eq(
		[
			config.bonus_weight,
			config.overload_weight,
			config.transform_weight,
			config.nothing_weight,
			config.shatter_weight
		],
		[40, 15, 10, 25, 10]
	)
	assert_eq([config.common_bonus_weight, config.double_edged_bonus_weight], [60.0, 40.0])


func test_there_are_nine_common_and_six_double_edged_bonuses() -> void:
	var common: Array[StringName] = []
	var double_edged: Array[StringName] = []
	for bonus in _config().bonuses:
		assert_false(bonus.display_name.is_empty(), String(bonus.id))
		assert_false(bonus.description.is_empty(), String(bonus.id))
		if bonus.is_double_edged:
			double_edged.append(bonus.id)
		else:
			common.append(bonus.id)
	assert_eq(common, COMMON_IDS)
	assert_eq(double_edged, DOUBLE_EDGED_IDS)


func test_every_bonus_color_is_readable_and_differs_from_the_others() -> void:
	# Regel 14: Die Bonus-Zeile im Infokasten steht in der Akzentfarbe, also mindestens 4,5 : 1 zum
	# Hintergrund des Infokastens; die Farben liegen deutlich auseinander (wie bei den Rahmen-Typen).
	var theme := load("res://src/ui/theme.tres") as Theme
	var background := (theme.get_stylebox(&"panel", &"TooltipPanel") as StyleBoxFlat).bg_color
	var bonuses := _config().bonuses
	for index in bonuses.size():
		var bonus := bonuses[index]
		assert_gte(_contrast(bonus.accent_color, background), 4.5, String(bonus.id))
		for other: CorruptionBonusDef in bonuses.slice(index + 1):
			var difference := Vector3(
				bonus.accent_color.r - other.accent_color.r,
				bonus.accent_color.g - other.accent_color.g,
				bonus.accent_color.b - other.accent_color.b
			)
			assert_gt(difference.length(), 0.2, "%s und %s" % [bonus.id, other.id])


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)


func test_only_the_element_imprint_rolls_an_element() -> void:
	for bonus in _config().bonuses:
		if bonus.id == &"element_imprint":
			assert_eq(
				bonus.rolled_elements,
				(
					[Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]
					as Array[Element.Kind]
				)
			)
			assert_true(bonus.fits_element(Element.Kind.LIGHTNING))
			assert_false(bonus.fits_element(Element.Kind.NONE))
		else:
			assert_eq(bonus.rolled_elements, [] as Array[Element.Kind], String(bonus.id))
			assert_true(bonus.fits_element(Element.Kind.NONE))
			assert_false(bonus.fits_element(Element.Kind.FIRE))


func test_invalid_values_are_reported() -> void:
	var config := _config().duplicate() as RuneCorruptionConfig
	config.black_ember_cost = 0
	config.overload_weight = -1
	config.common_bonus_weight = -1.0
	config.bonus_name_format = "{name}"
	var broken := CorruptionBonusDef.new()
	broken.rolled_elements = [Element.Kind.NONE] as Array[Element.Kind]
	config.bonuses = (
		[_config().bonuses[0], _config().bonuses[0], broken] as Array[CorruptionBonusDef]
	)

	var problems := config.validate(_content.runes)

	assert_has(problems, "black_ember_cost muss mindestens 1 sein (ist 0).")
	assert_has(problems, "overload_weight darf nicht negativ sein (ist -1).")
	assert_has(problems, "Die Gewichte der Bonus-Gruppen dürfen nicht negativ sein.")
	assert_has(problems, 'Bonus "unleashed" ist doppelt.')
	assert_has(problems, 'bonuses[2] "": id fehlt.')
	assert_has(problems, 'bonuses[2] "": display_name fehlt.')
	assert_eq(problems.size(), 9, str(problems))


func test_every_outcome_weight_zero_is_invalid() -> void:
	var config := _config().duplicate() as RuneCorruptionConfig
	for weight_name: String in [
		"bonus_weight", "overload_weight", "transform_weight", "nothing_weight", "shatter_weight"
	]:
		config.set(weight_name, 0)

	assert_has(
		config.validate(_content.runes), "Mindestens ein Ausgang braucht ein Gewicht über 0."
	)


func test_a_bonus_outcome_needs_a_rollable_bonus() -> void:
	var config := _config().duplicate() as RuneCorruptionConfig
	config.common_bonus_weight = 0.0
	config.double_edged_bonus_weight = 0.0

	assert_eq(
		config.validate(_content.runes),
		["Der Ausgang Zusatzbonus braucht einen Bonus mit Gewicht über 0."] as Array[String]
	)


func test_the_catalog_needs_the_config() -> void:
	var catalog := _content.runes.duplicate() as RuneCatalog
	catalog.corruption = null
	assert_has(catalog.validate(), "corruption fehlt.")
