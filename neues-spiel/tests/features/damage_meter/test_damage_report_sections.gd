extends DamageReportTestCase

# Neu (PRD Damage-Meter A6, E5, E6, Etappe 6): Der Reiter „Karten“ listet jede gewählte Karte mit
# Zeitpunkt, Name, Seltenheit (Farbe und Wort) und Stufe; Verschmelzungen und Wandlungen tragen
# ihre Seltenheit als Kennzeichen. Der Reiter „Heilung“ zeigt Heilung je Quelle mit Summe, HPS und
# Anteil und den Absorb der Barriere. Ohne Karten oder Heilung steht ein Hinweis.


func test_cards_show_time_name_rarity_and_level_in_order() -> void:
	var tally := new_tally()
	var wave := unlock_option("fire_wave", "Feuerwelle", UnlockAbilityEffect.Unlockable.FIREWAVE)
	tally.record_card_pick(wave, 1, 30000.0)
	tally.record_card_pick(card_option("Glühende Macht", UpgradeRarity.Rarity.EPIC), 2, 95000.0)

	var window := open_window(tally)

	assert_eq(
		window.get_card_lines(),
		(
			["0:30 | Feuerwelle | Normal | Stufe 1", "1:35 | Glühende Macht | Episch | Stufe 2"]
			as Array[String]
		)
	)


func test_the_rarity_has_its_color_and_fusions_are_marked() -> void:
	var tally := new_tally()
	tally.record_card_pick(card_option("Feuersturm", UpgradeRarity.Rarity.FUSION), 1, 0.0)
	tally.record_card_pick(card_option("Selten", UpgradeRarity.Rarity.RARE), 1, 0.0)

	var window := open_window(tally)

	var badges := window.get_card_badges()
	var pool := game_content.dungeon.upgrade_pool
	assert_eq(badges[0].get_text(), "Verschmelzung")
	assert_eq(badges[0].get_dot_color(), pool.get_color(UpgradeRarity.Rarity.FUSION))
	assert_eq(badges[1].get_dot_color(), pool.get_color(UpgradeRarity.Rarity.RARE))


func test_without_cards_the_hint_shows() -> void:
	var window := open_window(new_tally())

	assert_eq(window.get_card_lines(), [window.ui_config.cards_empty_text] as Array[String])


func test_healing_shows_each_source_with_sum_hps_share_and_total() -> void:
	var tally := new_tally()
	tally.record_heal(PlayerVitals.SOURCE_LIFESTEAL, 300.0)
	tally.record_heal(PlayerVitals.SOURCE_REGEN, 100.0)
	tally.record_heal(PlayerVitals.SOURCE_LIFESTEAL, 200.0)

	var window := open_window(tally)

	assert_eq(
		window.get_heal_lines(),
		(
			[
				"Lebensraub | 500 | 50 | 83 %",
				"Regeneration | 100 | 10 | 17 %",
				"Gesamt | 600 | 60 | 100 %",
			]
			as Array[String]
		)
	)


func test_small_heal_rates_keep_one_decimal() -> void:
	var tally := new_tally()
	tally.record_heal(PlayerVitals.SOURCE_REGEN, 34.0)

	var window := open_window(tally)

	assert_eq(window.get_heal_lines()[0], "Regeneration | 34 | 3,4 | 100 %")


func test_absorb_shows_what_the_barrier_swallowed() -> void:
	var tally := new_tally()
	tally.record_absorb(DamageMeterTally.ABSORB_BARRIER, 250.0)
	tally.record_absorb(DamageMeterTally.ABSORB_BARRIER, 50.0)

	var window := open_window(tally)

	assert_eq(window.get_absorb_lines(), ["Barriere | 300"] as Array[String])


func test_without_healing_or_absorb_the_hints_show() -> void:
	var window := open_window(new_tally(), 0.0)

	assert_eq(window.get_heal_lines(), [window.ui_config.heal_empty_text] as Array[String])
	assert_eq(window.get_absorb_lines(), [window.ui_config.absorb_empty_text] as Array[String])
