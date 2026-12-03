extends GutTest

# Neu (PRD GUI-Untermenüs P18, 4.14): Aufbau und Tastatur des Patchnotes-Dialogs. Kopfzeile mit
# Titel links und Enzyklopädie-Knopf rechts; die Versionen stehen als Abschnitte mit Abstand, die
# neueste oben und hervorgehoben (Akzentfarbe, „Neueste Version“); „OK“ unten rechts mit dem
# Startfokus; Bild-auf/-ab, Pfeil hoch/runter, Pos1/Ende scrollen den Text, Esc schließt.

const DialogScene = preload("res://src/ui/patch_notes_dialog.tscn")
const NOTES_TEXT: String = """## 0.1.1 – 02.11.2026
- Neu: Bestzeiten
- Behoben: Absturz

## 0.1.0 – 01.11.2026
- Erste Testversion
"""


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _dialog() -> PatchNotesDialog:
	return add_child_autofree(DialogScene.instantiate()) as PatchNotesDialog


func _entries() -> Array[ChangelogEntry]:
	return Changelog.parse(NOTES_TEXT).get_entries()


## Viele lange Abschnitte, damit der Text sicher scrollt.
func _long_entries() -> Array[ChangelogEntry]:
	var text := ""
	for version_index in 12:
		text += "## 0.%d.0 – 01.11.2026\n" % (20 - version_index)
		for line_index in 8:
			text += (
				"- Geändert: Zeile %d mit etwas mehr Text, damit sie Platz braucht.\n" % line_index
			)
		text += "\n"
	return Changelog.parse(text).get_entries()


## Drückt und löst die erste Taste der Aktion, echt über den Viewport.
func _press(action_name: StringName) -> void:
	var key_event: InputEventKey = null
	for event in InputMap.action_get_events(action_name):
		if event is InputEventKey:
			key_event = event.duplicate() as InputEventKey
			break
	for is_pressed: bool in [true, false]:
		key_event.pressed = is_pressed
		get_viewport().push_input(key_event.duplicate())


func _scroll_bar(dialog: PatchNotesDialog) -> VScrollBar:
	return (dialog.get_node("%Text") as RichTextLabel).get_v_scroll_bar()


func _open_long(dialog: PatchNotesDialog) -> void:
	dialog.show_all(_long_entries())
	await wait_physics_frames(3)


func _contrast(first: Color, second: Color) -> float:
	var first_luminance := first.srgb_to_linear().get_luminance()
	var second_luminance := second.srgb_to_linear().get_luminance()
	return (
		(maxf(first_luminance, second_luminance) + 0.05)
		/ (minf(first_luminance, second_luminance) + 0.05)
	)


func test_the_head_has_the_title_left_and_the_encyclopedia_button_right() -> void:
	var dialog := _dialog()
	dialog.show_all(_entries())
	var title_label := dialog.get_node("%TitleLabel") as Label
	var button := dialog.get_encyclopedia_button()

	assert_eq(title_label.text, dialog.ui_config.all_title)
	assert_eq(dialog.get_title(), dialog.ui_config.all_title)
	assert_eq(title_label.get_parent(), button.get_parent(), "eine Kopfzeile")
	assert_lt(title_label.get_index(), button.get_index(), "Titel links, Knopf rechts")
	assert_eq(button.page, InfoSection.Category.FIRST_STEPS)


func test_the_encyclopedia_button_closes_and_asks_for_first_steps() -> void:
	var dialog := _dialog()
	dialog.show_update(_entries(), "0.1.1")
	watch_signals(dialog)

	dialog.get_encyclopedia_button().pressed.emit()

	assert_false(dialog.is_open())
	assert_signal_emitted(dialog, "closed", "nach einem Update wird die Version gemerkt")
	assert_signal_emitted_with_parameters(
		dialog, "encyclopedia_requested", [InfoSection.Category.FIRST_STEPS, ""]
	)


func test_only_the_newest_version_is_marked_and_in_the_accent_colour() -> void:
	var dialog := _dialog()
	var accent := dialog.get_theme_color(&"font_color", &"AccentLabel")

	var bbcode := dialog.build_bbcode(_entries())

	var newest_heading := dialog.ui_config.newest_heading_format.format(
		{"heading": "Version 0.1.1 – 02.11.2026"}
	)
	assert_string_contains(bbcode, "[color=#%s]" % accent.to_html(false))
	assert_string_contains(bbcode, newest_heading)
	assert_eq(bbcode.count("[color="), 1, "nur die neueste ist farbig")
	assert_false(
		bbcode.contains(
			dialog.ui_config.newest_heading_format.format({"heading": "Version 0.1.0 – 01.11.2026"})
		)
	)
	var text := dialog.build_bbcode(_entries())
	assert_lt(text.find("0.1.1"), text.find("0.1.0"), "neueste oben")


func test_the_sections_stand_apart() -> void:
	var dialog := _dialog()

	var bbcode := dialog.build_bbcode(_entries())

	assert_string_contains(bbcode, "[/ul]\n\n[font_size=")


func test_the_accent_colour_is_readable_on_the_window() -> void:
	var dialog := _dialog()
	var accent := dialog.get_theme_color(&"font_color", &"AccentLabel")
	var panel := dialog.get_node("%Panel") as Control
	var background := (panel.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color

	var contrast := _contrast(accent, background)

	assert_true(contrast >= 4.5, "%.2f" % contrast)


func test_ok_stands_bottom_right_and_has_the_start_focus() -> void:
	var dialog := _dialog()
	var close_button := dialog.get_node("%CloseButton") as Button

	dialog.show_all(_entries())
	await wait_physics_frames(2)

	assert_eq(close_button.size_flags_horizontal, Control.SIZE_SHRINK_END)
	assert_true(close_button.has_focus())


func test_enter_on_ok_closes() -> void:
	var dialog := _dialog()
	dialog.show_all(_entries())
	await wait_physics_frames(2)
	watch_signals(dialog)

	_press(&"ui_accept")

	assert_false(dialog.is_open())
	assert_signal_emitted(dialog, "closed")


func test_page_down_scrolls_one_page_and_keeps_the_focus_on_ok() -> void:
	var dialog := _dialog()
	await _open_long(dialog)
	var bar := _scroll_bar(dialog)
	assert_gt(bar.max_value, bar.page * 2.0, "Text muss länger als zwei Seiten sein")

	_press(&"ui_page_down")

	assert_almost_eq(bar.value, bar.page, 1.0)
	assert_true((dialog.get_node("%CloseButton") as Button).has_focus())

	_press(&"ui_page_up")

	assert_almost_eq(bar.value, 0.0, 0.5)


func test_arrow_down_and_up_scroll_by_the_step_of_the_config() -> void:
	var dialog := _dialog()
	await _open_long(dialog)
	var bar := _scroll_bar(dialog)

	_press(&"ui_down")

	assert_almost_eq(bar.value, float(dialog.ui_config.scroll_step_px), 0.5)
	assert_true((dialog.get_node("%CloseButton") as Button).has_focus(), "Fokus bleibt")

	_press(&"ui_up")

	assert_almost_eq(bar.value, 0.0, 0.5)


func test_end_and_home_jump_to_the_end_and_the_start() -> void:
	var dialog := _dialog()
	await _open_long(dialog)
	var bar := _scroll_bar(dialog)

	_press(&"ui_end")

	assert_almost_eq(bar.value, bar.max_value - bar.page, 1.0)

	_press(&"ui_home")

	assert_almost_eq(bar.value, 0.0, 0.5)


func test_with_the_focus_in_the_text_page_down_scrolls_exactly_one_page() -> void:
	var dialog := _dialog()
	await _open_long(dialog)
	var bar := _scroll_bar(dialog)
	(dialog.get_node("%Text") as Control).grab_focus()

	_press(&"ui_page_down")

	assert_almost_eq(bar.value, bar.page, 1.0)


func test_tab_stays_in_the_dialog() -> void:
	var dialog := _dialog()
	dialog.show_all(_entries())
	await wait_physics_frames(2)

	_press(&"ui_focus_next")

	assert_true(dialog.get_encyclopedia_button().has_focus())

	_press(&"ui_focus_next")

	assert_true((dialog.get_node("%CloseButton") as Button).has_focus())


func test_reopening_starts_at_the_top() -> void:
	var dialog := _dialog()
	await _open_long(dialog)
	_press(&"ui_page_down")
	dialog.close()

	dialog.show_all(_long_entries())
	await wait_physics_frames(2)

	assert_almost_eq(_scroll_bar(dialog).value, 0.0, 0.5)


func test_escape_closes_with_a_real_key() -> void:
	var dialog := _dialog()
	dialog.show_all(_entries())
	await wait_physics_frames(2)

	_press(&"ui_cancel")

	assert_false(dialog.is_open())


func test_keys_do_nothing_while_the_dialog_is_closed() -> void:
	var dialog := _dialog()
	await _open_long(dialog)
	dialog.close()
	var bar := _scroll_bar(dialog)

	_press(&"ui_page_down")

	assert_almost_eq(bar.value, 0.0, 0.5)
