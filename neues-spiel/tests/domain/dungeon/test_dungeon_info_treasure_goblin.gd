extends DungeonInfoTestCase

# Regel 12 und PRD_Beute_Fortschrittskette 4.3 und 7: Die Seite „Beute“ der Krypta erklärt den
# Schatz-Goblin. Chance je Lauf: 8 Prüfungen (60 s bis 270 s, alle 30 s; die letzten 20 s der 300 s
# ohne) zu je 5 %: 1 − 0,95^8 ≈ 34 %. Dazu Verhalten, Spritzer und Jackpot (Eisenerz × 10).


func test_the_crypt_explains_its_treasure_goblin() -> void:
	var lines := _texts_of(_build(1), "Schatz-Goblin")

	assert_eq(lines[0], "Selten: in etwa 34 % der Läufe, nach 6 Läufen ohne ihn sicher")
	assert_eq(lines[1], "Er greift nicht an, flieht vor dir und entkommt nach 15 s")
	assert_eq(lines[2], "Je 20 % verlorenes Leben lässt er Beute fallen")
	assert_eq(lines[3], "Erlegt bringt er:")
	assert_has(lines, "Kupferbarren – 15–25 Stück, immer")
	assert_has(lines, "Eisenerz – 20–40 Stück, mit 50 % Chance")


func test_the_section_is_on_the_loot_page() -> void:
	var section := _build(1).find_section("Schatz-Goblin")

	assert_eq(section.category, InfoSection.Category.DROPS)


func test_without_a_jackpot_there_is_no_section() -> void:
	_dungeon.loot = null

	assert_null(_build(1).find_section("Schatz-Goblin"))


func test_when_switched_off_there_is_no_section() -> void:
	var goblin := _game_content.dungeon.treasure_goblin.duplicate() as TreasureGoblinConfig
	goblin.enabled = false
	_game_content.dungeon.treasure_goblin = goblin

	assert_null(_build(1).find_section("Schatz-Goblin"))
