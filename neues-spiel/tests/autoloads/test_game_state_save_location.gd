extends GameStateTestCase

# Neu, ohne TS-Vorlage: Die Oberfläche liest nur den `GameState` (Beschluss 35). Der
# Ladefehler-Dialog nennt den Dateipfad des Spielstands, den der `GameState` über den `SaveService`
# vom Repository bekommt.


func test_the_save_location_comes_from_the_repository() -> void:
	repository.location = "C:/Spiel/savegame.json"

	assert_eq(game_state.get_save_location(), "C:/Spiel/savegame.json")
