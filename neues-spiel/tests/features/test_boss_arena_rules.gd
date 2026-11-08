extends ArenaCombatTestCase

# Zu den Boss-Regeln des Warlock (Regel 12, PRD Warlock-Mechaniken Abschnitt 7 Punkt 6) gibt es
# keine Referenz in TheIdle: alle Tests sind neu. Das Pausenmenü des Boss-Kampfes bietet gegen den
# Warlock den Knopf "Boss-Regeln" an; er öffnet das Regeln-Fenster der Dungeons mit den Seiten
# "Angriffe" und "Phasen und Wut". Gegen keinen Boss (Übungsziel) gibt es den Knopf nicht.


## Ein Warlock mit allen drei Angriffen (die Tests der Fixture schalten sie sonst aus).
func _gameplay_with_all_attacks() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.arcane_orb.enabled = true
	gameplay.sweep_wall.enabled = true
	gameplay.rotating_beams.enabled = true
	return gameplay


func _rules_button_of(arena: BossArena) -> Button:
	return arena.get_node("%PauseMenu").get_rules_button() as Button


func test_the_pause_menu_offers_the_boss_rules_against_the_warlock() -> void:
	var arena := build_arena_with_boss()

	assert_true(_rules_button_of(arena).visible)
	assert_eq(_rules_button_of(arena).text, "Boss-Regeln")


func test_the_pause_menu_has_no_rules_button_without_a_boss() -> void:
	var arena := build_arena()

	assert_false(_rules_button_of(arena).visible)


func test_the_button_opens_the_window_with_the_attack_and_phase_pages() -> void:
	var arena := build_arena_with_boss(_gameplay_with_all_attacks())
	arena.pause()

	_rules_button_of(arena).pressed.emit()

	var popup := arena.get_node("%InfoPopup") as DungeonInfoPopup
	assert_true(popup.visible)
	assert_eq(popup.get_navigation_labels(), ["Angriffe", "Phasen und Wut"] as Array[String])
	assert_eq((popup.get_panel().get_node("%TitleLabel") as Label).text, "Warlock")
	assert_eq(
		popup.get_panel().get_section_headings(),
		["Arkankugel", "Feuerwand", "Strahlenkreuz"] as Array[String]
	)
	popup.hide()


func test_the_second_page_shows_phases_enrage_and_the_heal_on_a_miss() -> void:
	var arena := build_arena_with_boss(_gameplay_with_all_attacks())
	arena.pause()
	_rules_button_of(arena).pressed.emit()
	var popup := arena.get_node("%InfoPopup") as DungeonInfoPopup

	popup.select_category(InfoSection.Category.BOSS_PHASES)

	assert_eq(
		popup.get_panel().get_section_headings(),
		["Phasen", "Wut", "Heilung bei Fehlschuss"] as Array[String]
	)
	popup.hide()


func test_the_window_shows_the_values_of_the_config_of_this_fight() -> void:
	var gameplay := _gameplay_with_all_attacks()
	gameplay.arcane_orb.damage = 33.0
	var arena := build_arena_with_boss(gameplay)
	arena.pause()
	_rules_button_of(arena).pressed.emit()
	var popup := arena.get_node("%InfoPopup") as DungeonInfoPopup

	var lines := popup.get_panel().get_line_texts("Arkankugel")

	var found := false
	for line in lines:
		found = found or line.contains("33 Schaden")
	assert_true(found, "die Zahl der Config steht im Text")
	popup.hide()
