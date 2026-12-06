extends MainTestCase

# Neu (PRD UI-Überarbeitung, Etappe 4): Der Hauptrahmen ist eine Seitenleiste. Oben Titel,
# Version, darunter die Navigation in Gruppen (Kampf, Figur, Handwerk, Konto) mit
# Lucide-Symbolen, unten Einstellungen, Patchnotes und Beenden. Ein Marker gleitet zum gewählten
# Eintrag, eine neue Seite blendet weich ein; mit "Animationen reduzieren" sofort. Die
# Debug-Spalte ist eine Schublade rechts, zu beim Start, F2 klappt sie auf und zu (Wunsch von
# Daniel, 21.11.2026).


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	super.after_each()


func _navigation(main: MainScreen) -> SideNavigation:
	return main.get_node("%SideNavigation") as SideNavigation


func _marker(main: MainScreen) -> Control:
	return main.get_node("%NavMarker") as Control


func _enabled_entries() -> Array[FeatureEntry]:
	var registry := load("res://src/features/main/feature_registry.tres") as FeatureRegistry
	return registry.get_enabled_entries(GameState.game_content.feature_flags)


func _button_with_text(main: MainScreen, text: String) -> Button:
	for button in nav_buttons(main):
		if button.text == text:
			return button
	fail_test('Kein Navigationsknopf "%s"' % text)
	return null


func _panel_buttons(main: MainScreen) -> Array[Button]:
	var buttons: Array[Button] = []
	for button in nav_buttons(main):
		if button.toggle_mode:
			buttons.append(button)
	return buttons


func _motion() -> UiMotionConfig:
	return InterfaceService.interface_config.motion


func _reduce_motion() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func _action(action_name: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = true
	return event


func test_the_sidebar_holds_title_and_version_at_the_top_and_no_total_level() -> void:
	var main := build_main()
	var sidebar := main.get_node("%Sidebar") as Control

	assert_null(main.get_node_or_null("%TotalLevelLabel"))
	var brand := (main.get_node("%VersionLabel") as Control).get_parent()
	assert_eq(brand.get_child_count(), 2, "Titel und Version, keine Lücke dazwischen")
	assert_true(sidebar.is_ancestor_of(main.get_node("%VersionLabel")))
	assert_true(sidebar.is_ancestor_of(_navigation(main)))


func test_the_navigation_lists_the_groups_in_order_with_their_entries() -> void:
	var main := build_main()
	var expected_texts: Array[String] = []
	for group: FeatureEntry.NavGroup in FeatureEntry.NavGroup.values():
		var group_entries := _enabled_entries().filter(
			func(entry: FeatureEntry) -> bool: return entry.nav_group == group
		)
		if group_entries.is_empty():
			continue
		if group == FeatureEntry.NavGroup.KNOWLEDGE:
			expected_texts.append(str(null))  # ein Abstand statt einer Überschrift
		else:
			expected_texts.append(main.navigation_ui_config.get_group_title(group))
		for entry: FeatureEntry in group_entries:
			expected_texts.append(entry.label)

	var shown_texts: Array[String] = []
	for child in main.get_node("%Navigation").get_children():
		shown_texts.append(str(child.get(&"text")))

	assert_eq(shown_texts, expected_texts)


func test_the_group_titles_are_labels_in_capitals() -> void:
	var main := build_main()

	for child in main.get_node("%Navigation").get_children():
		if child is Label:
			assert_eq((child as Label).theme_type_variation, &"NavGroupLabel")
			assert_true((child as Label).uppercase)


func test_every_navigation_button_shows_the_symbol_of_its_entry() -> void:
	var main := build_main()

	for entry in _enabled_entries():
		var button := _button_with_text(main, entry.label)
		# Ein gesperrter Eintrag (Berufung vor dem ersten Deathknight-Sieg) zeigt das Schloss.
		var is_locked := FeatureLock.get_reason(entry.feature) != ""
		var expected_icon := main.navigation_ui_config.locked_icon if is_locked else entry.icon
		assert_eq(button.icon, expected_icon, entry.label)
		assert_eq(button.theme_type_variation, &"SideNavButton", entry.label)


func test_settings_patch_notes_and_quit_sit_at_the_bottom_of_the_sidebar() -> void:
	var main := build_main()
	var settings_button := main.get_node("%SettingsButton") as Button
	var footer := settings_button.get_parent()

	assert_eq(footer.get_child(0), settings_button)
	assert_eq(footer.get_child(1), main.get_node("%PatchNotesButton"))
	assert_eq(footer.get_child(2), main.get_node("%QuitButton"))
	assert_eq(footer.get_parent().get_child(-1), footer, "ganz unten in der Seitenleiste")
	assert_true(main.get_node("%Sidebar").is_ancestor_of(footer))
	var config := main.navigation_ui_config
	assert_eq(settings_button.icon, config.settings_icon)
	assert_eq((main.get_node("%PatchNotesButton") as Button).icon, config.patch_notes_icon)
	assert_eq((main.get_node("%QuitButton") as Button).icon, config.quit_icon)


func test_the_marker_sits_on_the_selected_entry() -> void:
	var main := build_main()
	var selected := _panel_buttons(main)[0]

	await wait_process_frames(3)

	assert_true(_marker(main).visible)
	assert_eq(_marker(main).get_global_rect(), selected.get_global_rect())


func test_choosing_another_entry_moves_the_marker_there() -> void:
	var main := build_main()
	await wait_process_frames(3)
	var target := _panel_buttons(main)[1]

	target.pressed.emit()
	await wait_seconds(_motion().marker_move_duration_s + 0.1)

	assert_eq(_marker(main).get_global_rect(), target.get_global_rect())


func test_the_marker_glides_instead_of_jumping() -> void:
	var main := build_main()
	await wait_process_frames(3)
	var target := _panel_buttons(main)[1]

	target.pressed.emit()
	await wait_process_frames(1)

	assert_ne(_marker(main).get_global_rect(), target.get_global_rect(), "noch unterwegs")


func test_with_reduced_motion_the_marker_jumps_at_once() -> void:
	_reduce_motion()
	var main := build_main()
	await wait_process_frames(3)
	var target := _panel_buttons(main)[1]

	target.pressed.emit()

	assert_eq(_marker(main).get_global_rect(), target.get_global_rect())


func test_a_new_page_fades_and_slides_in() -> void:
	var main := build_main()
	await wait_process_frames(3)
	var target := _panel_buttons(main)[1]

	target.pressed.emit()
	await wait_process_frames(1)

	var page := _visible_panel(main)
	assert_lt(page.modulate.a, 1.0, "blendet ein")
	await wait_seconds(_motion().page_fade_duration_s + 0.1)
	assert_almost_eq(page.modulate.a, 1.0, 0.001)
	assert_almost_eq(page.position.y, 0.0, 0.001)


func test_with_reduced_motion_a_new_page_appears_at_once() -> void:
	_reduce_motion()
	var main := build_main()
	await wait_process_frames(3)

	_panel_buttons(main)[1].pressed.emit()
	await wait_process_frames(1)

	assert_almost_eq(_visible_panel(main).modulate.a, 1.0, 0.001)


func _visible_panel(main: MainScreen) -> Control:
	for panel in panels(main):
		if (panel as Control).visible:
			return panel as Control
	fail_test("Kein sichtbares Panel")
	return null


func test_the_debug_drawer_is_closed_at_the_start() -> void:
	var main := build_main()

	assert_false((main.get_node("%SideColumn") as Control).visible)


func test_f2_opens_and_closes_the_debug_drawer() -> void:
	var main := build_main()
	var drawer := main.get_node("%SideColumn") as Control

	main._unhandled_input(_action(&"toggle_debug_drawer"))
	assert_true(drawer.visible, "auf")

	main._unhandled_input(_action(&"toggle_debug_drawer"))
	assert_false(drawer.visible, "zu")


func test_the_debug_drawer_action_is_bound_to_f2() -> void:
	var keys: Array[Key] = []
	for event in InputMap.action_get_events(&"toggle_debug_drawer"):
		if event is InputEventKey:
			keys.append((event as InputEventKey).physical_keycode)

	assert_eq(keys, [KEY_F2] as Array[Key])
