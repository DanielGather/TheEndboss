extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 10, Regel 12): das Boss-Regeln-
# Fenster des Seelenhirten mit den Seiten „Angriffe“, „Adds und Ziele“ und „Phasen“. Die Zahlen
# kommen aus der `SoulShepherdGameplayConfig` (Werte des PRD), die Sätze aus der
# `SoulShepherdUiConfig` (Standardtexte). Die Seite „Ausrüstung“ steht seit dem 20.11.2026 im „i“
# der Boss-Auswahl (`add_equipment`); sie zeigt die Faktoren dieses Kampfes aus dem Profil: mit
# Schaden × 2 und Leben × 2,38 haben Ziele × (1 + 0,7 × 1) = 1,7 Leben und Mechaniken machen
# × (1 + 0,7 × 1,38) = 1,966 Schaden (angezeigt mit zwei Stellen: 1,97).


func _build(gameplay: SoulShepherdGameplayConfig = null) -> DungeonInfoData:
	return SoulShepherdInfoBuilder.build(
		gameplay if gameplay != null else SoulShepherdFixture.gameplay_config(),
		SoulShepherdUiConfig.new()
	)


## Nur die Seite „Ausrüstung“ (wie sie das „i“ der Boss-Auswahl anhängt).
func _equipment(
	gameplay: SoulShepherdGameplayConfig = null, profile: PlayerCombatProfile = null
) -> DungeonInfoData:
	var data := DungeonInfoData.new()
	SoulShepherdInfoBuilder.add_equipment(
		data,
		(gameplay if gameplay != null else SoulShepherdFixture.gameplay_config()).scaling,
		profile if profile != null else SoulShepherdFixture.naked_profile(),
		SoulShepherdUiConfig.new()
	)
	return data


func _headings(data: DungeonInfoData, category: InfoSection.Category) -> Array[String]:
	var headings: Array[String] = []
	for section in data.get_sections([category]):
		headings.append(section.heading)
	return headings


func _text_of(data: DungeonInfoData, heading: String) -> String:
	var section := data.find_section(heading)
	assert_not_null(section, "Abschnitt %s fehlt" % heading)
	if section == null:
		return ""
	var lines: Array[String] = []
	for line in section.lines:
		lines.append(line.text)
	return "\n".join(lines)


# --- Aufbau ---


func test_the_window_has_the_title_and_three_pages_without_equipment() -> void:
	var data := _build()

	assert_eq(data.title, "Der Seelenhirte")
	assert_eq(
		data.get_categories(),
		(
			[
				InfoSection.Category.BOSS_ATTACKS,
				InfoSection.Category.BOSS_ADDS,
				InfoSection.Category.BOSS_STAGES,
			]
			as Array[InfoSection.Category]
		)
	)


func test_each_page_has_its_sections() -> void:
	var data := _build()

	assert_eq(
		_headings(data, InfoSection.Category.BOSS_ATTACKS),
		["Knochenspeer", "Grabfeld", "Knochengefängnis", "Seelenflut"] as Array[String]
	)
	assert_eq(
		_headings(data, InfoSection.Category.BOSS_ADDS),
		["Ziele", "Opferseele", "Seelenhunger", "Seelenanker", "Schildträger"] as Array[String]
	)
	assert_eq(
		_headings(data, InfoSection.Category.BOSS_STAGES),
		["Phasen", "Seelenernte", "Berserker"] as Array[String]
	)
	assert_eq(
		_headings(_equipment(), InfoSection.Category.BOSS_EQUIPMENT),
		["Skalierung", "Heilung", "Dieser Kampf"] as Array[String]
	)


func test_switched_off_mechanics_are_left_out() -> void:
	var gameplay := SoulShepherdFixture.gameplay_config()
	gameplay.grave_field.enabled = false
	gameplay.bone_cage.enabled = false
	gameplay.soul_flood.enabled = false
	gameplay.sacrifice_soul.enabled = false
	gameplay.soul_hunger.enabled = false
	gameplay.soul_harvest.enabled = false
	gameplay.shield_bearer.enabled = false
	gameplay.berserk.enabled = false

	var data := _build(gameplay)

	assert_eq(_headings(data, InfoSection.Category.BOSS_ATTACKS), ["Knochenspeer"] as Array[String])
	assert_eq(_headings(data, InfoSection.Category.BOSS_ADDS), ["Ziele"] as Array[String])
	assert_eq(_headings(data, InfoSection.Category.BOSS_STAGES), ["Phasen"] as Array[String])


# --- Angriffe ---


func test_the_spear_shows_each_phase() -> void:
	var text := _text_of(_build(), "Knochenspeer")

	assert_string_contains(text, "Phase 1: 3 Speere im Abstand von 18°, alle 2,4 s")
	assert_string_contains(text, "Phase 2: 3 Speere im Abstand von 18°, alle 2,2 s")
	assert_string_contains(text, "Phase 3: 5 Speere im Abstand von 16°, alle 2 s")
	assert_string_contains(text, "Treffer: 12 Schaden. Tempo 380.")


func test_the_grave_field_shows_zone_damage_and_rhythm() -> void:
	var text := _text_of(_build(), "Grabfeld")

	assert_string_contains(text, "(Radius 110): 1,2 s Warnung ohne Schaden, dann 4 s aktiv")
	assert_string_contains(text, "Treffer: 15 Schaden")
	assert_string_contains(text, "Höchstens 5 Felder zugleich.")
	assert_string_contains(text, "Takt: Phase 1: alle 7 s · Phase 2: alle 6 s · Phase 3: alle 5 s")
	assert_string_contains(text, "In der Seelenernte alle 4 s.")
	assert_string_contains(text, "kein Grabfeld")


func test_the_cage_shows_cast_blast_escape_and_only_its_phases() -> void:
	var text := _text_of(_build(), "Knochengefängnis")

	assert_string_contains(text, "zaubert 1 s, dann schließt sich ein Käfig (Radius 70)")
	assert_string_contains(text, "Nach 4,5 s schlägt es ein: 45 Schaden im Radius 90")
	assert_string_contains(text, "Leben 6")
	assert_string_contains(text, "Takt: Phase 2: alle 24 s · Phase 3: alle 22 s")
	assert_false(text.contains("Phase 1:"))


func test_the_flood_shows_its_wall_damage_rhythm_and_the_gap() -> void:
	var text := _text_of(_build(), "Seelenflut")

	assert_string_contains(text, "warnt 1,2 s, dann fährt eine Wand (60 breit, 700 Einheiten")
	assert_string_contains(text, "Treffer: 35 Schaden.")
	assert_string_contains(text, "Takt: Phase 3: alle 18 s")
	assert_string_contains(text, "nie innerhalb von 3 s nacheinander")


func test_no_gap_line_without_a_gap() -> void:
	var gameplay := SoulShepherdFixture.gameplay_config()
	gameplay.min_gap_between_big_mechanics_s = 0.0

	assert_false(_text_of(_build(gameplay), "Seelenflut").contains("nacheinander"))


# --- Adds und Ziele ---


func test_the_soul_shows_portal_life_heal_rhythm_and_pair() -> void:
	var text := _text_of(_build(), "Opferseele")

	assert_string_contains(text, "1,5 s lang ein Portal (mindestens 800 vom Boss)")
	assert_string_contains(text, "mit Tempo 80 zum Boss")
	assert_string_contains(text, "Leben 8. Erreicht sie ihn, heilt er 8 % seines Lebens")
	assert_string_contains(text, "Die erste kommt nach 12 s.")
	assert_string_contains(
		text, "Takt: Phase 1: alle 30 s · Phase 2: alle 26 s · Phase 3: alle 24 s"
	)
	assert_string_contains(text, "In Phase 3 öffnet sich 5 s später ein zweites Portal")


func test_no_pair_line_without_the_pair() -> void:
	var gameplay := SoulShepherdFixture.gameplay_config()
	gameplay.sacrifice_soul.pair_in_phase_three = false

	assert_false(_text_of(_build(gameplay), "Opferseele").contains("zweites Portal"))


func test_hunger_anchor_and_bearer_show_their_numbers() -> void:
	var data := _build()

	assert_string_contains(
		_text_of(data, "Seelenhunger"),
		"Abklingzeiten der Angriffe × 0,92, Knochenspeere 8 % schneller. Höchstens 5 Stapel"
	)
	var anchor := _text_of(data, "Seelenanker")
	assert_string_contains(anchor, "Leben 8. Wird ein Anker 3 s nicht getroffen")
	assert_string_contains(anchor, "alle 3,5 s einen Seelenblitz (10 Schaden)")
	var bearer := _text_of(data, "Schildträger")
	assert_string_contains(bearer, "Nach 1 s Warnung erscheint ein Ritter")
	assert_string_contains(bearer, "(130 vor ihm)")
	assert_string_contains(bearer, "Leben 10, Tempo 150.")
	assert_string_contains(
		bearer,
		"Takt: Phase 2: alle 35 s, höchstens 1 zugleich · Phase 3: alle 30 s, höchstens 2 zugleich"
	)


func test_the_targets_rule_says_misses_do_not_heal() -> void:
	assert_string_contains(
		_text_of(_build(), "Ziele"), "Fehlschüsse heilen den Seelenhirten nicht."
	)


# --- Phasen ---


func test_the_phases_show_the_thresholds_and_the_boss_life() -> void:
	var text := _text_of(_build(), "Phasen")

	assert_string_contains(text, "Phase 1 „Die Herde“: bis 70 % Leben.")
	assert_string_contains(text, "Phase 2 „Die Fessel“: 70 % bis 40 %")
	assert_string_contains(text, "Phase 3 „Der Hunger“: ab 40 %")
	assert_string_contains(text, "Der Boss hat 300 Leben")


func test_the_harvest_shows_both_rounds_the_flood_and_the_exhaustion() -> void:
	var section := _build().find_section("Seelenernte")
	var text := _text_of(_build(), "Seelenernte")

	assert_string_contains(text, "Bei 70 % und 40 % Leben teleportiert der Boss")
	assert_string_contains(text, "Ernte I: 3 Anker, Zauber 24 s.")
	assert_string_contains(text, "Ernte II: 4 Anker, Zauber 30 s.")
	assert_string_contains(text, "bei 50 % des Zaubers eine Seelenflut")
	assert_string_contains(text, "6 s erschöpft und nimmt 50 % mehr Schaden")
	var tones: Array[InfoLine.Tone] = []
	for line in section.lines:
		tones.append(line.tone)
	assert_has(tones, InfoLine.Tone.WORSE, "die tödliche Leiste ist ein Nachteil")
	assert_has(tones, InfoLine.Tone.BETTER, "die Erschöpfung ist ein Vorteil")


func test_no_flood_line_in_the_harvest_without_the_flood() -> void:
	var gameplay := SoulShepherdFixture.gameplay_config()
	gameplay.soul_flood.enabled = false

	assert_false(_text_of(_build(gameplay), "Seelenernte").contains("Seelenflut"))


func test_the_berserk_shows_minutes_and_cast() -> void:
	assert_string_contains(
		_text_of(_build(), "Berserker"),
		"Nach 8 Minuten Kampfzeit zaubert der Boss 8 s lang einen tödlichen Zauber"
	)


# --- Ausrüstung ---


func test_the_equipment_page_explains_the_three_rules() -> void:
	var data := _equipment()

	var scaling := _text_of(data, "Skalierung")
	assert_string_contains(scaling, "je mehr Schaden du machst: 70 % deines Vorsprungs")
	assert_string_contains(scaling, "je mehr Leben du hast: 70 % deines Vorsprungs")
	var healing := _text_of(data, "Heilung")
	assert_string_contains(healing, "Seelenkälte: Regeneration und Lebensraub wirken")
	assert_string_contains(healing, "nur zu 50 %.")
	assert_string_contains(healing, "Heilung 8 s lang zusätzlich nur zu 50 %.")


func test_the_equipment_page_shows_the_factors_of_this_fight() -> void:
	var data := _equipment(null, SoulShepherdFixture.strong_profile())

	assert_eq(
		_text_of(data, "Dieser Kampf"),
		"Ziele haben × 1,7 Leben, Mechaniken machen × 1,97 Schaden, Heilung 50 %."
	)


func test_without_scaling_the_factors_are_one() -> void:
	var gameplay := SoulShepherdFixture.gameplay_config()
	gameplay.scaling.enabled = false

	var data := _equipment(gameplay, SoulShepherdFixture.strong_profile())

	assert_string_contains(_text_of(data, "Skalierung"), "wachsen nicht mit deiner Ausrüstung")
	assert_null(data.find_section("Heilung"), "ohne Skalierung wirkt die Heilung voll")
	assert_eq(
		_text_of(data, "Dieser Kampf"),
		"Ziele haben × 1 Leben, Mechaniken machen × 1 Schaden, Heilung 100 %."
	)
