extends GutTest

# Wunsch von Daniel vom 20.11.2026 (Regel 12): Das „i“ der Boss-Auswahl hat die Seite „Beute“, damit
# man vor dem Kampf weiß, was dort droppen kann: die Item-Auswahl nach dem Sieg (Zahl der Teile und
# Qualität nach der Stufe), je Teil ein Abschnitt mit dem, was es würfeln kann (PRD Item-Affixe 4.2
# bis 4.5: Grundwerte und Affixe seiner Item-Art, Tiers nach der Boss-Stufe), und das Material
# (PRD_Beute_Fortschrittskette 4.5). Echte Configs: Warlock 2 Teile, auf Stufe 3 eins mehr in
# „Gut“; Tiers 5 bis 4, ab Stufe 3 4 bis 3 (warlock_gear_source.tres); Pools aus
# gear_affix_config.tres; Material wie im PRD. Erwartete Texte von Hand aus den Configs.

var _content: GameContent


func before_each() -> void:
	_content = SaveFixture.load_content()


func _build(boss_id: String, tier: int) -> DungeonInfoData:
	var info := DungeonInfoData.new()
	BossLootInfoBuilder.add_sections(info, _content.get_boss_encounter(boss_id), tier, _content)
	return info


func _texts_of(info: DungeonInfoData, heading: String) -> Array[String]:
	var texts: Array[String] = []
	var section := info.find_section(heading)
	assert_not_null(section, heading)
	if section == null:
		return texts
	for line in section.lines:
		texts.append(line.text)
	return texts


func _warlock_items() -> Array[GridEquipmentItemDef]:
	var items: Array[GridEquipmentItemDef] = []
	for drop in _content.get_boss_loot_table("warlock").drops:
		var item := _content.get_item(drop.item_id) as GridEquipmentItemDef
		# Der Stab hat keine Werte, sein Abschnitt hat einen eigenen Test.
		if drop.drop_chance > 0.0 and not item is StaffItemDef:
			items.append(item)
	return items


func test_the_offer_says_how_many_items_are_offered() -> void:
	assert_eq(
		_texts_of(_build("warlock", 1), "Beute-Auswahl"),
		(
			[
				"Nach dem Sieg wählst du eins von 2 Teilen aus:",
				(
					"Jedes Teil würfelt einen Grundwert und 2 Affixe, jeden Wert mit eigenem Tier; auf"
					+ " dieser Stufe T5 67 % · T4 33 % (Tier 1 ist der beste)."
				),
			]
			as Array[String]
		)
	)


func test_every_item_that_can_drop_has_a_section_with_its_pool_and_icon() -> void:
	var info := _build("warlock", 1)

	assert_gt(_warlock_items().size(), 2)
	for item in _warlock_items():
		var section := info.find_section(item.display_name)
		assert_not_null(section, item.display_name)
		if section == null:
			continue
		assert_eq(section.lines.size(), 2, item.display_name)
		assert_string_starts_with(section.lines[0].text, "Grundwert: ")
		assert_string_starts_with(section.lines[1].text, "2 Affixe aus: ")
		assert_eq(section.lines[0].icon_ref, item.icon_ref, item.display_name)


func test_a_piece_lists_the_base_values_and_affixes_of_its_slot() -> void:
	# Kopf: Grundwerte Leben und Barriere, acht Affixe (Pool HEAD der gear_affix_config.tres).
	assert_eq(
		_texts_of(_build("warlock", 1), "Warlock-Helm"),
		(
			[
				"Grundwert: Leben, Barriere",
				(
					"2 Affixe aus: Wirkungsbereich, Zustandsstärke, Feuerschaden, Frostschaden,"
					+ " Blitzschaden, Schaden mit Flächen und Auren, Abklingzeitverringerung,"
					+ " Lebensregeneration"
				),
			]
			as Array[String]
		)
	)


func test_a_count_affix_is_listed_only_where_the_boss_gives_it() -> void:
	# Hände: Der Warlock gibt Durchschlag und Kettensprung, das zusätzliche Geschoss nur der
	# Deathknight (count_affix_gates der beiden Quellen).
	var warlock_affixes := _texts_of(_build("warlock", 1), "Warlock-Handschuhe")[1]
	var deathknight_affixes := _texts_of(_build("deathknight", 1), "Todesritter-Panzerhandschuhe")[1]

	assert_eq(
		warlock_affixes,
		(
			"2 Affixe aus: Schaden mit Geschossen, Geschosstempo, Kritischer Schaden,"
			+ " Kritische Trefferchance, Durchschlag, Kettensprung"
		)
	)
	assert_string_ends_with(deathknight_affixes, ", Kettensprung, Zusätzliches Geschoss")


func test_a_count_affix_is_listed_only_from_the_tier_of_its_gate() -> void:
	var loot_table := _content.get_boss_loot_table("warlock").duplicate() as BossLootTable
	loot_table.gear_source = loot_table.gear_source.duplicate(true) as GearSourceDef
	for gate in loot_table.gear_source.count_affix_gates:
		gate.from_tier = 3 if gate.affix_id == &"extra_chain_jump" else 1
	_content.boss_loot_tables = [loot_table] as Array[BossLootTable]

	var early_affixes := _texts_of(_build("warlock", 2), "Warlock-Handschuhe")[1]
	var late_affixes := _texts_of(_build("warlock", 3), "Warlock-Handschuhe")[1]

	assert_string_ends_with(early_affixes, ", Kritische Trefferchance, Durchschlag")
	assert_string_ends_with(late_affixes, ", Durchschlag, Kettensprung")


func test_a_staff_shows_its_rune_slots_and_its_trait() -> void:
	# Stab des Hexers: 2 Plätze für Unterstützungs-Runen, Eigenschaft Brennglas (PRD 4.3).
	var staff := _content.get_item("warlock_staff") as StaffItemDef

	var texts := _texts_of(_build("warlock", 1), staff.display_name)

	assert_eq(texts.size(), 3)
	assert_eq(texts[0], "Runenplätze: 1 Fertigkeits-Rune, 2 Unterstützungs-Runen")
	assert_eq(texts[1], "Angriffsschaden des Stabs: 102 %")
	assert_string_starts_with(texts[2], "Brennglas: ")


func test_a_higher_tier_offers_more_items_in_a_better_quality_and_better_tiers() -> void:
	var info := _build("warlock", 3)

	assert_eq(
		_texts_of(info, "Beute-Auswahl"),
		(
			[
				"Nach dem Sieg wählst du eins von 3 Teilen aus:",
				"Auf dieser Stufe in der Qualität „Gut“.",
				(
					"Jedes Teil würfelt einen Grundwert und 2 Affixe, jeden Wert mit eigenem Tier; auf"
					+ " dieser Stufe T4 67 % · T3 33 % (Tier 1 ist der beste)."
				),
			]
			as Array[String]
		)
	)


func test_a_window_with_one_tier_names_only_that_tier() -> void:
	var loot_table := _content.get_boss_loot_table("warlock").duplicate() as BossLootTable
	loot_table.gear_source = loot_table.gear_source.duplicate(true) as GearSourceDef
	loot_table.gear_source.windows[0].best_tier = 5
	_content.boss_loot_tables = [loot_table] as Array[BossLootTable]

	assert_eq(
		_texts_of(_build("warlock", 1), "Beute-Auswahl")[1],
		(
			"Jedes Teil würfelt einen Grundwert und 2 Affixe, auf dieser Stufe in Tier 5"
			+ " (Tier 1 ist der beste)."
		)
	)


func test_the_material_shows_what_always_comes_and_what_has_a_chance() -> void:
	assert_eq(
		_texts_of(_build("warlock", 1), "Material nach dem Sieg"),
		(
			[
				"Kupferbarren – 10–15 Stück, immer",
				"Glutkohle – 3–5 Stück, immer",
				"Eisenerz – 20–30 Stück, mit 30 % Chance",
				"Höllenfunke – 1 Stück, mit 50 % Chance · für „Nachglühen“ in der Schmiede",
			]
			as Array[String]
		)
	)


func test_the_soul_shepherd_without_items_shows_only_his_material() -> void:
	var info := _build("soul_shepherd", 1)

	assert_null(info.find_section("Beute-Auswahl"))
	assert_has(_texts_of(info, "Material nach dem Sieg"), "Geisteressenz – 4–6 Stück, immer")


func test_every_boss_has_a_loot_page_with_material() -> void:
	for encounter in _content.boss_encounters:
		# Die Beute des Archivars kommt mit seinem Loot (PRD Boss4_Archivar, Abschnitt 14).
		if encounter.boss_id == "archivist":
			continue
		var info := _build(encounter.boss_id, 1)
		assert_eq(
			info.get_categories(),
			[InfoSection.Category.BOSS_LOOT] as Array[InfoSection.Category],
			encounter.boss_id
		)
		var material := info.find_section("Material nach dem Sieg")
		assert_not_null(material, encounter.boss_id)
		assert_ne(material.lines[0].icon_ref, "", encounter.boss_id)


func test_every_boss_names_the_rune_he_may_give() -> void:
	# Neu (PRD Stäbe/Runen/Passivbaum 5.8): 25 %, ab Boss-Stufe 3 auf Stufe 2; auch der Archivar,
	# der kein Material hat. Seit PRD Kettenblitz/Pulsschlag 6 (Etappe 9) 35 %, seit dem Shop-Umbau
	# (07.12.) 39 %.
	assert_eq(
		_texts_of(_build("warlock", 1), "Rune"),
		["39 % auf eine Unterstützungs- oder Auslöser-Rune der Stufe 1"] as Array[String]
	)
	assert_eq(
		_texts_of(_build("archivist", 3), "Rune"),
		["39 % auf eine Unterstützungs- oder Auslöser-Rune der Stufe 2"] as Array[String]
	)
