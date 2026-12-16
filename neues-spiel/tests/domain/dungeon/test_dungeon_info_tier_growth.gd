extends DungeonInfoTestCase

# Neu (Wunsch von Daniel vom 21.11.2026): Der Reiter „Gegner“ zeigt die Werte der gewählten Stufe
# (vorher immer die von Stufe 1) mit dem Faktor gegenüber Stufe 1, und der Überblick sagt, was die
# Stufe schwerer macht. Echte Kurven: Leben ×1,18 je Stufe, Schaden ×1,1, Lauf-, Angriffs- und
# Geschosstempo +1 % je Stufe, Credits des Spielleiters +3 % je Stufe, Elite-Chance 2 % × (1 + 10 %
# je Stufe), ab Stufe 10 1 bis 2 Affixe. Skelett: 10 Leben, 15 Schaden alle 0,8 s, Tempo 240, 22
# EXP. Stufe 10 = 9 Schritte: Leben ×4,44, Schaden ×2,36, Tempo ×1,09, Credits ×1,27, Elite 3,8 %.

const SKELETON: String = "Skelett"
const GROWTH_10: String = "Was Stufe 10 schwerer macht"


func test_tier_1_shows_the_base_values_of_an_enemy_without_factor() -> void:
	var skeleton := _texts_of(_build(1), SKELETON)

	assert_has(skeleton, "Leben: 10")
	assert_has(skeleton, "Schaden: 15 pro Treffer, alle 0,8 s")
	assert_has(skeleton, "Lauftempo: 240")
	assert_has(skeleton, "EXP: 22")


func test_a_higher_tier_shows_the_values_of_that_tier_with_their_factor() -> void:
	var skeleton := _texts_of(_build(10), SKELETON)

	# 10 × 1,3^9 = 106,04; 15 × 1,13^9 = 45,06; 240 × 1,09 = 261,6; 0,8 s / 1,09 = 0,73 s.
	assert_has(skeleton, "Leben: 106,04 (×10,6)")
	assert_has(skeleton, "Schaden: 45,06 (×3) pro Treffer, alle 0,73 s")
	assert_has(skeleton, "Lauftempo: 261,6 (×1,09)")
	assert_has(skeleton, "EXP: 22", "EXP wachsen nicht")


func test_big_values_get_thousands_separators() -> void:
	# Stufe 50: 10 × 1,3^49 = 3.830.225 Leben (×383.022).
	assert_has(_texts_of(_build(50), SKELETON), "Leben: 3.830.225 (×383.022)")


func test_the_overview_says_what_the_tier_makes_harder() -> void:
	_dungeon.drop_chance_max_percent = 40.0
	var data := _build(10)

	assert_eq(data.find_section(GROWTH_10).category, InfoSection.Category.OVERVIEW)
	assert_eq(
		_texts_of(data, GROWTH_10),
		(
			[
				"Leben der Gegner ×10,6",
				"Leben der Gegner: +25 % je Minute",
				"Schaden der Gegner ×3",
				"Tempo der Gegner: Laufen ×1,09, Angriffe ×1,09, Geschosse ×1,09",
				"Mehr Gegner: Credits des Spielleiters ×1,27",
				"Elite-Chance zu Beginn: 3,8 % (Stufe 1: 2 %)",
				"Affixe pro Elite: 1 bis 2",
				"Drop-Chancen steigen bis Stufe 10 auf 40 %",
			]
			as Array[String]
		)
	)


func test_without_a_drop_boost_the_overview_leaves_the_drops_out() -> void:
	var growth := _texts_of(_build(10), GROWTH_10)

	assert_eq(growth.size(), 7)
	assert_false(_any_contains(growth, "Drop-Chancen"))


func test_tier_1_has_nothing_that_grows() -> void:
	assert_null(_build(1).find_section("Was Stufe 1 schwerer macht"))
