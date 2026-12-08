extends GutTest

# Neu (Wunsch von Daniel, 30.11.2026), ohne TS-Vorlage (Regel 8): die Texte der Aufschlüsselung
# „Schaden pro Treffer“. Der Config-Test lädt alle `.tres` der Klasse und ruft `validate()` auf;
# dazu die Zeilen mit den deutschen Zahlen.

const CONFIG_DIRECTORY: String = "res://src/config"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _config() -> SkillDamageUiConfig:
	return load(CONFIG_DIRECTORY + "/dungeon/skill_damage_ui_config.tres") as SkillDamageUiConfig


func _breakdown() -> SkillDamageBreakdown:
	var sources: Array[SkillDamageSource] = [
		SkillDamageSource.create("Rune Mehrfachprojektile (Stufe 1)", 0.0, 0.0, 0.7, false),
		SkillDamageSource.create("Rune Schwere Glut (Stufe 2)", 45.0, 0.0, 1.0, false),
		SkillDamageSource.create("Talent: Glutkraft", 10.0, 0.0, 1.0, true),
		SkillDamageSource.create("Karten des Laufs", 5.0, 0.5, 1.0, true),
	]
	return SkillDamageBreakdown.build(
		"Feuerball",
		_content.dungeon.abilities.fireball,
		AbilityCharacterStats.create(2.0, 0.05, 2.0, 0.0, 0.0, 1.0),
		sources
	)


func _texts(lines: Array[RunStatLine]) -> Array[String]:
	var texts: Array[String] = []
	for line in lines:
		texts.append(line.label if line.is_heading else "%s: %s" % [line.label, line.value_text])
	return texts


## PRD Schadensrechnung wie in PoE (Daniel 07.12.): Der Stab ist der Grundwert und steht als
## Zahl da; die Prozente von Ausrüstung und Passivbaum sind ein Zuschlag in der Summe.
func test_the_lines_name_the_staff_as_the_base_and_the_equipment_as_a_bonus() -> void:
	var staff := _content.get_item("warlock_staff") as StaffItemDef
	var character := AbilityCharacterStats.create(1.02, 0.05, 2.0, 0.0, 0.0, 1.0)
	character.attack_increased_percent = 15.0
	var breakdown := SkillDamageBreakdown.build(
		"Feuerball",
		_content.dungeon.abilities.fireball,
		character,
		[] as Array[SkillDamageSource],
		null,
		staff
	)

	var texts := _texts(_config().build_lines(breakdown, true))

	assert_eq(texts[1], "Stab: Stab des Hexers: 1,02")
	assert_eq(texts[2], "Ausrüstung und Passivbaum: +15 %")
	assert_eq(texts[3], "Summe der Zuschläge: +15 %")


## Daniel 08.12.: Die Prozent-Knoten (Berufung, Schlüsselknoten) sind ein eigener Faktor; die
## Stab-Zeile zeigt nur den Stab, der Faktor steht darunter.
func test_the_more_factor_stands_in_its_own_line_and_not_in_the_staff() -> void:
	var staff := _content.get_item("novice_staff") as StaffItemDef
	var character := AbilityCharacterStats.create(1.06, 0.05, 2.0, 0.0, 0.0, 1.0)
	character.attack_more_percent = 6.0
	var breakdown := SkillDamageBreakdown.build(
		"Feuerball",
		_content.dungeon.abilities.fireball,
		character,
		[] as Array[SkillDamageSource],
		null,
		staff
	)

	var texts := _texts(_config().build_lines(breakdown, true))

	assert_eq(texts[1], "Stab: Lehrlingsstab: 1")
	assert_eq(texts[2], "Berufung und Schlüsselknoten: × 1,06")
	assert_eq(texts[-1], "Treffer im Boss-Kampf: 1,06", "der Treffer bleibt gleich")


func test_all_skill_damage_ui_config_files_are_valid() -> void:
	var all_configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, SkillDamageUiConfig)

	assert_gt(all_configs.size(), 0, "Keine SkillDamageUiConfig-.tres unter %s" % CONFIG_DIRECTORY)
	for config in all_configs:
		assert_eq(config.validate(), [] as Array[String])


func test_a_template_without_its_placeholder_is_rejected() -> void:
	var config := SkillDamageUiConfig.new()
	config.heading_format = "Schaden pro Treffer"
	config.sum_label = " "

	assert_eq(
		config.validate(),
		(
			[
				'heading_format braucht den Platzhalter "{skill}".',
				"sum_label darf nicht leer sein.",
			]
			as Array[String]
		)
	)


func test_the_lines_of_the_character_screen_name_both_hits_and_mark_dungeon_only_sources() -> void:
	# Dungeon: (1 + 0,5) mal 2 mal (1 + 0,6) mal 0,7 = 3,36. Boss: 2 mal 1,45 mal 0,7 = 2,03.
	assert_eq(
		_texts(_config().build_lines(_breakdown(), true)),
		(
			[
				"Feuerball: Schaden pro Treffer",
				"Angriffsschaden: 2",
				"Rune Schwere Glut (Stufe 2): +45 %",
				"Talent: Glutkraft (nur im Dungeon): +10 %",
				"Karten des Laufs (nur im Dungeon): +0,5 Grundschaden",
				"Karten des Laufs (nur im Dungeon): +5 %",
				"Summe der Zuschläge: +60 %",
				"Preis: Rune Mehrfachprojektile (Stufe 1): × 0,7",
				"Treffer im Dungeon: 3,36",
				"Treffer im Boss-Kampf: 2,03",
			]
			as Array[String]
		)
	)


func test_the_lines_of_a_run_name_only_the_dungeon_hit() -> void:
	var texts := _texts(_config().build_lines(_breakdown(), false))

	assert_true(texts.has("Talent: Glutkraft: +10 %"), str(texts))
	assert_eq(texts[-1], "Treffer im Dungeon: 3,36")


func test_without_sources_there_is_no_sum() -> void:
	var breakdown := SkillDamageBreakdown.build(
		"Feuerball",
		_content.dungeon.abilities.fireball,
		AbilityCharacterStats.create(2.0, 0.05, 2.0, 0.0, 0.0, 1.0),
		[] as Array[SkillDamageSource]
	)

	assert_eq(
		_texts(_config().build_lines(breakdown, true)),
		(
			[
				"Feuerball: Schaden pro Treffer",
				"Angriffsschaden: 2",
				"Treffer im Dungeon: 2",
				"Treffer im Boss-Kampf: 2",
			]
			as Array[String]
		)
	)


func test_a_penalty_is_shown_with_a_minus() -> void:
	var sources: Array[SkillDamageSource] = [
		SkillDamageSource.create("Passivbaum: Aschenmeer", -20.0, 0.0, 1.0, false)
	]
	var breakdown := SkillDamageBreakdown.build(
		"Feuerball",
		_content.dungeon.abilities.fireball,
		AbilityCharacterStats.create(2.0, 0.05, 2.0, 0.0, 0.0, 1.0),
		sources
	)

	assert_true(_texts(_config().build_lines(breakdown, true)).has("Passivbaum: Aschenmeer: −20 %"))


func test_the_summary_names_both_hits() -> void:
	assert_eq(_config().describe_summary(_breakdown()), "Dungeon 3,36 · Boss 2,03")


func test_the_hint_says_the_percents_count_from_the_attack_damage_of_the_staff() -> void:
	# Daniel 07.12.: Unten im Infokasten steht, womit „% deines Angriffsschadens“ rechnet.
	var hint := _config().hint_text
	assert_string_contains(hint, "% deines Angriffsschadens")
	assert_string_contains(hint, "Stab")
	assert_string_contains(hint, "1,5")
