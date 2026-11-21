extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 6): `UiTabs` sind Reiter in einer Reihe; ein
# Strich gleitet unter den gewählten. Ein Klick meldet `tab_selected`, `select` wählt ohne Meldung.

var _tabs: UiTabs


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_tabs = UiTabs.new()
	_tabs.size = Vector2(600, 60)
	add_child_autofree(_tabs)


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _marker() -> Control:
	return _tabs.get_marker()


func _under(button: Button) -> bool:
	var marker_rect := _marker().get_global_rect()
	var button_rect := button.get_global_rect()
	return (
		is_equal_approx(marker_rect.position.x, button_rect.position.x)
		and is_equal_approx(marker_rect.size.x, button_rect.size.x)
		and is_equal_approx(marker_rect.end.y, button_rect.end.y)
	)


func test_one_button_per_title_and_the_first_is_chosen() -> void:
	_tabs.set_tabs(["Fähigkeiten", "Beute"] as Array[String])

	var titles: Array[String] = []
	for button: Button in _tabs.get_tab_buttons():
		titles.append(button.text)
	assert_eq(titles, ["Fähigkeiten", "Beute"] as Array[String])
	assert_eq(_tabs.get_selected(), 0)
	assert_true(_tabs.get_tab_buttons()[0].button_pressed)
	assert_eq(_tabs.get_tab_buttons()[0].theme_type_variation, &"TabButton")


func test_the_marker_sits_under_the_chosen_tab() -> void:
	_tabs.set_tabs(["Fähigkeiten", "Beute"] as Array[String])

	await wait_process_frames(3)

	assert_true(_under(_tabs.get_tab_buttons()[0]))


func test_a_click_reports_the_tab_and_moves_the_marker() -> void:
	_tabs.set_tabs(["Fähigkeiten", "Beute"] as Array[String])
	await wait_process_frames(3)
	watch_signals(_tabs)

	_tabs.get_tab_buttons()[1].pressed.emit()
	await wait_seconds(InterfaceService.interface_config.motion.marker_move_duration_s + 0.1)

	assert_signal_emitted_with_parameters(_tabs, "tab_selected", [1])
	assert_eq(_tabs.get_selected(), 1)
	assert_true(_under(_tabs.get_tab_buttons()[1]))


func test_select_chooses_without_reporting() -> void:
	_tabs.set_tabs(["Fähigkeiten", "Beute", "Stufe"] as Array[String])
	watch_signals(_tabs)

	_tabs.select(2)

	assert_eq(_tabs.get_selected(), 2)
	assert_true(_tabs.get_tab_buttons()[2].button_pressed)
	assert_false(_tabs.get_tab_buttons()[0].button_pressed)
	assert_signal_not_emitted(_tabs, "tab_selected")


func test_new_titles_keep_the_chosen_tab_when_it_still_exists() -> void:
	_tabs.set_tabs(["Fähigkeiten", "Beute", "Stufe"] as Array[String])
	_tabs.select(1)

	_tabs.set_tabs(["Fähigkeiten", "Beute", "Stufe"] as Array[String])
	assert_eq(_tabs.get_selected(), 1)

	_tabs.set_tabs(["Fähigkeiten"] as Array[String])
	assert_eq(_tabs.get_selected(), 0)


func test_the_marker_takes_a_given_color() -> void:
	# Regel 14: Der Auswahl-Marker trägt die Akzentfarbe des Inhalts.
	_tabs.set_marker_color(Color8(0x9b, 0x6c, 0xe8))

	var marker_style := _marker().get_theme_stylebox(&"panel") as StyleBoxFlat
	assert_eq(marker_style.bg_color, Color8(0x9b, 0x6c, 0xe8))
