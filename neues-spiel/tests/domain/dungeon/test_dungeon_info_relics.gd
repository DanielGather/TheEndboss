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
			+ " 2, Rahmen keine."
		)
	)
	assert_has(
		lines,
		(
			"Prägen kostet 5 Kupferbarren (Legendär und Verflucht 15 Kupferbarren); ein 1×2-Relikt"
			+ " braucht 2 Sockel."
		)
	)


func test_every_relic_is_listed_with_its_range() -> void:
	var lines := _texts_of(_build(1), "Alle Relikte")

	assert_eq(
		lines.size(),
		(load("res://src/config/relics/relic_catalog.tres") as RelicCatalog).relics.size()
	)
	assert_eq(
		lines[0], "Glutsplitter (Selten, 1 Sockel): Feuerball verursacht 10–20 % mehr Schaden."
	)
	assert_has(
		lines,
		(
			"Magnetstein (Selten, 1 Sockel): EXP-Orbs und Beute werden aus 30–60 %"
			+ " größerer Entfernung eingesammelt."
		)
	)
	assert_has(lines, "Seherauge (Legendär, 2 Sockel): Level-ups zeigen eine zusätzliche Karte.")
