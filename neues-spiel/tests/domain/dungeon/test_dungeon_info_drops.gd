extends DungeonInfoTestCase

# Neu (PRD Fähigkeiten-Upgrades 11.3 und 17.23): Die Beute in der Info-Box kommt aus den
# Drop-Tabellen
# der Gegner (dem bestehenden Drop-System), mit Häufigkeit nach den Schwellen der Config, Menge und
# Quelle; gleiche Items werden zusammengefasst, ein neues Item erscheint ohne Codeänderung.


func test_the_drops_come_from_the_drop_tables_of_the_enemies() -> void:
	var drops := _texts_of(_build(), "Beute")

	assert_eq(drops[0], "Kupfererz – häufig (ca. 30 %), 1–3 Stück – alle Gegner")
	assert_eq(drops[1], "Kupferbarren – gelegentlich (ca. 5 %), 1 Stück – alle Gegner")
	assert_eq(drops[drops.size() - 2], "EXP-Orbs (jeder Gegner)")


func test_the_frequency_word_follows_the_thresholds_of_the_config() -> void:
	var display := DropDisplayConfig.new()

	assert_eq(display.get_frequency(0.20), DropFrequency.Frequency.COMMON)
	assert_eq(display.get_frequency(0.199), DropFrequency.Frequency.UNCOMMON)
	assert_eq(display.get_frequency(0.05), DropFrequency.Frequency.UNCOMMON)
	assert_eq(display.get_frequency(0.049), DropFrequency.Frequency.RARE)
	display.common_from = 0.5
	assert_eq(display.get_frequency(0.3), DropFrequency.Frequency.UNCOMMON)


func test_without_the_percentage_the_chance_is_only_a_word() -> void:
	_game_content.dungeon.drop_display = _game_content.dungeon.drop_display.duplicate()
	_game_content.dungeon.drop_display.show_percent = false

	var drops := _texts_of(_build(), "Beute")

	assert_eq(drops[0], "Kupfererz – häufig, 1–3 Stück – alle Gegner")


func test_the_same_item_of_several_enemies_becomes_one_line_with_all_sources() -> void:
	var drops := _texts_of(_build(), "Beute")

	var ore_lines := 0
	for text in drops:
		ore_lines += 1 if text.begins_with("Kupfererz") else 0
	assert_eq(ore_lines, 1)


func test_without_merging_every_enemy_gets_its_own_line_per_item() -> void:
	_game_content.dungeon.drop_display = _game_content.dungeon.drop_display.duplicate()
	_game_content.dungeon.drop_display.merge_same_items = false

	var drops := _texts_of(_build(), "Beute")

	var ore_lines := 0
	for text in drops:
		ore_lines += 1 if text.begins_with("Kupfererz") else 0
	assert_eq(ore_lines, 3, "ein Eintrag je Gegner")
	assert_true(_any_contains(drops, "nur Skelett"))


func test_a_new_drop_item_appears_without_a_change_in_the_code() -> void:
	var skeleton := _game_content.dungeon.get_enemy("skeleton_melee").duplicate() as EnemyDef
	var extra := ItemDropDef.new()
	extra.item_id = "ingot_iron"
	extra.drop_chance_percent = 1.0
	skeleton.drops = skeleton.drops.duplicate()
	skeleton.drops.append(extra)
	var enemies: Array[EnemyDef] = []
	for enemy in _game_content.dungeon.enemies:
		enemies.append(skeleton if enemy.id == skeleton.id else enemy)
	_game_content.dungeon.enemies = enemies

	var drops := _texts_of(_build(), "Beute")

	assert_true(_any_contains(drops, "Eisenbarren – selten (ca. 1 %)"), str(drops))
	assert_true(_any_contains(drops, "nur Skelett"))


func test_a_higher_tier_shows_its_bonus_and_the_raised_chances() -> void:
	# Seit 21.11.2026 (Wunsch von Daniel): Die Chancen steigen bis Stufe 10 auf höchstens 40 %.
	# Stufe 10 hebt Kupfererz (30 %) und Kupferbarren (5 %) also beide auf 40 %.
	_dungeon.drop_chance_max_percent = 40.0

	var drops := _texts_of(_build(10), "Beute")

	assert_eq(drops[0], "Diese Stufe: höhere Drop-Chancen (sie steigen bis Stufe 10 auf 40 %)")
	assert_eq(drops[1], "Kupfererz – häufig (ca. 40 %), 1–3 Stück – alle Gegner")
	assert_eq(drops[2], "Kupferbarren – häufig (ca. 40 %), 1 Stück – alle Gegner")
	assert_false(_texts_of(_build(1), "Beute")[0].begins_with("Diese Stufe"))


func test_the_magnet_has_the_last_line_of_the_drops() -> void:
	# PRD_Magnet_Pickup 3: „Magnet – erscheint alle 60 s, zieht alle EXP und Beute zu dir“.
	var drops := _texts_of(_build(), "Beute")

	assert_eq(
		drops[drops.size() - 1], "Magnet – erscheint alle 60 s, zieht alle EXP und Beute zu dir"
	)


func test_the_magnet_line_follows_the_config_and_a_disabled_magnet_has_none() -> void:
	var dungeon_config := _game_content.dungeon.dungeon_config.duplicate() as DungeonConfig
	dungeon_config.magnet = dungeon_config.magnet.duplicate() as MagnetPickupConfig
	_game_content.dungeon.dungeon_config = dungeon_config
	dungeon_config.magnet.interval_s = 45.0
	assert_string_contains(" ".join(_texts_of(_build(), "Beute")), "erscheint alle 45 s")

	dungeon_config.magnet.enabled = false
	assert_false(" ".join(_texts_of(_build(), "Beute")).contains("Magnet"))
