extends DungeonInfoTestCase

# Neu (PRD Account-Meilensteine, Regel 12): Das Regeln-Fenster hat die Seite „Meilensteine“: wie sie
# funktionieren, die Boni je Punkt und die Schwellen mit ihren Punkten, alles aus der Config.


func _sections() -> Array[InfoSection]:
	return _build().get_sections([InfoSection.Category.MILESTONES] as Array[InfoSection.Category])


func test_the_page_explains_the_milestones_and_lists_bonuses_and_thresholds() -> void:
	var sections := _sections()
	var texts := _game_content.dungeon.info_ui

	assert_eq(sections.size(), 3)
	assert_eq(sections[0].heading, texts.milestones_heading)
	assert_eq(sections[1].lines.size(), 6)
	assert_eq(sections[2].lines.size(), 12)


func test_a_bonus_line_names_its_value_per_point() -> void:
	var lines := _texts_of(_build(), "Boni je Punkt")

	assert_has(lines, "⚔️ Angriffsschaden: +0,01 je Punkt")
	assert_has(lines, "❤️ Leben: +5 je Punkt")


func test_a_threshold_line_names_kills_and_points() -> void:
	var lines := _texts_of(_build(), "Meilensteine")

	assert_eq(lines[0], "10 Kills → +1")
	assert_eq(lines[3], "1.000 Kills → +2")


func test_the_page_has_a_label() -> void:
	assert_eq(
		_game_content.dungeon.info_ui.get_category_label(InfoSection.Category.MILESTONES),
		"Meilensteine"
	)
