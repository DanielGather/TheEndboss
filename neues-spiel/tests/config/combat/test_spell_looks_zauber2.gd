extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5): Die Optik der vier Zauber steht in eigenen
# Look-Resources an ihren Configs (Regel 8). Die echten .tres laden mit Look und sind gültig;
# ungültige Werte erzeugen je eine Meldung, auch über die Config des Zaubers.

const FROST_LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const EMBER_BEAM_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const EMBER_SPIRITS_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const RUNE_MINE_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"


func test_the_four_spell_configs_have_valid_looks() -> void:
	for path: String in [FROST_LANCE_PATH, EMBER_BEAM_PATH, EMBER_SPIRITS_PATH, RUNE_MINE_PATH]:
		var config := load(path) as AbilityDef
		var look: Resource = config.get("look")

		assert_not_null(look, path)
		assert_eq(look.call("validate"), [] as Array[String], path)
		assert_eq(config.validate(), [] as Array[String], path)


func test_the_default_looks_are_valid() -> void:
	assert_eq(FrostLanceLook.new().validate(), [] as Array[String])
	assert_eq(EmberBeamLook.new().validate(), [] as Array[String])
	assert_eq(EmberSpiritsLook.new().validate(), [] as Array[String])
	assert_eq(RuneMineLook.new().validate(), [] as Array[String])


func test_a_broken_frost_lance_look_is_reported() -> void:
	var look := FrostLanceLook.new()
	look.crystal_length_px = 0.0
	look.refraction_px = -1.0
	look.slow_factor = 0.0
	look.flash_alpha = 2.0
	look.mist_point_count = -1
	look.shard_count = 0
	look.max_shatters = 0

	assert_eq(look.validate().size(), 7)


func test_a_broken_ember_beam_look_is_reported() -> void:
	var look := EmberBeamLook.new()
	look.core_width_px = 0.0
	look.haze_distortion_px = -1.0
	look.flicker_amount = 1.5
	look.split_width_share = 0.0
	look.light_count = -1

	assert_eq(look.validate().size(), 5)


func test_a_broken_ember_spirits_look_is_reported() -> void:
	var look := EmberSpiritsLook.new()
	look.body_radius_px = 0.0
	look.windup_ms = -1.0
	look.flicker_amount = -0.1
	look.tail_point_count = 1
	look.max_sparks = -1

	assert_eq(look.validate().size(), 5)


func test_a_broken_rune_mine_look_is_reported() -> void:
	var look := RuneMineLook.new()
	look.lock_ms = 0.0
	look.warn_ms = -1.0
	look.breathe_amount = 2.0
	look.unarmed_scale = 0.5
	look.crack_length_share = 0.0
	look.crack_segments = 0
	look.max_blasts = 0
	look.crack_count = -1

	assert_eq(look.validate().size(), 8)


func test_the_spell_configs_pass_on_the_problems_of_their_look() -> void:
	var lance := load(FROST_LANCE_PATH).duplicate(true) as FrostLanceConfig
	lance.look.max_shatters = 0
	var beam := load(EMBER_BEAM_PATH).duplicate(true) as EmberBeamConfig
	beam.look.core_width_px = 0.0
	var spirits := load(EMBER_SPIRITS_PATH).duplicate(true) as EmberSpiritsConfig
	spirits.look.dash_ms = 0.0
	var mines := load(RUNE_MINE_PATH).duplicate(true) as RuneMineConfig
	mines.look.max_blasts = 0

	for config: AbilityDef in [lance, beam, spirits, mines]:
		assert_eq(config.validate().size(), 1)
		assert_string_starts_with(config.validate()[0], "look: ")


func test_a_broken_course_look_reports_vortex_and_charge() -> void:
	var look := ProjectileCourseLook.new()
	look.vortex_arc_count = -1
	look.vortex_width_px = 0.0
	look.vortex_alpha = 2.0
	look.charge_radius_px = 0.0
	look.charge_blinks_per_s = -1.0

	assert_eq(look.validate().size(), 5)
