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
	assert_eq(texts[0], "Phase 1 ab 0:00")
	assert_eq(texts[1], "Phase 2 ab 2:40")
	assert_eq(texts[2], "Phase 3 ab 5:30")
	assert_string_contains(texts[3], "nicht unter 70 %, in Phase 2 nicht unter 40 %")


func test_the_enrage_names_its_time() -> void:
	assert_eq(_texts_of("Wut")[0], "Nach 8:00 tötet er dich. 10 s vorher schließt sich das Archiv.")
