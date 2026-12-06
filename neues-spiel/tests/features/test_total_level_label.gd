extends UiStateTestCase

# Portiert aus App.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): In der Kopfzeile
# steht in der Referenz "Charakter-Level N" (`character.level`, ein DB-Trigger). Hier (Beschluss
# 37) heißt es "Gesamtlevel N" und ist die Summe der Level aller Skills, berechnet
# aus dem Spielstand (`SkillSet.get_total_level`). Das Label liest nur den `GameState`
# (Beschluss 35: `refresh()` einmal in `_ready()` und bei jedem Signal) und zeigt vor dem Laden
# nichts an.

const TotalLevelLabelScene = preload("res://src/features/main/total_level_label.tscn")
const MainScene = preload("res://src/features/main/main.tscn")


func _build_label() -> TotalLevelLabel:
	return add_child_autofree(TotalLevelLabelScene.instantiate()) as TotalLevelLabel


func _character_with_levels(smelting_level: int, smithing_level: int) -> SaveData:
	var skills := SkillSet.create(
		SkillProgress.create(smelting_level, 0), SkillProgress.create(smithing_level, 0)
	)
	return new_character_with_inventory({}).with_skills(skills)


func test_before_the_game_is_loaded_nothing_is_shown() -> void:
	var label := _build_label()

	assert_eq(label.text, "")
	assert_false(label.visible)


func test_a_new_character_has_the_total_level_three() -> void:
	var label := _build_label()

	start_game_with(new_character_with_inventory({}))

	assert_true(label.visible)
	assert_eq(label.text, "Gesamtlevel 3")


func test_the_total_level_is_the_sum_of_both_skills() -> void:
	var label := _build_label()

	start_game_with(_character_with_levels(3, 4))

	assert_eq(label.text, "Gesamtlevel 8")


func test_a_label_built_after_the_game_started_shows_the_state_at_once() -> void:
	start_game_with(_character_with_levels(5, 2))

	var label := _build_label()

	assert_eq(label.text, "Gesamtlevel 8")


func test_leveling_up_by_crafting_raises_the_total_level() -> void:
	# 55 Juwelier-XP + 25 aus der Fassung = 80: Level 2 beginnt bei 60 XP (jewelcrafting.tres).
	var label := _build_label()
	var skills := SkillSet.create(
		SkillProgress.create_initial(), SkillProgress.create_initial(), SkillProgress.create(1, 55)
	)
	start_game_with(new_character_with_inventory({"ingot_copper": 10}).with_skills(skills))
	assert_eq(label.text, "Gesamtlevel 3")

	GameState.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_eq(label.text, "Gesamtlevel 4")


func test_a_reset_goes_back_to_level_two() -> void:
	var label := _build_label()
	start_game_with(_character_with_levels(5, 6))

	GameState.reset_progress()

	assert_eq(label.text, "Gesamtlevel 3")


func test_after_a_load_failure_nothing_is_shown_again() -> void:
	var label := _build_label()
	start_game_with(_character_with_levels(5, 6))
	repository.load_outcome = Outcome.failure(ErrorCodes.SAVE_FILE_CORRUPT, "kaputt")

	GameState.load_game()
	assert_push_error("SAVE_FILE_CORRUPT")

	assert_false(label.visible)


func test_the_header_of_the_main_scene_shows_it() -> void:
	var main := add_child_autofree(MainScene.instantiate()) as MainScreen

	var header_label := main.get_node("%TotalLevelLabel") as Label
	assert_true(header_label.visible)
	assert_eq(header_label.text, "Gesamtlevel 3", "ein neuer Charakter: 1 + 1 + 1")
