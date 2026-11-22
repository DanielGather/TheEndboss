extends DungeonInfoTestCase

# Regel 12 und PRD_Sockel_Praegen 7.1: Die Seite „Relikte“ erklärt Herkunft, Sockel (aus der
# `SocketConfig`), Prägen mit Kosten, nur im Dungeon und „gleiche nur einmal“, dazu alle Relikte
# mit Stufe, Sockeln und Wertebereich.


func test_the_relic_page_explains_the_rules_with_numbers_from_the_configs() -> void:
	var data := _build(1)
	var lines := _texts_of(data, "So funktionieren Relikte")

	assert_eq(data.find_section("So funktionieren Relikte").category, InfoSection.Category.RELICS)
	assert_has(
		lines,
		(
			"Beim Juwelier prägst du sie auf ein Item; dabei verschwinden sie. Sockel: 1, ab Meisterwerk"
			+ " 2; nur Kopf, Schultern, Halskette und Ring."
		)
	)
	assert_has(
		lines,
		(
			"Prägen kostet 5 Kupferbarren (Legendär und Verflucht 15 Kupferbarren); ein 1×2-Relikt"
			+ " braucht 2 Sockel."
		)
	)


func test_every_relic_is_listed_with_its_range_grouped_by_kind() -> void:
	var data := _build(1)
	var listed := 0
	for heading: String in [
		"Relikte: Fähigkeit",
		"Relikte: Karten",
		"Relikte: Beute",
		"Relikte: Fluch",
		"Relikte: Build"
	]:
		listed += _texts_of(data, heading).size()

	var catalog := load("res://src/config/relics/relic_catalog.tres") as RelicCatalog
	assert_eq(listed, catalog.relics.size())
	assert_has(
		_texts_of(data, "Relikte: Fähigkeit"),
		"Glutsplitter (Selten, 1 Sockel): Feuerball verursacht 10–20 % mehr Schaden."
	)
	assert_has(
		_texts_of(data, "Relikte: Karten"),
		"Seherauge (Legendär, 2 Sockel): Level-ups zeigen eine zusätzliche Karte."
	)
	assert_has(
		_texts_of(data, "Relikte: Fluch"),
		(
			"Verfluchte Münze (Verflucht, 2 Sockel): Du startest mit 10 Level-ups. Gegner haben"
			+ " 25 % mehr Leben."
		)
	)
