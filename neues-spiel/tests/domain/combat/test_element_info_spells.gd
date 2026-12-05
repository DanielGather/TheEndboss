extends DungeonInfoTestCase

# Neu (PRD Kettenblitz/Pulsschlag, Etappe 10): Die Seite „Elemente und Zustände“ kennt Zauber mit
# anderem Element als Feuer; neben `test_element_info_builder.gd`, weil der voll ist.


# PRD Kettenblitz/Pulsschlag, Etappe 10: Seit es den Kettenblitz gibt, ist nicht mehr alles Feuer.
func test_the_introduction_names_the_chain_lightning_as_lightning() -> void:
	var intro := _build(1).find_section("Elemente").lines[0].text

	assert_string_contains(intro, "Der Kettenblitz macht Blitzschaden")
	assert_false(intro.contains("Deine Fähigkeiten machen Feuerschaden"))


# PRD Zauber, Auslöser, Runenwörter, Etappe 8: Die Frostlanze ist von sich aus Frost.
func test_the_introduction_names_the_frost_lance_as_frost() -> void:
	var intro := _build(1).find_section("Elemente").lines[0].text

	assert_string_contains(intro, "die Frostlanze Frostschaden")
