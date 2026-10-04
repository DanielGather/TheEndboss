extends SaveFileTestCase

# Neu, ohne TS-Vorlage: Der Ladefehler-Dialog (Phase 5b, Beschluss 34) nennt den Dateipfad, damit
# der Spieler die Datei findet. Die Oberfläche kennt weder `user://` noch das Dateisystem (Regel 3):
# Der Adapter sagt, wo der Spielstand liegt, als Pfad des Betriebssystems.


func test_the_location_of_a_file_outside_the_project_is_the_path_itself() -> void:
	assert_eq(repository().get_location(), save_path())


func test_the_default_location_is_a_path_of_the_operating_system_not_user() -> void:
	var location := LocalFileSaveRepository.new().get_location()

	assert_false(location.begins_with("user://"), location)
	assert_true(location.ends_with("savegame.json"), location)
	assert_eq(location, ProjectSettings.globalize_path(LocalFileSaveRepository.DEFAULT_SAVE_PATH))
