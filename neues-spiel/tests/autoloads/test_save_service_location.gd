extends SaveServiceTestCase

# Neu, ohne TS-Vorlage: Der `SaveService` gibt den Ort des Spielstands vom Repository weiter (für
# den Ladefehler-Dialog, Phase 5b, Beschluss 34). Ohne Repository gibt es keinen Ort.


func test_the_location_is_the_one_of_the_repository() -> void:
	repository.location = "C:/Spiel/savegame.json"

	assert_eq(service.get_save_location(), "C:/Spiel/savegame.json")


func test_without_a_repository_there_is_no_location() -> void:
	service.setup(null)

	assert_eq(service.get_save_location(), "")
