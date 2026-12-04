extends GutTest

# Neu (PRD Barriere/Schwarzglut/Verderben 6.5, Nachtrag aus Etappe 7): Der Ergebnis-Bildschirm nennt
# das Gold der eingesammelten Gold-Kugeln (Goldader) als eigene Zeile; ohne Kugel-Gold keine Zeile.

const ResultScreenScene = preload("res://src/features/dungeon/ui/dungeon_result_screen.tscn")
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _show(orb_gold: int) -> DungeonResultScreen:
	var screen := ResultScreenScene.instantiate() as DungeonResultScreen
	add_child_autofree(screen)
	var result := DungeonRunResult.create(DungeonRun.Ending.COMPLETED, 60.0, 2, 10, 100.0, {})
	result.orb_gold = orb_gold
	screen.show_result(result, load(GAME_CONTENT_PATH) as GameContent)
	return screen


func test_the_gold_of_the_orbs_has_its_own_line() -> void:
	var screen := _show(42)

	assert_eq(screen.get_orb_gold_text(), "Gold-Kugeln: +42 Gold")


func test_without_orb_gold_there_is_no_line() -> void:
	assert_eq(_show(0).get_orb_gold_text(), "")
