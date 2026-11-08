extends GutTest

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität, Abschnitt 5.2, Etappe 1): die sechs Kunstwerk-
# Effekte als Config-Resources. Startwerte aus der Tabelle des PRDs. Jede Klasse hat einen Test,
# der alle ihre .tres lädt und `validate()` aufruft (Regel 8).

const CONFIG_DIRECTORY: String = "res://src/config/crafting"
const EFFECTS_DIRECTORY: String = "res://src/config/crafting/artwork_effects"
const CLOSE_ENOUGH: float = 0.00001


# Zeile: ID (= Dateiname), Skript der Klasse. Klassen sind keine Konstanten, daher eine Funktion.
func _effect_files() -> Array[Array]:
	return [
		["twin_fire", TwinFireEffectDef],
		["ember_core", EmberCoreEffectDef],
		["spark_shield", SparkShieldEffectDef],
		["crit_ember", CritEmberEffectDef],
		["phoenix_feather", PhoenixFeatherEffectDef],
		["melting_point", MeltingPointEffectDef],
	]


func _load_effect(effect_id: String) -> ArtworkEffectDef:
	var effect := load("%s/%s.tres" % [EFFECTS_DIRECTORY, effect_id]) as ArtworkEffectDef
	assert_not_null(effect, effect_id)
	return effect


func _problems_of(effect: ArtworkEffectDef) -> String:
	return " ".join(effect.validate())


func test_every_effect_class_has_exactly_one_valid_file() -> void:
	for effect_file: Array in _effect_files():
		var effects := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, effect_file[1])

		assert_eq(effects.size(), 1, effect_file[0])
		for effect in effects:
			assert_eq((effect as ArtworkEffectDef).validate(), [] as Array[String], effect_file[0])
			assert_eq((effect as ArtworkEffectDef).id, effect_file[0])


func test_every_effect_has_name_description_and_icon() -> void:
	var expected_names: Dictionary[String, String] = {
		"twin_fire": "Zwillingsfeuer",
		"ember_core": "Glutkern",
		"spark_shield": "Funkenschild",
		"crit_ember": "Krit-Glut",
		"phoenix_feather": "Phönixfeder",
		"melting_point": "Schmelzpunkt",
	}
	for effect_id in expected_names:
		var effect := _load_effect(effect_id)
		assert_eq(effect.display_name, expected_names[effect_id])
		assert_false(effect.description.strip_edges().is_empty(), effect_id)
		assert_false(effect.icon_ref.strip_edges().is_empty(), effect_id)


func test_twin_fire_has_the_values_of_the_prd() -> void:
	var effect := _load_effect("twin_fire") as TwinFireEffectDef

	assert_eq(effect.every_nth_shot, 3)
	assert_eq(effect.angle_offset_deg, 8.0)
	assert_eq(effect.delay_ms, 80)
	assert_almost_eq(effect.lifesteal_coefficient, 0.3, CLOSE_ENOUGH)


func test_ember_core_has_the_values_of_the_prd() -> void:
	var effect := _load_effect("ember_core") as EmberCoreEffectDef

	assert_eq(effect.every_nth_shot, 10)
	assert_eq(effect.radius, 90.0)
	assert_eq(effect.damage_factor, 1.0)
	assert_eq(effect.visual_scale, 1.6)
	assert_eq(effect.visual_brightness, 1.5)
	assert_almost_eq(effect.lifesteal_coefficient, 0.3, CLOSE_ENOUGH)


func test_spark_shield_has_the_values_of_the_prd() -> void:
	var effect := _load_effect("spark_shield") as SparkShieldEffectDef

	assert_eq(effect.charges, 5)
	assert_eq(effect.invulnerability_after_absorb_ms, 400)
	assert_eq(effect.recharge_interval_s, 0.0)


func test_crit_ember_has_the_values_of_the_prd() -> void:
	var effect := _load_effect("crit_ember") as CritEmberEffectDef

	assert_eq(effect.cooldown_reduction_ms, 150)
	assert_eq(effect.internal_cooldown_ms, 100)


func test_phoenix_feather_has_the_values_of_the_prd() -> void:
	var effect := _load_effect("phoenix_feather") as PhoenixFeatherEffectDef

	assert_eq(effect.revive_hp_fraction, 0.3)
	assert_eq(effect.invulnerability_ms, 2000)
	assert_eq(effect.explosion_radius, 150.0)
	assert_eq(effect.explosion_damage_factor, 2.0)
	assert_almost_eq(effect.lifesteal_coefficient, 0.3, CLOSE_ENOUGH)


func test_melting_point_has_the_values_of_the_prd() -> void:
	var effect := _load_effect("melting_point") as MeltingPointEffectDef

	assert_eq(effect.bonus_per_stack, 0.03)
	assert_eq(effect.max_stacks, 10)
	assert_eq(effect.decay_after_s, 3.0)


func test_the_descriptions_use_the_real_numbers_of_the_config() -> void:
	assert_string_contains(_load_effect("twin_fire").describe(), "Jeder 3. Feuerball")
	assert_string_contains(_load_effect("ember_core").describe(), "Jeder 10. Feuerball")
	assert_string_contains(_load_effect("ember_core").describe(), "Radius 90")
	assert_string_contains(_load_effect("spark_shield").describe(), "5 Ladungen")
	assert_string_contains(_load_effect("crit_ember").describe(), "150 ms")
	assert_string_contains(_load_effect("phoenix_feather").describe(), "30 % Leben")
	assert_string_contains(_load_effect("melting_point").describe(), "um 3 %")
	assert_string_contains(_load_effect("melting_point").describe(), "10 Stapel")


func test_no_description_keeps_an_unreplaced_placeholder() -> void:
	for effect_file: Array in _effect_files():
		var description := _load_effect(effect_file[0]).describe()

		assert_false(description.contains("{"), "%s: %s" % [effect_file[0], description])


func test_a_description_with_an_unknown_placeholder_is_rejected() -> void:
	var effect := _load_effect("twin_fire").duplicate() as TwinFireEffectDef
	effect.description = "Jeder {unbekannt}. Feuerball."

	assert_string_contains(_problems_of(effect), "unbekannt")


func test_a_description_without_a_value_of_the_config_is_rejected() -> void:
	var effect := _load_effect("twin_fire").duplicate() as TwinFireEffectDef
	effect.description = "Feuerball."

	assert_string_contains(_problems_of(effect), "every_nth_shot")


func test_the_base_checks_reject_an_empty_id_name_description_and_icon() -> void:
	var problems := _problems_of(SparkShieldEffectDef.new())

	assert_string_contains(problems, "id")
	assert_string_contains(problems, "display_name")
	assert_string_contains(problems, "description")
	assert_string_contains(problems, "icon_ref")


func test_an_id_with_capitals_or_spaces_is_rejected() -> void:
	var effect := _load_effect("spark_shield").duplicate() as SparkShieldEffectDef
	effect.id = "Spark Shield"

	assert_string_contains(_problems_of(effect), "id")


func test_invalid_trigger_numbers_are_rejected() -> void:
	var twin_fire := _load_effect("twin_fire").duplicate() as TwinFireEffectDef
	twin_fire.every_nth_shot = 1
	twin_fire.delay_ms = -1
	var ember_core := _load_effect("ember_core").duplicate() as EmberCoreEffectDef
	ember_core.every_nth_shot = 0
	ember_core.radius = 0.0

	assert_string_contains(_problems_of(twin_fire), "every_nth_shot")
	assert_string_contains(_problems_of(twin_fire), "delay_ms")
	assert_string_contains(_problems_of(ember_core), "every_nth_shot")
	assert_string_contains(_problems_of(ember_core), "radius")


func test_invalid_defense_numbers_are_rejected() -> void:
	var shield := _load_effect("spark_shield").duplicate() as SparkShieldEffectDef
	shield.charges = 0
	shield.recharge_interval_s = -1.0
	var feather := _load_effect("phoenix_feather").duplicate() as PhoenixFeatherEffectDef
	feather.revive_hp_fraction = 0.0
	var feather_above := _load_effect("phoenix_feather").duplicate() as PhoenixFeatherEffectDef
	feather_above.revive_hp_fraction = 1.5

	assert_string_contains(_problems_of(shield), "charges")
	assert_string_contains(_problems_of(shield), "recharge_interval_s")
	assert_string_contains(_problems_of(feather), "revive_hp_fraction")
	assert_string_contains(_problems_of(feather_above), "revive_hp_fraction")


func test_invalid_damage_numbers_are_rejected() -> void:
	var crit_ember := _load_effect("crit_ember").duplicate() as CritEmberEffectDef
	crit_ember.cooldown_reduction_ms = 0
	crit_ember.internal_cooldown_ms = -5
	var melting := _load_effect("melting_point").duplicate() as MeltingPointEffectDef
	melting.bonus_per_stack = 0.0
	melting.max_stacks = 0
	melting.decay_after_s = 0.0

	assert_string_contains(_problems_of(crit_ember), "cooldown_reduction_ms")
	assert_string_contains(_problems_of(crit_ember), "internal_cooldown_ms")
	assert_string_contains(_problems_of(melting), "bonus_per_stack")
	assert_string_contains(_problems_of(melting), "max_stacks")
	assert_string_contains(_problems_of(melting), "decay_after_s")
