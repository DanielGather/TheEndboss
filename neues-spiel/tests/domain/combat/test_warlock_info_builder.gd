extends GutTest

# Zum Boss-Regeln-Fenster des Warlock (Regel 12, PRD Warlock-Mechaniken Abschnitt 7 Punkt 6) gibt es
# keine Referenz in TheIdle: alle Tests sind neu, die Erwartung von Hand aus den Werten des PRD
# gerechnet. Jeder Angriff, die Phasen, die Wut und die Heilung bei Fehlschuss stehen im Fenster;
# die Zahlen kommen aus der `WarlockGameplayConfig`, die Sätze aus der `WarlockInfoUiConfig`. Werte
# der echten Config: Kugel alle 2 s, 15 Schaden, 380 pro Sekunde, Reichweite 1600; Wand Vorwarnung
# 1,2 s, 60 breit, 700 pro Sekunde, 30 Schaden, alle 8 s ab Phase 2; Strahlenkreuz 4 Strahlen, 6 s,
# Vorwarnung 1 s, 40 bis 55 Grad pro Sekunde, 25 Schaden, 0,5 s Schutz, Schutzradius 40, alle 10 s
# ab Phase 2; Phase 2 bei 60 %, Wut bei 25 % mit Abklingzeit ×0,6, Zaubertempo ×1,3, Bewegung ×2,5;
# Heilung 2 %.

const GAMEPLAY_PATH: String = "res://src/config/warlock_gameplay_config.tres"
const TEXTS_PATH: String = "res://src/config/warlock_info_ui_config.tres"


## Eine Kopie der echten Config, die der Test gefahrlos verändern darf (Godot cached die Datei).
func _gameplay() -> WarlockGameplayConfig:
	var gameplay := (
		(load(GAMEPLAY_PATH) as WarlockGameplayConfig).duplicate() as WarlockGameplayConfig
	)
	gameplay.arcane_orb = gameplay.arcane_orb.duplicate() as WarlockArcaneOrbConfig
	gameplay.sweep_wall = gameplay.sweep_wall.duplicate() as WarlockSweepWallConfig
	gameplay.rotating_beams = gameplay.rotating_beams.duplicate() as WarlockRotatingBeamsConfig
	gameplay.phases = gameplay.phases.duplicate() as WarlockPhasesConfig
	# Die Zahlen der Erwartungen unten (die `.tres` dürfen anders abgestimmt sein).
	gameplay.sweep_wall.damage = 30.0
	gameplay.sweep_wall.cooldown_s = 8.0
	gameplay.sweep_wall.second_wall_delay_s = 2.0
	gameplay.rotating_beams.damage_per_hit = 25.0
	gameplay.rotating_beams.cooldown_s = 10.0
	gameplay.rotating_beams.enrage_rotation_multiplier = 1.5
	return gameplay


func _texts() -> WarlockInfoUiConfig:
	return load(TEXTS_PATH) as WarlockInfoUiConfig


func _build(gameplay: WarlockGameplayConfig = null) -> DungeonInfoData:
	return WarlockInfoBuilder.build(gameplay if gameplay != null else _gameplay(), _texts())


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


func test_the_window_has_the_title_and_two_pages() -> void:
	var data := _build()

	assert_eq(data.title, "Warlock")
	assert_eq(
		data.get_categories(),
		(
			[InfoSection.Category.BOSS_ATTACKS, InfoSection.Category.BOSS_PHASES]
			as Array[InfoSection.Category]
		)
	)


func test_every_enabled_attack_has_a_section_on_the_attack_page() -> void:
	var data := _build()
	var headings: Array[String] = []
	for section in data.get_sections(
		[InfoSection.Category.BOSS_ATTACKS] as Array[InfoSection.Category]
	):
		headings.append(section.heading)

	assert_eq(headings, ["Arkankugel", "Feuerwand", "Strahlenkreuz"] as Array[String])


func test_the_phase_page_has_phases_enrage_and_the_heal_on_a_miss() -> void:
	var data := _build()
	var headings: Array[String] = []
	for section in data.get_sections(
		[InfoSection.Category.BOSS_PHASES] as Array[InfoSection.Category]
	):
		headings.append(section.heading)

	assert_eq(headings, ["Phasen", "Wut", "Heilung bei Fehlschuss"] as Array[String])


func test_no_placeholder_is_left_in_any_line() -> void:
	for section in _build().sections:
		for line in section.lines:
			assert_false(line.text.contains("{"), "%s: %s" % [section.heading, line.text])
			assert_false(line.text.contains("}"), "%s: %s" % [section.heading, line.text])


# --- Angriffe ---


func test_the_orb_section_names_its_numbers() -> void:
	var text := _text_of(_build(), "Arkankugel")

	assert_string_contains(text, "Alle 2 s zaubert der Warlock")
	assert_string_contains(text, "4 Schaden")
	assert_string_contains(text, "380 Einheiten pro Sekunde")
	assert_string_contains(text, "nach 1600 Einheiten")
	assert_string_contains(text, "Verfügbar: von Anfang an, in der Wut immer")


func test_the_wall_section_names_its_numbers_and_the_blink() -> void:
	var text := _text_of(_build(), "Feuerwand")

	assert_string_contains(text, "1,2 s lang")
	assert_string_contains(text, "60 Einheiten breit")
	assert_string_contains(text, "700 Einheiten pro Sekunde")
	assert_string_contains(text, "30 Schaden, höchstens einmal pro Wand")
	assert_string_contains(text, "nur mit Blink")
	assert_string_contains(text, "auch, wenn Blink gerade nicht bereit ist")
	assert_string_contains(text, "Abklingzeit: 8 s")
	assert_string_contains(text, "Verfügbar: ab Phase 2, in der Wut immer")


func test_the_beams_section_names_its_numbers() -> void:
	var text := _text_of(_build(), "Strahlenkreuz")

	assert_string_contains(text, "4 Strahlen")
	assert_string_contains(text, "10 s lang")
	assert_string_contains(text, "zwischen Sekunde 4 und 10")
	assert_string_contains(text, "1 s vorher")
	assert_string_contains(text, "40° pro Sekunde")
	assert_string_contains(text, "55° pro Sekunde")
	assert_string_contains(text, "25 Schaden, danach 0,5 s Schutz")
	assert_string_contains(text, "40 Einheiten um den Warlock")
	assert_string_contains(text, "steht der Warlock still")
	assert_string_contains(text, "nicht treffbar")
	assert_string_contains(text, "Abklingzeit: 10 s")
	assert_string_contains(text, "Verfügbar: ab Phase 2, in der Wut immer")


func test_the_beams_section_mentions_a_damage_factor_for_the_boss_only_when_it_is_not_one() -> void:
	assert_false(_text_of(_build(), "Strahlenkreuz").contains("-fachen Schaden"))
	var gameplay := _gameplay()
	gameplay.rotating_beams.boss_damage_taken_multiplier = 1.5

	assert_string_contains(_text_of(_build(gameplay), "Strahlenkreuz"), "1,5-fachen Schaden")


func test_the_beams_section_mentions_the_enrage_defense_only_when_it_is_not_one() -> void:
	var gameplay := _gameplay()
	gameplay.rotating_beams.enrage_damage_taken_multiplier = 1.0
	assert_false(_text_of(_build(gameplay), "Strahlenkreuz").contains("weniger Schaden"))
	gameplay.rotating_beams.enrage_damage_taken_multiplier = 0.3

	assert_string_contains(_text_of(_build(gameplay), "Strahlenkreuz"), "70 % weniger Schaden")


func test_the_orb_section_mentions_a_fan_and_a_lead_only_when_they_are_set() -> void:
	var plain := _text_of(_build(), "Arkankugel")
	assert_false(plain.contains("Fächer"))
	assert_false(plain.contains("hält vor"))
	var gameplay := _gameplay()
	gameplay.arcane_orb.count = 3
	gameplay.arcane_orb.spread_deg = 20.0
	gameplay.arcane_orb.lead_factor = 0.5

	var text := _text_of(_build(gameplay), "Arkankugel")

	assert_string_contains(text, "3 Kugeln im Fächer, 20° auseinander")
	assert_string_contains(text, "hält vor")
	assert_string_contains(text, "(50 %)")


func test_changed_values_change_the_texts() -> void:
	var gameplay := _gameplay()
	gameplay.arcane_orb.damage = 33.0
	gameplay.sweep_wall.width_px = 77.0
	gameplay.sweep_wall.cooldown_s = 9.5
	gameplay.rotating_beams.beam_count = 6
	gameplay.rotating_beams.damage_per_hit = 45.0
	var data := _build(gameplay)

	assert_string_contains(_text_of(data, "Arkankugel"), "33 Schaden")
	assert_string_contains(_text_of(data, "Feuerwand"), "77 Einheiten breit")
	assert_string_contains(_text_of(data, "Feuerwand"), "Abklingzeit: 9,5 s")
	assert_string_contains(_text_of(data, "Strahlenkreuz"), "6 Strahlen")
	assert_string_contains(_text_of(data, "Strahlenkreuz"), "45 Schaden")


func test_the_availability_follows_the_phase_limits() -> void:
	var gameplay := _gameplay()
	gameplay.arcane_orb.min_phase = 1
	gameplay.arcane_orb.max_phase = 2
	gameplay.sweep_wall.min_phase = 3

	var data := _build(gameplay)

	assert_string_contains(
		_text_of(data, "Arkankugel"), "Verfügbar: in Phase 1 bis 2, in der Wut immer"
	)
	assert_string_contains(_text_of(data, "Feuerwand"), "Verfügbar: ab Phase 3, in der Wut immer")


func test_a_disabled_attack_has_no_section_and_is_missing_from_the_phases() -> void:
	var gameplay := _gameplay()
	gameplay.sweep_wall.enabled = false

	var data := _build(gameplay)

	assert_null(data.find_section("Feuerwand"))
	assert_false(_text_of(data, "Phasen").contains("Feuerwand"))
	assert_not_null(data.find_section("Arkankugel"))


# --- Phasen, Wut, Heilung ---


func test_the_phases_list_the_attacks_of_each_phase() -> void:
	var text := _text_of(_build(), "Phasen")

	assert_string_contains(text, "Phase 1 (volles Leben bis 75 %): Arkankugel")
	assert_string_contains(text, "Phase 2 (75 % bis 30 %): Arkankugel, Feuerwand, Strahlenkreuz")
	assert_string_contains(text, "Wut (ab 30 % Leben): Arkankugel, Feuerwand, Strahlenkreuz")


func test_the_phases_follow_the_phase_config() -> void:
	var gameplay := _gameplay()
	gameplay.phases.phase2_hp_ratio = 0.7
	gameplay.phases.enrage_hp_ratio = 0.3

	var text := _text_of(_build(gameplay), "Phasen")

	assert_string_contains(text, "Phase 1 (volles Leben bis 70 %)")
	assert_string_contains(text, "Phase 2 (70 % bis 30 %)")
	assert_string_contains(text, "Wut (ab 30 % Leben)")


func test_a_phase_without_attacks_says_so() -> void:
	var gameplay := _gameplay()
	gameplay.arcane_orb.enabled = false

	var text := _text_of(_build(gameplay), "Phasen")

	assert_string_contains(text, "Phase 1 (volles Leben bis 75 %): keiner")


func test_the_enrage_names_its_factors() -> void:
	var text := _text_of(_build(), "Wut")

	assert_string_contains(text, "Bei 30 % Leben wird der Warlock wütend")
	assert_string_contains(text, "×0,5 (kürzer)")
	assert_string_contains(text, "Tempo ×1,3")
	assert_string_contains(text, "2,5-mal so schnell")
	assert_false(text.contains("Vorwarnzeiten"), "unverändert: keine Zeile")


func test_the_enrage_mentions_the_warning_times_only_when_they_change() -> void:
	var gameplay := _gameplay()
	gameplay.phases.enrage_telegraph_multiplier = 0.5

	assert_string_contains(_text_of(_build(gameplay), "Wut"), "Die Vorwarnzeiten sind ×0,5")


func test_the_heal_on_a_miss_names_its_percent() -> void:
	assert_string_contains(_text_of(_build(), "Heilung bei Fehlschuss"), "um 0,5 % seines Lebens")

	var gameplay := _gameplay()
	gameplay.miss_heal_percent_of_max_hp = 3.5

	assert_string_contains(
		_text_of(_build(gameplay), "Heilung bei Fehlschuss"), "um 3,5 % seines Lebens"
	)


func test_the_texts_come_from_the_ui_config() -> void:
	var texts := _texts().duplicate() as WarlockInfoUiConfig
	texts.title = "Hexenmeister"
	texts.orb_heading = "Zauberkugel"

	var data := WarlockInfoBuilder.build(_gameplay(), texts)

	assert_eq(data.title, "Hexenmeister")
	assert_not_null(data.find_section("Zauberkugel"))
	assert_null(data.find_section("Arkankugel"))
