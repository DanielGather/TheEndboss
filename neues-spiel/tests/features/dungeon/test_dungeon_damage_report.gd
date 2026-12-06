extends DungeonWorldTestCase

# Neu (PRD Damage-Meter A7, Etappe 8): „Schaden anzeigen“ (E9) im Ergebnis-Bildschirm (nach Sieg,
# Tod und Aufgeben) und im Pausenmenü öffnet die Auswertung des Zählwerks dieses Laufs. Esc schließt
# nur die Auswertung, der Ergebnis-Bildschirm bzw. das Pausenmenü bleibt. Im Pausenmenü fehlt der
# Knopf zur Enzyklopädie (er würde den Lauf verlassen). Ein neuer Lauf („Nochmal“ baut die Welt neu)
# beginnt ein neues Zählwerk.


func _hit(world: DungeonWorld, amount: float) -> void:
	var source := DamageMeterSource.create(
		DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_DIRECT
	)
	world.get_run().damage_meter.record_hit(source, amount, 0.0, false, false, false, 1000.0)


func _button_of(screen: Node) -> DamageReportButton:
	return screen.get_node("%DamageReportButton") as DamageReportButton


func _report_of(screen: Node) -> DamageReportWindow:
	return screen.get_node("%DamageReportWindow") as DamageReportWindow


func _total_text(world: DungeonWorld) -> String:
	return DamageMeterTexts.format_amount(
		world.get_run().damage_meter.get_total_effective(), world.damage_meter_config
	)


func test_the_result_screen_opens_the_report_of_the_run() -> void:
	var world := build_world()
	_hit(world, 1234.0)
	give_up(world)
	var screen := world.get_node("%ResultScreen") as DungeonResultScreen
	var button := _button_of(screen)

	assert_true(button.visible)
	assert_eq(button.text, "Schaden anzeigen")
	button.pressed.emit()

	var report := _report_of(screen)
	assert_true(report.is_open())
	assert_eq(report.get_head_texts()[0], _total_text(world))
	assert_true(report.get_encyclopedia_button().visible, "nach dem Lauf ist alles gebucht")
	assert_eq(report.get_encyclopedia_button().page, InfoSection.Category.DAMAGE_METER)


func test_escape_closes_only_the_report_and_gives_the_focus_back() -> void:
	var world := build_world()
	give_up(world)
	var screen := world.get_node("%ResultScreen") as DungeonResultScreen
	_button_of(screen).pressed.emit()
	watch_signals(world)

	get_viewport().push_input(escape())

	assert_false(_report_of(screen).is_open())
	assert_true(screen.visible)
	assert_true(_button_of(screen).has_focus())
	assert_signal_not_emitted(world, "exit_requested")


func test_the_pause_menu_shows_the_count_of_the_running_run() -> void:
	var world := build_world()
	_hit(world, 500.0)
	world.pause()
	var menu := world.get_node("%PauseMenu") as PauseMenu
	var button := _button_of(menu)

	assert_true(button.visible)
	assert_eq(button.text, "Schaden anzeigen")
	button.pressed.emit()

	var report := _report_of(menu)
	assert_true(report.is_open())
	assert_eq(report.get_head_texts()[0], _total_text(world))
	assert_false(report.get_encyclopedia_button().visible, "würde den Lauf verlassen")


func test_escape_in_the_paused_report_closes_it_and_a_second_escape_resumes() -> void:
	var world := build_world()
	world.pause()
	var menu := world.get_node("%PauseMenu") as PauseMenu
	_button_of(menu).pressed.emit()

	get_viewport().push_input(escape())

	assert_false(_report_of(menu).is_open())
	assert_true(menu.visible, "das Menü bleibt")
	assert_true(get_tree().paused)
	assert_true(_button_of(menu).has_focus())

	get_viewport().push_input(escape())

	assert_false(get_tree().paused, "zweites Esc setzt fort")


func test_a_new_run_starts_a_new_count() -> void:
	# „Nochmal“ baut die Welt neu (Main: `_restart_fullscreen_scene`); jede Welt hat ihr Zählwerk.
	var first := build_world()
	_hit(first, 500.0)
	give_up(first)
	var second := build_world()

	assert_ne(second.get_run().damage_meter, first.get_run().damage_meter)
	assert_eq(second.get_run().damage_meter.get_total_effective(), 0.0)
	give_up(second)
	var screen := second.get_node("%ResultScreen") as DungeonResultScreen
	_button_of(screen).pressed.emit()
	assert_eq(_report_of(screen).get_head_texts()[0], "0")
