extends GutTest

# Neu (PRD Item-Umschmieden 7, Etappe 4): die Texte, Zeiten und Farben der Werkbank prüfen sich
# selbst (Regel 8).

const CONFIG_PATH: String = "res://src/config/crafting/workbench_ui_config.tres"


func test_the_shipped_config_is_valid() -> void:
	var config := load(CONFIG_PATH) as WorkbenchUiConfig

	assert_eq(config.validate(), [] as Array[String])


func test_a_missing_placeholder_and_a_bad_time_are_reported() -> void:
	var config := WorkbenchUiConfig.new()
	config.cost_line_format = "{name}: {need}"
	config.dissolve_s = 0.0
	config.high_tier_max = 7

	var problems := config.validate()

	assert_true(problems.has("cost_line_format braucht den Platzhalter {owned}."), str(problems))
	assert_true(problems.has("dissolve_s muss über 0 liegen."), str(problems))
	assert_eq(problems.size(), 3, str(problems))


func test_the_corruption_texts_and_times_are_checked() -> void:
	# Item-Umbau Teil 2, Etappe 6: das Verderben in der Werkbank.
	var config := WorkbenchUiConfig.new()
	config.corrupt_chance_line_format = "{outcome} {percent} %"
	config.corruption_finale_s = 0.0

	var problems := config.validate()

	assert_true(
		problems.has("corrupt_chance_line_format braucht den Platzhalter {description}."),
		str(problems)
	)
	assert_true(problems.has("corruption_finale_s muss über 0 liegen."), str(problems))
	assert_eq(problems.size(), 2, str(problems))
