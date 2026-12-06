extends ArenaEncounterTestCase

# Neu (PRD Damage-Meter A7, Etappe 8): Im Boss-Kampf öffnet „Schaden anzeigen“ im
# Ergebnis-Bildschirm (Sieg und Niederlage) und im Pausenmenü die Auswertung des Zählwerks des
# Kampfes. Der Knopf zur Enzyklopädie verließe die Arena: Er fehlt im Pausenmenü und, solange nach
# einem Sieg die Beute noch nicht abgeholt ist, auch im Ergebnis-Bildschirm.


func _button_of(screen: Node) -> DamageReportButton:
	return screen.get_node("%DamageReportButton") as DamageReportButton


func _report_of(screen: Node) -> DamageReportWindow:
	return screen.get_node("%DamageReportWindow") as DamageReportWindow


func test_after_a_defeat_the_result_screen_opens_the_report_of_the_fight() -> void:
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)
	lose_and_wait(arena)
	var screen := result_screen_of(arena)
	var button := _button_of(screen)

	assert_true(button.visible)
	button.pressed.emit()

	var report := _report_of(screen)
	assert_true(report.is_open())
	var tally := arena.get_encounter().damage_meter
	assert_gt(tally.get_total_effective(), 0.0)
	assert_eq(
		report.get_head_texts()[0],
		DamageMeterTexts.format_amount(tally.get_total_effective(), arena.damage_meter_config)
	)
	assert_true(report.get_encyclopedia_button().visible)


func test_after_a_victory_the_encyclopedia_waits_until_the_loot_is_claimed() -> void:
	var arena := arena_with_a_weak_boss()
	fight_until_the_result(arena)
	var screen := result_screen_of(arena)
	_button_of(screen).pressed.emit()

	assert_true(_report_of(screen).is_open())
	assert_false(_report_of(screen).get_encyclopedia_button().visible, "Beute offen")
	_report_of(screen).close()

	var choice := screen.get_node("%LootChoice") as BossLootChoice
	var first_card := choice.get_node("%Cards").get_child(0) as BossLootCard
	(first_card.get_node("%ChooseButton") as Button).pressed.emit()
	_button_of(screen).pressed.emit()

	assert_true(_report_of(screen).get_encyclopedia_button().visible, "Beute abgeholt")


func test_the_pause_menu_shows_the_count_of_the_fight_without_the_encyclopedia() -> void:
	var arena := build_arena_with_boss()
	hit_the_boss_once(arena)
	arena.pause()
	var menu := arena.get_node("%PauseMenu") as PauseMenu

	_button_of(menu).pressed.emit()

	var report := _report_of(menu)
	assert_true(report.is_open())
	assert_eq(
		report.get_head_texts()[0],
		DamageMeterTexts.format_amount(
			arena.get_encounter().damage_meter.get_total_effective(), arena.damage_meter_config
		)
	)
	assert_false(report.get_encyclopedia_button().visible)
	arena.resume()
