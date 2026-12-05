extends DungeonInfoTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 10, Etappe 6, Regel 12): Die Seite des Passivbaums im
# Regeln-Fenster erklärt auch Sektoren, Wegknoten, Fassungen und die Begriffe, und nennt keine
# Schlüsselknoten mehr, die jetzt Runen sind.


func test_the_page_of_the_passive_tree_explains_sectors_sockets_and_terms() -> void:
	var data := _build()

	for heading: String in ["Sektoren und Wegknoten", "Fassungen", "Begriffe des Baums"]:
		var section := data.find_section(heading)
		assert_not_null(section, heading)
		if section != null:
			assert_eq(section.category, InfoSection.Category.PASSIVE_TREE, heading)


func test_the_intro_explains_the_kinds_of_nodes() -> void:
	var intro := " ".join(_texts_of(_build(), "So funktioniert der Passivbaum"))

	assert_string_contains(intro, "Wegknoten")
	assert_string_contains(intro, "Schlüsselknoten")
	assert_string_contains(intro, "Fassungen")
	assert_false(intro.contains("Feuerball"), "der Baum gilt für jede Fähigkeit")


func test_all_keystones_are_listed_and_the_former_ones_are_gone() -> void:
	var keystones := _texts_of(_build(), "Schlüsselknoten")

	assert_eq(keystones.size(), 18, "seit PRD Zauber, Auslöser, Runenwörter Etappe 7")
	var text := " ".join(keystones)
	for keystone_name: String in [
		"Scharfschütze", "Aschenmeer", "Trollblut", "Bollwerk", "Blutzoll"
	]:
		assert_string_contains(text, keystone_name + ": ")
	assert_false(text.contains("Durchbohrende Glut"), "ist jetzt eine Rune")
	assert_false(text.contains("Glutbersten:"), "ist jetzt eine Rune")
	# Die Werte stehen einzeln dahinter, der Text wiederholt sie nicht (Wunsch vom 15.11.2026).
	assert_string_contains(
		text, "Bollwerk: Tauscht Angriffsschaden gegen Leben. (+25 % Leben, -15 % Angriffsschaden)"
	)
