extends GutTest
## Die Seite „Beute“ im „i“ der Dungeon-Auswahl nennt die Ausrüstung des Dungeons (PRD Item-Affixe
## 7, Etappe 10): Teile, Stäbe, Fundchancen, die Tiers der gewählten Stufe und die Fenster aller
## Stufen. Erwartete Werte aus `crypt_gear.tres` und `graveyard_gear.tres` (breite Fenster, Daniel
## 08.12.): Krypta immer T6–T4 mit 4 : 2 : 1 (1–2), 3 : 2 : 1 (3–5), 1 : 1 : 1 (6–9), 1 : 2 : 2 (ab
## 10); Friedhof immer T4–T1 mit 8 : 4 : 2 : 1, 4 : 3 : 2 : 1, 2 : 2 : 2 : 1, 1 : 2 : 2 : 2 (10–14),
## 1 : 1 : 2 : 2 (ab 15); Durchschlag und Kettensprung ab Friedhof 1, Geschoss ab Friedhof 6.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const BEST_IS_ONE: String = "(Tier 1 ist der beste)."

var content: GameContent


func before_all() -> void:
	content = load(GAME_CONTENT_PATH) as GameContent


func _texts(dungeon_id: String, tier: int) -> Array[String]:
	var dungeon := content.dungeon.get_dungeon(dungeon_id)
	var texts: Array[String] = []
	for section in GearDropInfoBuilder.build(content, dungeon, tier, content.dungeon.info_ui):
		assert_eq(section.category, InfoSection.Category.DROPS, "auf der Seite Beute")
		for line in section.lines:
			texts.append(line.text)
	return texts


func _tone_of(dungeon_id: String, tier: int, text: String) -> InfoLine.Tone:
	var dungeon := content.dungeon.get_dungeon(dungeon_id)
	for section in GearDropInfoBuilder.build(content, dungeon, tier, content.dungeon.info_ui):
		for line in section.lines:
			if line.text == text:
				return line.tone
	return InfoLine.Tone.WORSE


func test_the_crypt_names_its_pieces_chances_and_staff() -> void:
	var texts := _texts("crypt", 1)

	assert_has(texts, "Fundchancen: 0,02 % je normalem Gegner, 1,5 % je Elite-Gegner.")
	assert_has(
		texts,
		(
			"Truhen: Bronze zu 35 % mit 1 Stück, Silber mit 1 Stück, Gold mit 2 Stück; der"
			+ " Schatz-Goblin gibt 1 Stück."
		)
	)
	assert_has(
		texts,
		"Teile: Helm, Brustpanzer, Schulterplatten, Beinschienen, Handschuhe, Stiefel, Amulett, Ring"
	)
	assert_has(texts, "Stab (10 % der Funde): Kupferstab des Lehrmeisters")


func test_the_tiers_of_the_chosen_stage() -> void:
	assert_has(
		_texts("crypt", 1),
		(
			"Jedes Teil würfelt einen Grundwert und 2 Affixe, jeden Wert mit eigenem Tier; auf"
			+ " dieser Stufe T6 57 % · T5 29 % · T4 14 % "
			+ BEST_IS_ONE
		)
	)
	assert_has(
		_texts("crypt", 7),
		(
			"Jedes Teil würfelt einen Grundwert und 2 Affixe, jeden Wert mit eigenem Tier; auf"
			+ " dieser Stufe T6 33 % · T5 33 % · T4 33 % "
			+ BEST_IS_ONE
		)
	)


func test_all_windows_of_the_crypt_with_the_chosen_one_marked() -> void:
	var texts := _texts("crypt", 4)

	for window_text: String in [
		"Stufe 1–2: T6 57 % · T5 29 % · T4 14 %",
		"Stufe 3–5: T6 50 % · T5 33 % · T4 17 %",
		"Stufe 6–9: T6 33 % · T5 33 % · T4 33 %",
		"ab Stufe 10: T6 20 % · T5 40 % · T4 40 %",
	]:
		assert_has(texts, window_text)
	assert_eq(_tone_of("crypt", 4, "Stufe 3–5: T6 50 % · T5 33 % · T4 17 %"), InfoLine.Tone.BETTER)
	assert_eq(_tone_of("crypt", 4, "Stufe 1–2: T6 57 % · T5 29 % · T4 14 %"), InfoLine.Tone.NORMAL)


func test_the_graveyard_never_goes_below_tier_four() -> void:
	var texts := _texts("graveyard", 15)

	assert_has(texts, "Stufe 1–2: T4 53 % · T3 27 % · T2 13 % · T1 7 %")
	assert_has(texts, "Stufe 3–5: T4 40 % · T3 30 % · T2 20 % · T1 10 %")
	assert_has(texts, "Stufe 6–9: T4 29 % · T3 29 % · T2 29 % · T1 14 %")
	assert_has(texts, "Stufe 10–14: T4 14 % · T3 29 % · T2 29 % · T1 29 %")
	assert_has(texts, "ab Stufe 15: T4 17 % · T3 17 % · T2 33 % · T1 33 %")
	assert_eq(
		_tone_of("graveyard", 15, "ab Stufe 15: T4 17 % · T3 17 % · T2 33 % · T1 33 %"),
		InfoLine.Tone.BETTER
	)


func test_count_affixes_appear_from_their_stage_on() -> void:
	assert_has(_texts("graveyard", 1), "Auf dieser Stufe auch möglich: Durchschlag, Kettensprung")
	assert_has(
		_texts("graveyard", 6),
		"Auf dieser Stufe auch möglich: Durchschlag, Kettensprung, Zusätzliches Geschoss"
	)
	assert_false(
		_texts("crypt", 10).any(func(text: String) -> bool: return text.begins_with("Auf dieser"))
	)


func test_a_dungeon_without_gear_has_no_gear_section() -> void:
	var dungeon := content.dungeon.get_dungeon("crypt").duplicate() as DungeonDef
	dungeon.loot = null

	assert_eq(GearDropInfoBuilder.build(content, dungeon, 1, content.dungeon.info_ui).size(), 0)


func test_the_rules_window_of_the_dungeon_shows_the_gear() -> void:
	var full := CharacterStats.compute_final_stats(
		[] as Array[GridItemEntry],
		content,
		{},
		null,
		null,
		{},
		0,
		null,
		GearAffixStore.create_empty()
	)
	var data := DungeonInfoBuilder.build(
		content,
		content.dungeon.get_dungeon("crypt"),
		1,
		full,
		DungeonStatCalc.compute_dungeon_stats(full, content),
		load("res://src/config/dungeon/ability_list_ui_config.tres") as AbilityListUiConfig
	)
	var headings: Array[String] = []
	for section in data.get_sections([InfoSection.Category.DROPS] as Array[InfoSection.Category]):
		headings.append(section.heading)

	assert_has(headings, content.dungeon.info_ui.gear_drop_heading)
