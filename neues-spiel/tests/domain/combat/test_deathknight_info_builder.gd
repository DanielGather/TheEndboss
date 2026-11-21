extends GutTest

# Neu, ohne Vorbild in TheIdle (Regel 12, PRD Boss2_Deathknight): Das Boss-Regeln-Fenster des
# Deathknight erklärt jede Fähigkeit mit den Zahlen der Config und die Phasen. Mit den echten
# Configs: Tempo 150; Sturm alle 9 s, Warnung 1 s, 900 weit, 35 Schaden; Griff ab Phase 2, alle
# 14 s, Zielen 0,8 s, garantierte Kette mit Zug 110 (mindestens 3 s) und Glied mit 20 Leben;
# Winter ab Phase 3, alle 11 s, 92 % der Arena, 5 s, 35 % des Lebens, Eis 4 s; Phasen bei 75 % und
# 50 %.

const CONFIG_PATH: String = "res://src/config/deathknight_config.tres"
const TEXTS_PATH: String = "res://src/config/deathknight_info_ui_config.tres"


func _texts() -> DeathknightInfoUiConfig:
	return load(TEXTS_PATH) as DeathknightInfoUiConfig


func _config() -> DeathknightConfig:
	return load(CONFIG_PATH) as DeathknightConfig


func _section(data: DungeonInfoData, heading: String) -> InfoSection:
	for section in data.sections:
		if section.heading == heading:
			return section
	return null


func _texts_of(section: InfoSection) -> Array[String]:
	var texts: Array[String] = []
	for line in section.lines:
		texts.append(line.text)
	return texts


func test_the_window_has_every_ability_and_the_phases() -> void:
	var data := DeathknightInfoBuilder.build(_config(), _texts())

	assert_eq(data.title, "Deathknight")
	var headings: Array[String] = []
	for section in data.sections:
		headings.append(section.heading)
	assert_eq(
		headings,
		(
			[
				"Verfolgen",
				"Sturmangriff",
				"Todesgriff",
				"Frostnova",
				"Phasen",
				"Schild und Flächenzauber",
				"Heilung bei Fehlschuss",
			]
			as Array[String]
		)
	)
	assert_eq(_section(data, "Sturmangriff").category, InfoSection.Category.BOSS_ATTACKS)
	assert_eq(_section(data, "Phasen").category, InfoSection.Category.BOSS_STAGES)


func test_the_abilities_show_the_numbers_of_the_config() -> void:
	var data := DeathknightInfoBuilder.build(_config(), _texts())

	assert_string_contains(_texts_of(_section(data, "Verfolgen"))[0], "150 Einheiten pro Sekunde")
	var charge := _texts_of(_section(data, "Sturmangriff"))
	assert_string_contains(charge[0], "Alle 9 s")
	assert_string_contains(charge[0], "1 s lang")
	assert_string_contains(charge[0], "bis 900 weit")
	assert_string_contains(charge[1], "35 Schaden")
	assert_string_contains(charge[2], "Ab 30 % Leben stürmt er 2 bis 4 Mal hintereinander")
	assert_string_contains(charge[2], "(+20 % je Sturm)")
	assert_eq(charge[3], "Verfügbar: von Anfang an")
	var grip := _texts_of(_section(data, "Todesgriff"))
	assert_string_contains(grip[0], "0,8 s lang")
	assert_string_contains(grip[0], "Ausweichen geht nicht")
	assert_string_contains(grip[1], "(110 Einheiten pro Sekunde, mindestens 3 s lang)")
	assert_string_contains(grip[1], "20 Leben")
	assert_string_contains(grip[1], "10 Schaden pro Sekunde, solange sie hängt")
	assert_eq(
		grip[3],
		(
			"In der Wut (ab 30 % Leben) halten dich stattdessen 2 bis 3 Ketten aus dem Boden an Ort"
			+ " und Stelle fest, und er stürmt nach 2,5 s auf dich (35 Schaden). Jedes Glied hat 8"
			+ " Leben; ein Blink zerreißt nur eine Kette. Ist der Sturm vorbei, lassen sie los."
		)
	)
	assert_eq(grip[4], "Verfügbar: ab Phase 2")
	var nova := _texts_of(_section(data, "Frostnova"))
	assert_string_contains(nova[0], "92 % der Arena")
	assert_string_contains(nova[0], "Du hast 5 s")
	assert_string_contains(nova[0], "35 % seines Lebens")
	assert_string_contains(nova[0], "Danach liegt das Eis noch 4 s")
	assert_eq(
		nova[1],
		(
			"Solange das Eis liegt, fliegen 6 Frostblitze vom Rand auf dich zu. Jeder zielt dorthin, "
			+ "wo du beim Abflug stehst, und nimmt 10 % deines Lebens."
		)
	)
	assert_eq(nova[2], "Verfügbar: ab Phase 3")


func test_the_phases_list_their_abilities() -> void:
	var phases := _texts_of(_section(DeathknightInfoBuilder.build(_config(), _texts()), "Phasen"))

	assert_eq(
		phases,
		(
			[
				"Phase 1 „Die Jagd“: bis 75 % Leben. Verfolgen, Sturmangriff",
				"Phase 2 „Die Kette“: bis 50 % Leben. Verfolgen, Sturmangriff, Todesgriff",
				"Phase 3 „Der Winter“: bis zum Ende. Verfolgen, Sturmangriff, Todesgriff, Frostnova",
			]
			as Array[String]
		)
	)


func test_shield_cast_and_miss_heal_are_explained() -> void:
	var data := DeathknightInfoBuilder.build(_config(), _texts())

	var shield := _texts_of(_section(data, "Schild und Flächenzauber"))
	assert_string_contains(shield[1], "75 %, 50 %, 25 %")
	assert_string_contains(shield[0], "die ersten 120 Schaden")
	assert_string_contains(shield[2], "25 s lang")
	assert_string_contains(_texts_of(_section(data, "Heilung bei Fehlschuss"))[0], "um 2 %")


func test_a_switched_off_ability_is_not_explained_or_listed() -> void:
	var config := _config().duplicate() as DeathknightConfig
	config.frost_nova = FrostNovaConfig.new()
	config.frost_nova.enabled = false

	var data := DeathknightInfoBuilder.build(config, _texts())

	assert_null(_section(data, "Frostnova"))
	assert_false(_texts_of(_section(data, "Phasen"))[2].contains("Frostnova"))


func test_the_real_texts_are_valid_and_missing_placeholders_are_reported() -> void:
	assert_eq(_texts().validate(), [] as Array[String])

	var texts := _texts().duplicate() as DeathknightInfoUiConfig
	texts.nova_format = "Kalt."
	texts.title = ""

	var problems := " ".join(texts.validate())
	assert_string_contains(problems, "nova_format")
	assert_string_contains(problems, "title darf nicht leer sein.")
