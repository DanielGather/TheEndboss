extends GutTest

# Neu (Regel 12): die Regeln des Archivars, soweit sie gebaut sind. Zahlen aus dem PRD.


func _texts_of(heading: String) -> Array[String]:
	var info := ArchivistInfoBuilder.build(
		(
			load("res://src/config/archivist/archivist_gameplay_config.tres")
			as ArchivistGameplayConfig
		),
		load("res://src/config/archivist/archivist_ui_config.tres") as ArchivistUiConfig
	)
	var texts: Array[String] = []
	for line in info.find_section(heading).lines:
		texts.append(line.text)
	return texts


func test_the_bolt_names_its_rhythm_per_phase() -> void:
	var texts := _texts_of("Runengeschoss")
	assert_string_contains(texts[0], "3 Geschossen (14°)")
	assert_string_contains(texts[0], "12 Schaden")
	assert_eq(texts[3], "Phase 2: alle 2,6 s, 300 Einheiten/s")
	assert_eq(texts.size(), 5)


func test_the_phases_name_start_and_floor() -> void:
	var texts := _texts_of("Phasen nach Zeit")
	assert_eq(texts[0], "Phase 1 spätestens ab 0:00")
	assert_eq(texts[1], "Phase 2 spätestens ab 2:40")
	assert_eq(texts[2], "Phase 3 spätestens ab 5:30")
	assert_string_contains(texts[3], "nicht unter 70 %, in Phase 2 nicht unter 40 %")


func test_the_runes_name_their_phases() -> void:
	var texts := _texts_of("Runenfolge")
	assert_string_contains(texts[0], "2,5 s nach dem Zeigen")
	assert_eq(texts[1], "Phase 1: 3 × 3 Felder, 4 Schritte, Wellen alle 1,3 s")
	assert_string_contains(texts[4], "50 %")


func test_the_mirror_names_its_numbers() -> void:
	assert_string_contains(_texts_of("Spiegelschild")[0], "4 s lang")
	assert_string_contains(_texts_of("Spiegelschild")[0], "10 % deines")


func test_the_seals_name_their_numbers() -> void:
	var text := _texts_of("Siegel")[0]
	assert_string_contains(text, "leuchten 4 Siegel")
	assert_string_contains(text, "braucht 8 Feuerbälle")
	assert_string_contains(text, "kostet 30 %")
	assert_string_contains(text, "Nach 40 s")


func test_the_sign_names_its_numbers() -> void:
	var text := _texts_of("Zeichen merken")[0]
	assert_string_contains(text, "20 s später wachsen 4 Kristalle")
	assert_string_contains(text, "binnen 8 s")
	assert_string_contains(text, "3 Feuerbälle")


func test_the_breaking_arena_names_its_numbers() -> void:
	var text := _texts_of("Zerbrechende Arena")[0]
	assert_string_contains(text, "Alle 16 s lässt er 5 Platten")
	assert_string_contains(text, "Nach 2,5 s")
	assert_string_contains(text, "kostet 40 %")
	assert_string_contains(text, "Ab 60 s baut er bei jedem Schlag auch 2 Platten")


func test_the_flight_names_its_numbers() -> void:
	var corridor := _texts_of("Flucht-Korridor")[0]
	assert_string_contains(corridor, "25 s lang nach rechts")
	assert_string_contains(corridor, "kostet 40 %")
	assert_string_contains(corridor, "Treffer kostet 15 %")
	var maze := _texts_of("Labyrinth")[0]
	assert_string_contains(maze, "Nach 2 s")
	assert_string_contains(maze, "kostet 35 %")
	assert_string_contains(maze, "in 25 s")


func test_the_darkness_names_its_numbers() -> void:
	var darkness := _texts_of("Dunkelheit und Laternen")[0]
	assert_string_contains(darkness, "um dich (140 Einheiten)")
	assert_string_contains(darkness, "Archivar (90)")
	assert_string_contains(darkness, "Laternen (580)")
	assert_string_contains(darkness, "eine der 4 Laternen für 30 s, ein weiterer füllt")


func test_the_enrage_names_its_time() -> void:
	assert_eq(_texts_of("Wut")[0], "Nach 8:00 tötet er dich. 10 s vorher schließt sich das Archiv.")


func test_the_equipment_and_the_colors_are_explained() -> void:
	var texts := _texts_of("Was deine Ausrüstung bewirkt")
	assert_string_contains(texts[0], "zu 85 % deinem Schaden")
	assert_string_contains(texts[1], "Prozent-Schaden")
	assert_string_contains(texts[2], "Phönixfeder")
	assert_string_contains(_texts_of("Farben")[0], "Blink")
