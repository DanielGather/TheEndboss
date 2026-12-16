extends GutTest

# Neu (PRD Balancing-Leiter 7, Regel 12; Wunsch von Daniel, 14.11.2026): Das "i" der Boss-Auswahl
# erklärt die gewählten Bedingungen: was wächst, die Bedingungen, die Belohnung und die Zielstärke.
# Echter Inhalt, Warlock mit zwei Bedingungen (zählt als Stufe 3): Leben ×1,4 (Gepanzert), Schaden
# ×1,25 (Wütend), Tempo ×1; +1 Karte in "Gut".

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Das „i“ des Warlock mit so vielen Bedingungen, dass sie als diese Stufe zählen.
func _build(tier: int) -> DungeonInfoData:
	var encounter := _content.get_boss_encounter("warlock")
	return BossTierInfoBuilder.build(
		encounter,
		BossConditionSet.create(
			encounter.tiers.condition_ids.slice(0, tier - 1), encounter.tiers, _content.boss_affixes
		),
		_content,
		_content.dungeon.info_ui,
		SoulShepherdFixture.naked_profile()
	)


## Das „i“ des Seelenhirten ohne Bedingung mit diesem Profil und dieser Encounter-Config.
func _build_soul_shepherd(
	profile: PlayerCombatProfile, encounter: BossEncounterConfig = null
) -> DungeonInfoData:
	return BossTierInfoBuilder.build(
		encounter if encounter != null else _content.get_boss_encounter("soul_shepherd"),
		BossConditionSet.new(),
		_content,
		_content.dungeon.info_ui,
		profile
	)


func _equipment_lines(data: DungeonInfoData) -> Array[String]:
	var texts: Array[String] = []
	for section in data.get_sections([InfoSection.Category.BOSS_EQUIPMENT]):
		for line in section.lines:
			texts.append(line.text)
	return texts


func test_the_soul_shepherd_shows_the_equipment_page_before_the_fight() -> void:
	# Wunsch von Daniel (20.11.2026): Die Seite steht im „i“, nicht in den Regeln im Kampf. In der
	# echten Config wachsen die Ziele nicht mit (Anteile 0): Faktoren × 1, Heilung 50 %.
	var data := _build_soul_shepherd(SoulShepherdFixture.strong_profile())

	assert_has(
		_equipment_lines(data),
		"Ziele haben × 1 Leben, Mechaniken machen × 1 Schaden, Heilung 50 %."
	)
	assert_not_null(data.find_section("Heilung"))


func test_the_equipment_page_uses_the_current_profile() -> void:
	# Mit den Anteilen 0,7 der Fixture: Schaden × 2 und Leben × 2,38 ergeben × 1,7 und × 1,97.
	var encounter := _content.get_boss_encounter("soul_shepherd").duplicate() as BossEncounterConfig
	encounter.soul_shepherd_gameplay = SoulShepherdFixture.gameplay_config()

	var data := _build_soul_shepherd(SoulShepherdFixture.strong_profile(), encounter)

	assert_has(
		_equipment_lines(data),
		"Ziele haben × 1,7 Leben, Mechaniken machen × 1,97 Schaden, Heilung 50 %."
	)


func test_the_warlock_has_no_equipment_page() -> void:
	assert_eq(_equipment_lines(_build(1)), [] as Array[String])


func _lines(data: DungeonInfoData, heading: String) -> Array[String]:
	var texts: Array[String] = []
	for line in data.find_section(heading).lines:
		texts.append(line.text)
	return texts


func test_the_title_names_boss_and_tier() -> void:
	assert_eq(_build(3).title, "Warlock, Stufe 3")


func test_the_growth_includes_the_affixes() -> void:
	var lines := _lines(_build(3), "Was auf dieser Stufe wächst")

	assert_eq(lines[0], "Leben von Boss und Zielen: ×1,40")
	assert_eq(lines[1], "Schaden aller Angriffe: ×1,25")
	assert_eq(lines[2], "Tempo (Laufen, Angriffe, Geschosse): ×1,00")
	assert_eq(lines[3], "Zielstärke: 198")


func test_the_affixes_and_the_reward_of_the_tier_are_listed() -> void:
	var data := _build(3)

	assert_eq(_lines(data, "Boss-Affixe").size(), 2)
	assert_string_starts_with(_lines(data, "Boss-Affixe")[0], "🛡 Gepanzert: ")
	assert_eq(_lines(data, "Belohnung"), ["Beute-Karten +1, Beute in Gut"] as Array[String])


func test_tier_one_has_no_affix_and_changes_nothing() -> void:
	var data := _build(1)

	assert_eq(_lines(data, "Was auf dieser Stufe wächst")[0], "Leben von Boss und Zielen: ×1,00")
	assert_eq(_lines(data, "Boss-Affixe"), ["keine Affixe"] as Array[String])
	assert_eq(_lines(data, "Belohnung"), ["Beute wie gewohnt"] as Array[String])
	assert_eq(_lines(data, "Boss-Stufen").size(), 2)
