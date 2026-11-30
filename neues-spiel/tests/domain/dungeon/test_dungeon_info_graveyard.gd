extends DungeonInfoTestCase

# PRD_Dungeon2_Friedhof, Regel 12: Das Regeln-Fenster des Friedhofs erklärt die unendliche Karte und
# zeigt den Ghul als Gegner (Karte aus dem Pool), die Krypta nicht mehr.


func _use_graveyard() -> void:
	_dungeon = _game_content.dungeon.get_dungeon("graveyard").duplicate() as DungeonDef
	_dungeon.drop_chance_max_percent = 0.0


func test_the_overview_explains_the_endless_map() -> void:
	_use_graveyard()
	var data := _build(1)

	var rules := _texts_of(data, _game_content.dungeon.info_ui.rules_heading)
	assert_true(rules.has(_dungeon.map.rules_text), str(rules))


func test_the_ghoul_has_a_card_in_the_graveyard_but_not_in_the_crypt() -> void:
	var crypt_data := _build(1)
	assert_eq(_texts_of(crypt_data, "Ghul"), [] as Array[String], "nicht mehr in der Krypta")

	_use_graveyard()
	var ghoul := _texts_of(_build(1), "Ghul")
	assert_eq(ghoul[0], "Kommt von Anfang an", str(ghoul))
	assert_true(ghoul.has("Schaden: 15 pro Treffer, alle 0,8 s"), str(ghoul))


func test_the_crypt_overview_has_no_map_line() -> void:
	var rules := _texts_of(_build(1), _game_content.dungeon.info_ui.rules_heading)
	var graveyard := _game_content.dungeon.get_dungeon("graveyard")
	assert_false(rules.has(graveyard.map.rules_text))


func test_the_plague_ghoul_has_a_card_with_its_spit_and_its_puddle() -> void:
	_use_graveyard()
	var plague := _texts_of(_build(1), "Seuchen-Ghul")

	assert_eq(plague[0], "Kommt ab Minute 1", str(plague))
	assert_true(plague.has("Schaden: 15 pro Schleimklumpen, alle 3,5 s"), str(plague))
	assert_true(
		_any_contains(plague, "Giftpfütze (Radius 90) für 2 s: 15 Schaden pro Sekunde"), str(plague)
	)


func _all_texts(data: DungeonInfoData) -> Array[String]:
	var texts: Array[String] = []
	for section in data.get_sections():
		for line in section.lines:
			texts.append(line.text)
	return texts


func test_iron_ore_and_iron_ingots_show_up_in_the_graveyard_loot() -> void:
	_use_graveyard()
	var graveyard := _all_texts(_build(1))
	assert_true(_any_contains(graveyard, "Eisenerz"))
	assert_true(_any_contains(graveyard, "Eisenbarren"))
