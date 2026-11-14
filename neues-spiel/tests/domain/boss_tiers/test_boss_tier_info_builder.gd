extends GutTest

# Neu (PRD Balancing-Leiter 7, Regel 12; Wunsch von Daniel, 14.11.2026): Das "i" der Boss-Auswahl
# erklärt eine Stufe: was wächst (mit den Affixen eingerechnet), die Affixe, die Belohnung, die
# Zielstärke und wie Boss-Stufen funktionieren. Echter Inhalt, Warlock Stufe 3: Leben 1,15² × 1,4 =
# 1,85, Schaden 1,08² × 1,25 = 1,46, Tempo 1,06; Gepanzert und Wütend; +1 Karte in "Gut".

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _build(tier: int) -> DungeonInfoData:
	return BossTierInfoBuilder.build(
		_content.get_boss_encounter("warlock"), tier, _content, _content.dungeon.info_ui
	)


func _lines(data: DungeonInfoData, heading: String) -> Array[String]:
	var texts: Array[String] = []
	for line in data.find_section(heading).lines:
		texts.append(line.text)
	return texts


func test_the_title_names_boss_and_tier() -> void:
	assert_eq(_build(3).title, "Warlock, Stufe 3")


func test_the_growth_includes_the_affixes() -> void:
	var lines := _lines(_build(3), "Was auf dieser Stufe wächst")

	assert_eq(lines[0], "Leben von Boss und Zielen: ×1,85")
	assert_eq(lines[1], "Schaden aller Angriffe: ×1,46")
	assert_eq(lines[2], "Tempo (Laufen, Angriffe, Geschosse): ×1,06")
	assert_string_starts_with(lines[3], "Zielstärke: ")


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
