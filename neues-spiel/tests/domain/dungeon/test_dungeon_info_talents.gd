extends DungeonInfoTestCase

# Neu (PRD Feuerball-Talentbaum, Regel 12): Das Regeln-Fenster hat eine eigene Seite "Talente": ein
# Abschnitt, wie Talente funktionieren, und je Baum ein Abschnitt mit jedem Rang (Kill-Schwelle)
# und seinen Optionen mit Name und Beschreibung aus der Config.


func _talent_sections(data: DungeonInfoData) -> Array[InfoSection]:
	return data.get_sections([InfoSection.Category.TALENTS] as Array[InfoSection.Category])


func test_the_talents_page_explains_the_trees_and_has_one_section_per_tree() -> void:
	var sections := _talent_sections(_build())
	var texts := _game_content.dungeon.info_ui

	assert_eq(sections.size(), 2)
	assert_eq(sections[0].heading, texts.talents_heading)
	assert_eq(
		_texts_of(_build(), texts.talents_heading), [texts.talents_intro_text] as Array[String]
	)
	assert_eq(sections[1].heading, "Feuerball-Talente")


func test_each_rank_names_its_threshold_and_its_options() -> void:
	var lines := _texts_of(_build(), "Feuerball-Talente")

	assert_eq(
		lines,
		(
			[
				"Rang 1 – ab 200 Kills",
				"Glutkraft: Der Feuerball brennt heißer: +10 % Schaden.",
				"Windfeuer: Der Feuerball fliegt schneller: +15 % Geschosstempo.",
				"Rang 2 – ab 1.000 Kills",
				(
					"Versengen: Getroffene Gegner sind versengt und nehmen 3 s lang 10 % mehr"
					+ " Schaden aus allen Quellen."
				),
				(
					"Weitschuss: Je weiter der Feuerball fliegt, desto härter trifft er: +10 %"
					+ " Schaden je 150 px Flugstrecke, höchstens +40 %."
				),
				"Rückstoß: Treffer stoßen Gegner 50 px zurück.",
				"Rang 3 – ab 3.000 Kills",
				(
					"Brand: Getroffene Gegner brennen 3 s lang und nehmen jede Sekunde 15 % des"
					+ " Treffers als Schaden."
				),
				(
					"Bumerang: Am Ende seiner Bahn kehrt der Feuerball um und fliegt zu dir"
					+ " zurück. Auf dem Rückweg trifft er noch einmal mit 60 % Schaden."
				),
				"Rang 4 – ab 7.500 Kills",
				(
					"Sonnenfeuer: Der Feuerball wird zur kleinen Sonne: 2,5-mal so groß und"
					+ " durchdringt alle Gegner, fliegt aber 40 % langsamer und braucht 50 % länger"
					+ " bis zum nächsten Wurf."
				),
				(
					"Splitterglut: Beim ersten Treffer zerfällt der Feuerball in 5 Splitter, die in"
					+ " alle Richtungen fliegen und je 35 % Schaden machen."
				),
				(
					"Glutsamen: Jeder Treffer hinterlässt eine Feuerpfütze (2 s, Radius 50), die"
					+ " alle 0,5 s jedem Gegner in ihr 20 % des Treffers als Schaden macht."
				),
				"Rang 5 – ab 15.000 Kills",
				(
					"Meisterkarte: Schaltet eine neue seltene Level-up-Karte frei, passend zu"
					+ " deiner Wahl auf Rang 4: Korona nach Sonnenfeuer, Splitterregen nach"
					+ " Splitterglut, Flächenbrand nach Glutsamen. Wählst du auf Rang 4 um, wechselt"
					+ " auch die Karte."
				),
			]
			as Array[String]
		)
	)


func test_the_page_has_a_label() -> void:
	assert_eq(
		_game_content.dungeon.info_ui.get_category_label(InfoSection.Category.TALENTS), "Talente"
	)


func test_a_master_card_on_the_upgrade_page_names_its_talents() -> void:
	var lines := _texts_in(_build(), InfoSection.Category.UPGRADES)

	assert_has(lines, "Nur mit den Talenten Sonnenfeuer, Meisterkarte")
	assert_has(lines, "Nur mit den Talenten Glutsamen, Meisterkarte")
