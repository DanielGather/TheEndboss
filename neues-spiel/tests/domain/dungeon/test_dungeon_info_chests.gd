extends DungeonInfoTestCase

# Regel 12 und PRD_Beute_Fortschrittskette 4.3 und 8: Die Seite „Beute“ der Krypta erklärt die
# Truhen: wie oft sie fallen, dass man hinlaufen muss, die Stufen-Chancen dieser Dungeon-Stufe (je
# Stufe über 1 wandert 1 Gewicht von Bronze zu Gold), den Pech-Ausgleich und den Inhalt jeder Stufe.
# Der Schatz-Goblin nennt seine Truhe. Ohne Truhen-Tabellen oder abgeschaltet: nichts.


func _lines(tier: int, heading: String) -> Array[String]:
	return _texts_of(_build(tier), heading)


func test_the_drop_rules_and_the_tier_chances() -> void:
	var lines := _lines(1, "Truhen")

	assert_eq(lines[0], "Elites hinterlassen mit 4 % eine Truhe, höchstens 3 je Lauf")
	assert_eq(
		lines[1],
		(
			"Truhen kommen nicht zu dir: Lauf hin, um sie einzusammeln. Was am Ende noch liegt, ist"
			+ " verloren"
		)
	)
	assert_eq(lines[2], "Auf Stufe 1: Bronze 70 %, Silber 25 %, Gold 5 %")
	assert_eq(lines[3], "Gold sicher nach 25 Truhen ohne Gold")


# Wunsch von Daniel, 05.12.2026: „nach 1 Truhe“, aber „nach 25 Truhen“.
func test_a_gold_pity_after_one_chest_is_singular() -> void:
	_set_pity_after(1)

	assert_eq(_lines(1, "Truhen")[3], "Gold sicher nach 1 Truhe ohne Gold")


func test_higher_tiers_shift_bronze_to_gold() -> void:
	assert_eq(_lines(4, "Truhen")[2], "Auf Stufe 4: Bronze 67 %, Silber 25 %, Gold 8 %")


func test_the_bronze_chest_contents() -> void:
	assert_eq(
		_lines(1, "Bronze-Truhe"),
		(
			[
				"Kupferbarren – 3–6 Stück, immer",
				"Dazu 1 aus:",
				"Glutkohle – 1–3 Stück",
				"Geisteressenz – 1–3 Stück",
				"Knochenstaub – 1–3 Stück",
				"Eisenerz – 10 Stück, mit 5 % Chance ab Stufe 3",
				"Dazu 1 aus:",
				"Würfelmarke – 1 Stück",
				"Bannsiegel – 1 Stück",
				"Startfunke – 1 Stück",
				"Dazu 1 aus:",
				"Kleine Essenz – 1 Stück auf Stufe 1–5",
				"Mittlere Essenz – 1 Stück ab Stufe 3",
				"Große Essenz – 1 Stück ab Stufe 6",
				"Mit 5 % liegen 100 Gold dabei.",
			]
			as Array[String]
		)
	)


func test_the_gold_chest_contents() -> void:
	assert_eq(
		_lines(1, "Gold-Truhe"),
		(
			[
				"Kupferbarren – 10–16 Stück, immer",
				"Glutkohle – 2–5 Stück, immer",
				"Geisteressenz – 2–5 Stück, immer",
				"Knochenstaub – 2–5 Stück, immer",
				"Eisenerz – 20–40 Stück, mit 60 % Chance",
				"Dazu 2 aus:",
				"Würfelmarke – 1 Stück",
				"Bannsiegel – 1 Stück",
				"Startfunke – 1 Stück",
				"Dazu 1 aus:",
				"Kleine Essenz – 2 Stück auf Stufe 1–5",
				"Mittlere Essenz – 2 Stück ab Stufe 3",
				"Große Essenz – 2 Stück ab Stufe 6",
				"Dazu mit 100 % ein Relikt: 70 % Selten, 30 % Legendär oder Verflucht",
				"Mit 20 % liegen 100 Gold dabei.",
				# PRD Zauber, Auslöser, Runenwörter 6.2, Etappe 15.
				"Mit 5 % liegt eine Runentafel dabei, solange du ein Runenwort noch nicht kennst.",
			]
			as Array[String]
		)
	)


func test_silver_chests_can_hold_a_relic_and_bronze_chests_none() -> void:
	# PRD_Sockel_Praegen 9.
	assert_has(_lines(1, "Silber-Truhe"), "Dazu mit 35 % ein Relikt (Selten)")
	for line in _lines(1, "Bronze-Truhe"):
		assert_false(line.contains("Relikt"), line)


func test_the_upgrades_page_explains_consumables_and_banishing() -> void:
	# PRD_Verbrauchsgueter_Verbannen 4.2 und 5, Regel 12.
	var data := _build(1)
	var section := data.find_section("Verbrauchsgüter")

	assert_eq(section.category, InfoSection.Category.UPGRADES)
	var lines := _texts_of(data, "Verbrauchsgüter")
	assert_has(lines, "Würfelmarke: +1 Reroll in diesem Lauf. Höchstens 3 je Lauf.")
	assert_has(lines, "Startfunke: Du startest den Lauf mit einem Level-up. Höchstens 1 je Lauf.")
	assert_string_contains(lines[lines.size() - 1], "Verbannen:")


func test_the_sections_are_on_the_loot_page() -> void:
	var data := _build(1)
	for heading: String in ["Truhen", "Bronze-Truhe", "Silber-Truhe", "Gold-Truhe"]:
		assert_eq(data.find_section(heading).category, InfoSection.Category.DROPS, heading)


func test_the_treasure_goblin_names_its_chest() -> void:
	assert_has(_lines(1, "Schatz-Goblin"), "Dazu immer eine Truhe: Silber, mit 15 % Gold")


func test_the_loot_page_explains_rare_loot() -> void:
	# PRD 10: Schwelle 10 % aus der `LootFeedbackConfig`.
	assert_eq(
		_lines(1, "Seltene Beute"),
		(
			[
				"Beute mit weniger als 10 % Chance oder mit Pech-Ausgleich ist selten (Eisenerz)",
				(
					"Sie blitzt beim Fallen und beim Öffnen einer Truhe mit Klang auf und steht im"
					+ " Ergebnis oben in eigener Farbe"
				),
			]
			as Array[String]
		)
	)


func test_without_chest_tables_there_are_no_chest_sections() -> void:
	_dungeon.loot = _dungeon.loot.duplicate() as DungeonLootConfig
	_dungeon.loot.bronze_chest_tables = [] as Array[LootTableDef]

	var data := _build(1)

	assert_null(data.find_section("Truhen"))
	assert_null(data.find_section("Gold-Truhe"))
	assert_does_not_have(
		_texts_of(data, "Schatz-Goblin"), "Dazu immer eine Truhe: Silber, mit 15 % Gold"
	)


func test_switched_off_there_are_no_chest_sections() -> void:
	var chests := _game_content.dungeon.chests.duplicate() as ChestConfig
	chests.enabled = false
	_game_content.dungeon.chests = chests

	assert_null(_build(1).find_section("Truhen"))
