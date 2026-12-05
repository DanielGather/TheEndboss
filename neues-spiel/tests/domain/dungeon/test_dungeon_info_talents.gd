extends DungeonInfoTestCase

# Neu (PRD Feuerball-Talentbaum, Regel 12): Das Regeln-Fenster hat eine eigene Seite "Talente": ein
# Abschnitt, wie Talente funktionieren, und je Baum ein Abschnitt mit jedem Rang (Kill-Schwelle)
# und seinen Optionen mit Name und Beschreibung aus der Config.


func _talent_sections(data: DungeonInfoData) -> Array[InfoSection]:
	return data.get_sections([InfoSection.Category.TALENTS] as Array[InfoSection.Category])


func test_the_talents_page_explains_the_trees_and_has_one_section_per_tree() -> void:
	var sections := _talent_sections(_build())
	var texts := _game_content.dungeon.info_ui

	assert_eq(sections.size(), 8)
	assert_eq(sections[0].heading, texts.talents_heading)
	assert_eq(
		_texts_of(_build(), texts.talents_heading),
		[texts.talents_intro_text.format({"gold": "1"})] as Array[String]
	)
	assert_eq(sections[1].heading, "Feuerball-Talente")
	assert_eq(sections[2].heading, "Kettenblitz-Talente", "Etappe 3 der Talentbäume der Zauber")
	assert_eq(sections[3].heading, "Pulsschlag-Talente", "Etappe 5 der Talentbäume der Zauber")
	assert_eq(sections[4].heading, "Frostlanze-Talente", "Etappe 9 der Talentbäume der Zauber")
	assert_eq(sections[5].heading, "Glutstrahl-Talente", "Etappe 10 der Talentbäume der Zauber")
	assert_eq(sections[6].heading, "Glutgeister-Talente", "Etappe 11 der Talentbäume der Zauber")
	assert_eq(sections[7].heading, "Runenmine-Talente", "Etappe 12 der Talentbäume der Zauber")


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
				"Rang 3 – ab 2.000 Kills",
				(
					"Zunder: Versengen stapelt: Weitere Treffer legen bis zu 3 Stapel mit je 5 % mehr"
					+ " Schaden drauf, höchstens einen alle 0,5 s je Gegner."
				),
				(
					"Ruhige Hand: Stehst du mindestens 0,5 s still, machen deine Feuerbälle 20 % mehr"
					+ " Schaden, bis du dich bewegst."
				),
				(
					"Aufprall: Prallt ein zurückgestoßener Gegner gegen einen anderen, nehmen beide"
					+ " 40 % des Treffers als Schaden. Jeder Gegner höchstens einmal pro Sekunde."
				),
				"Rang 4 – ab 3.500 Kills",
				(
					"Brand: Der Brand deiner Feuerbälle ist dreimal so stark: Gegner nehmen jede"
					+ " Sekunde 15 % statt 5 % des Treffers als Schaden."
				),
				(
					"Bumerang: Am Ende seiner Bahn kehrt der Feuerball um und fliegt zu dir"
					+ " zurück. Auf dem Rückweg trifft er noch einmal mit 60 % Schaden."
				),
				"Ascheschleier: Versengte Gegner machen 10 % weniger Schaden.",
				"Gegenwind: Gestoßene Gegner sind 1,5 s lang 30 % langsamer.",
				"Rang 5 – ab 5.500 Kills",
				(
					"Lauffeuer: Stirbt ein Gegner, den dein Feuerball in Brand gesetzt hat, springt"
					+ " sein Brand auf die 2 nächsten Gegner in seiner Nähe. Ein übergesprungener"
					+ " Brand springt nicht weiter."
				),
				(
					"Brennpunkt: Jeder Treffer auf denselben Gegner macht den nächsten 3 %"
					+ " stärker, höchstens +15 %. Nach 2 s ohne Treffer verfällt es. Jeder Gegner"
					+ " zählt für sich."
				),
				(
					"Rückenwind: Auf dem Rückweg ist der Feuerball 30 % schneller und trifft"
					+ " härter, je weiter er zurückfliegt: bis +15 % Schaden nach 400 px. Das"
					+ " gilt für jeden Feuerball einzeln."
				),
				"Rang 6 – ab 8.000 Kills",
				(
					"Sonnenfeuer: Der Feuerball wird zur kleinen Sonne: 2,5-mal so groß und"
					+ " durchdringt alle Gegner, fliegt aber 40 % langsamer und braucht 50 %"
					+ " länger bis zum nächsten Wurf."
				),
				(
					"Splitterglut: Beim ersten Treffer zerfällt der Feuerball in 5 Splitter,"
					+ " die in alle Richtungen fliegen und je 35 % Schaden machen."
				),
				(
					"Glutsamen: Jeder Treffer hinterlässt eine Feuerpfütze (2 s, Radius 50),"
					+ " die alle 0,5 s jedem Gegner in ihr 20 % des Treffers als Schaden macht."
				),
				"Rang 7 – ab 11.500 Kills",
				(
					"Sonnenwende: Das Sonnenfeuer wächst im Flug: bis +10 % Größe und +10 %"
					+ " Schaden nach 400 px Flugstrecke."
				),
				(
					"Suchsplitter: Die Splitter lenken sich zum nächsten Gegner, den sie noch"
					+ " nicht getroffen haben. Dafür machen sie nur noch je 15 % statt 35 %"
					+ " Schaden."
				),
				(
					"Nachglut: Erlischt eine Feuerpfütze, explodiert sie und macht jedem Gegner"
					+ " in ihr 15 % des Treffers als Schaden. Jeden Gegner trifft höchstens alle"
					+ " 0,3 s eine Explosion."
				),
				"Rang 8 – ab 15.000 Kills",
				(
					"Meisterkarte: Schaltet eine neue seltene Level-up-Karte frei, passend zu"
					+ " deinem Talent in Rang 6: Korona nach Sonnenfeuer, Splitterregen nach"
					+ " Splitterglut, Flächenbrand nach Glutsamen. Wählst du dort um, wechselt"
					+ " auch die Karte."
				),
				(
					"Letzte Glut: Unter 35 % Leben machen deine Feuerbälle 15 % mehr Schaden"
					+ " und haben 50 % mehr Lebensraub."
				),
				(
					"Feuertanz: Wirfst du in Bewegung, ist die Abklingzeit des Feuerballs 5 %"
					+ " kürzer."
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


## Die Meisterkarten des Kettenblitzes (Etappe 4 der Talentbäume der Zauber) stehen mit ihrer
## Bedingung auf der Seite der Upgrades (und damit in der Enzyklopädie).
func test_the_upgrades_page_lists_the_chain_lightning_master_cards() -> void:
	var texts := _texts_in(_build(), InfoSection.Category.UPGRADES)

	for label: String in ["Endlosfunke", "Weltendonner", "Sturmwand"]:
		assert_has(texts, label)
	assert_true(_any_contains(texts, "Wanderfunke, Meisterkarte"))
	assert_true(_any_contains(texts, "Gewitterwand, Meisterkarte"))


## Die Meisterkarten des Pulsschlags (Etappe 6 der Talentbäume der Zauber) stehen mit ihrer
## Bedingung auf der Seite der Upgrades (und damit in der Enzyklopädie).
func test_the_upgrades_page_lists_the_pulse_master_cards() -> void:
	var texts := _texts_in(_build(), InfoSection.Category.UPGRADES)

	for label: String in ["Lawine", "Schwarzes Loch", "Vielklang"]:
		assert_has(texts, label)
	assert_true(_any_contains(texts, "Feuerwalze, Meisterkarte"))
	assert_true(_any_contains(texts, "Zwillingspuls, Meisterkarte"))
