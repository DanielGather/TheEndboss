extends GutTest

# PRD_Beute_Fortschrittskette 6 und 10: Der Einmal-Hinweis beim ersten Eisenerz steht in der
# `LootFeedbackConfig` (Text und Item), nicht im Code.

const FEEDBACK_PATH: String = "res://src/config/loot/loot_feedback.tres"


func test_the_hint_of_the_prd() -> void:
	var feedback := load(FEEDBACK_PATH) as LootFeedbackConfig

	assert_eq(feedback.first_iron_item_id, "raw_ore_iron")
	assert_eq(
		feedback.first_iron_hint_text,
		"Eisenerz gefunden! Schmelze es ab Schmelze-Level 10 zu Eisenbarren."
	)
	assert_eq(feedback.validate(), [] as Array[String])


func test_item_and_text_are_required() -> void:
	var feedback := LootFeedbackConfig.new()
	feedback.first_iron_item_id = ""
	feedback.first_iron_hint_text = " "

	assert_eq(
		feedback.validate(),
		["first_iron_item_id fehlt.", "first_iron_hint_text fehlt."] as Array[String]
	)


func test_the_game_content_points_to_the_file() -> void:
	var content := load("res://src/config/game_content.tres") as GameContent

	assert_eq(content.loot_feedback.resource_path, FEEDBACK_PATH)
