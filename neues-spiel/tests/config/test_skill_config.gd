extends GutTest

# Portiert aus smelting.config.test.ts und smithing.config.test.ts (TheIdle), je 2 Tests (4).
# In der Referenz sind das zwei Dateien mit je einem Objekt, hier eine Klasse `SkillConfig` und zwei
# .tres (Beschluss 5, kein Talentbaum). Die Zusätze (Ablehnungsfälle, Kurve, Werte der Referenz)
# haben keine TS-Vorlage.

const CONFIG_DIRECTORY: String = "res://src/config"
const SMELTING_PATH: String = "res://src/config/skills/smelting.tres"
const SMITHING_PATH: String = "res://src/config/skills/smithing.tres"

# Erwartung aus smeltingConfig.xpPerLevel und smithingConfig.xpPerLevel in TheIdle; beim Schmieden
# steht 1165 statt 1600 (Daniel, 25.11.2026: kein Schritt ist billiger als der davor).
const EXPECTED_SMELTING_STEPS: Array[int] = [
	50,
	131,
	232,
	348,
	475,
	614,
	762,
	918,
	1083,
	1255,
	1435,
	1621,
	1813,
	2011,
	2215,
	2425,
	2639,
	2859,
	3084
]
const EXPECTED_SMITHING_STEPS: Array[int] = [
	60,
	120,
	180,
	500,
	614,
	740,
	900,
	1080,
	1165,
	1255,
	1435,
	1621,
	1813,
	3011,
	3300,
	4100,
	5222,
	6200,
	12500
]


func _load_skill_config(path: String) -> SkillConfig:
	var skill_config := load(path) as SkillConfig
	assert_not_null(skill_config, "%s lässt sich nicht als SkillConfig laden" % path)
	return skill_config


func _build_config(max_level: int, steps: Array[int]) -> SkillConfig:
	var skill_config := SkillConfig.new()
	skill_config.max_level = max_level
	skill_config.xp_per_level = steps
	return skill_config


# smelting.config.test.ts und smithing.config.test.ts


func test_all_skill_config_files_are_valid() -> void:
	var skill_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SkillConfig)

	assert_eq(skill_configs.size(), 3, "Erwartet: Schmelzen, Schmieden und Juwelier")
	for skill_config in skill_configs:
		assert_eq(
			(skill_config as SkillConfig).validate(),
			[] as Array[String],
			skill_config.resource_path
		)


func test_smelting_has_exactly_max_level_minus_1_xp_steps() -> void:
	var smelting := _load_skill_config(SMELTING_PATH)
	if smelting == null:
		return

	assert_eq(smelting.xp_per_level.size(), smelting.max_level - 1)


func test_smithing_has_exactly_max_level_minus_1_xp_steps() -> void:
	var smithing := _load_skill_config(SMITHING_PATH)
	if smithing == null:
		return

	assert_eq(smithing.xp_per_level.size(), smithing.max_level - 1)


# Zusätze


func test_smelting_has_the_values_of_the_reference_project() -> void:
	var smelting := _load_skill_config(SMELTING_PATH)
	if smelting == null:
		return

	assert_eq(smelting.max_level, 20)
	assert_eq(smelting.xp_per_level, EXPECTED_SMELTING_STEPS)


func test_smithing_has_the_expected_values_and_no_step_is_cheaper() -> void:
	var smithing := _load_skill_config(SMITHING_PATH)
	if smithing == null:
		return

	assert_eq(smithing.max_level, 20)
	assert_eq(smithing.xp_per_level, EXPECTED_SMITHING_STEPS)
	for step_index in range(1, smithing.xp_per_level.size()):
		assert_gt(smithing.xp_per_level[step_index], smithing.xp_per_level[step_index - 1])


func test_the_smelting_curve_is_the_formula_curve_capped_at_level_20() -> void:
	# Der Kommentar in smelting.config.ts: "Entspricht 1:1 der bisherigen generischen 99-Level-
	# Formelkurve, nur bei Level 20 gekappt". Die Tabelle muss deshalb jede Formelschwelle treffen.
	var smelting := _load_skill_config(SMELTING_PATH)
	if smelting == null:
		return
	var table_curve := smelting.build_level_curve()
	var formula_curve := LevelCurve.build_formula_curve(99)

	assert_eq(table_curve.max_level, 20)
	for level in range(1, 21):
		assert_eq(
			table_curve.xp_to_reach_level(level),
			formula_curve.xp_to_reach_level(level),
			"Level %d" % level
		)


func test_the_level_curve_is_built_from_the_xp_steps() -> void:
	var skill_config := _build_config(4, [60, 120, 180])

	var curve := skill_config.build_level_curve()

	assert_eq(curve.max_level, 4)
	assert_eq(curve.xp_to_reach_level(2), 60)
	assert_eq(curve.xp_to_reach_level(3), 180)
	assert_eq(curve.xp_to_reach_level(4), 360)


func test_valid_config_has_no_problems() -> void:
	assert_eq(_build_config(3, [10, 20]).validate(), [] as Array[String])


func test_a_wrong_number_of_xp_steps_is_rejected() -> void:
	var too_few: Array[int] = [10]
	var too_many: Array[int] = [10, 20, 30]
	for steps: Array[int] in [too_few, too_many]:
		var problems := _build_config(3, steps).validate()

		assert_eq(problems.size(), 1, "Schritte: %s" % [steps])
		assert_string_contains(problems[0], "xp_per_level")


func test_a_non_positive_xp_step_is_rejected() -> void:
	for invalid_step: int in [0, -5]:
		var problems := _build_config(3, [10, invalid_step]).validate()

		assert_eq(problems.size(), 1, "Schritt %d" % invalid_step)
		assert_string_contains(problems[0], "xp_per_level")


func test_a_max_level_below_1_is_rejected() -> void:
	var problems := _build_config(0, []).validate()

	assert_gt(problems.size(), 0)
	assert_string_contains(problems[0], "max_level")
