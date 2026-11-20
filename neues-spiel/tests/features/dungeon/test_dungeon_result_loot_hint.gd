extends GutTest

# PRD_Beute_Fortschrittskette 6: Das Ergebnis des Dungeon-Laufs zeigt den Einmal-Hinweis zur Beute
# (erstes Eisenerz) unter der Beute, wenn die Buchung ihn meldet; sonst bleibt die Zeile weg.

const ResultScreenScene = preload("res://src/features/dungeon/ui/dungeon_result_screen.tscn")
const HINT: String = "Eisenerz gefunden! Schmelze es ab Schmelze-Level 10 zu Eisenbarren."


func _build_screen() -> DungeonResultScreen:
	var screen := ResultScreenScene.instantiate() as DungeonResultScreen
	add_child_autofree(screen)
	return screen


func test_the_hint_of_the_booking_is_shown() -> void:
	var screen := _build_screen()

	screen.show_reports(CombatRunReports.create(null, null, HINT))

	assert_eq(screen.get_loot_hint(), HINT)
	var label := screen.get_node("%LootHintLabel") as Label
	assert_eq(label.theme_type_variation, &"AccentLabel", "hervorgehoben")


func test_without_a_hint_the_line_stays_hidden() -> void:
	var screen := _build_screen()
	screen.show_reports(CombatRunReports.create(null, null, HINT))

	screen.show_reports(CombatRunReports.create(null, null))

	assert_eq(screen.get_loot_hint(), "")
	assert_false((screen.get_node("%LootHintLabel") as Label).visible)
