extends GutTest

# Neu (PRD Feuerball-Talentbaum 8.2): Texte und Optik des Talente-Screens prüfen sich selbst
# (Regel 8), die .tres ist gültig.

const MASTERY_DIR: String = "res://src/config/mastery"


func test_the_defaults_are_valid() -> void:
	assert_eq(MasteryUiConfig.new().validate(), [] as Array[String])


func test_every_ui_config_file_is_valid() -> void:
	var configs := ResourceScan.load_all_of_class(MASTERY_DIR, MasteryUiConfig)

	assert_gt(configs.size(), 0)
	for config in configs:
		assert_eq((config as MasteryUiConfig).validate(), [] as Array[String], config.resource_path)


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var config := MasteryUiConfig.new()
	config.next_rank_format = "Noch {remaining} Kills"

	assert_eq(
		config.validate(), ['next_rank_format braucht den Platzhalter "{rank}".'] as Array[String]
	)


func test_a_node_must_be_big_enough_to_hit() -> void:
	var config := MasteryUiConfig.new()
	config.node_size_px = 40.0

	assert_eq(
		config.validate(), ["node_size_px muss mindestens 44 sein (ist 40.0)."] as Array[String]
	)


func test_alphas_lie_between_zero_and_one() -> void:
	var config := MasteryUiConfig.new()
	config.dimmed_alpha = 1.5
	config.pulse_min_alpha = -0.1

	assert_eq(config.validate().size(), 2)
