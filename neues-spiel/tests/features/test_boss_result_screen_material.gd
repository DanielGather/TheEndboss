extends BossResultScreenTestCase

# PRD_Beute_Fortschrittskette 4.5 und 6: Unter der Item-Auswahl zeigt das Ergebnis eines Boss-Siegs
# das schon gebuchte Material (Überschrift, je Item Symbol, Menge und Name, in der Reihenfolge der
# Items) und einmal je Spielstand den Hinweis zum ersten Eisenerz. Ohne Material und nach einer
# Niederlage bleibt der Abschnitt weg.

const HINT: String = "Eisenerz gefunden! Schmelze es ab Schmelze-Level 10 zu Eisenbarren."


func _heading(screen: BossResultScreen) -> Label:
	return screen.get_node("%MaterialHeadingLabel") as Label


func test_the_material_of_the_victory_is_listed_below_the_offer() -> void:
	var screen := build_screen()
	screen.show_victory(WARLOCK, build_offer())

	screen.show_material({"glow_coal": 4, "ingot_copper": 12} as Dictionary[String, int], "")

	assert_true(_heading(screen).visible)
	assert_eq(_heading(screen).text, "Material:")
	assert_eq(screen.get_material_texts(), ["12× Kupferbarren", "4× Glutkohle"] as Array[String])
	assert_eq(screen.get_loot_hint(), "")


func test_the_first_iron_ore_shows_the_hint() -> void:
	var screen := build_screen()
	screen.show_victory(WARLOCK, null)

	screen.show_material({"raw_ore_iron": 2} as Dictionary[String, int], HINT)

	assert_eq(screen.get_loot_hint(), HINT)


func test_without_material_and_after_a_defeat_the_section_is_hidden() -> void:
	var screen := build_screen()
	screen.show_victory(WARLOCK, null)
	screen.show_material({"ingot_copper": 12} as Dictionary[String, int], HINT)

	screen.show_defeat()

	assert_false(_heading(screen).visible)
	assert_eq(screen.get_material_texts(), [] as Array[String])
	assert_eq(screen.get_loot_hint(), "")
