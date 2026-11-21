extends GutTest

# Neu, ohne TS-Vorlage: der Patchnotes-Dialog als Baustein. Er zeigt die Abschnitte, die er
# bekommt (Überschrift mit Version und Datum, Stichpunkte als Liste), lässt sich mit "OK" und Esc
# schließen und meldet es. Er entscheidet nichts.

const DialogScene = preload("res://src/ui/patch_notes_dialog.tscn")
const NOTES_TEXT: String = """## 0.1.1 – 02.11.2026
- Neu: Bestzeiten
- Behoben: Absturz

## 0.1.0 – 01.11.2026
- Erste Testversion
"""


func _dialog() -> PatchNotesDialog:
	return add_child_autofree(DialogScene.instantiate()) as PatchNotesDialog


func _entries() -> Array[ChangelogEntry]:
	return Changelog.parse(NOTES_TEXT).get_entries()


func _escape_event() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	return event


func test_the_dialog_starts_hidden() -> void:
	assert_false(_dialog().is_open())


func test_an_update_shows_the_title_with_the_version_and_the_entries() -> void:
	var dialog := _dialog()

	dialog.show_update(_entries(), "0.1.1")

	assert_true(dialog.is_open())
	assert_eq(dialog.get_title(), "Neu in Version 0.1.1")
	var text := dialog.get_text()
	assert_string_contains(text, "Version 0.1.1 – 02.11.2026")
	assert_string_contains(text, "Neu: Bestzeiten")
	assert_string_contains(text, "Behoben: Absturz")
	assert_string_contains(text, "Version 0.1.0 – 01.11.2026")
	assert_string_contains(text, "Erste Testversion")


func test_show_all_uses_the_plain_title() -> void:
	var dialog := _dialog()

	dialog.show_all(_entries())

	assert_eq(dialog.get_title(), "Patchnotes")


func test_the_newest_entry_stands_above_the_older_one() -> void:
	var dialog := _dialog()

	dialog.show_all(_entries())

	var text := dialog.get_text()
	assert_lt(text.find("Version 0.1.1"), text.find("Version 0.1.0"))


func test_no_entries_show_the_hint_text() -> void:
	var dialog := _dialog()

	dialog.show_all([] as Array[ChangelogEntry])

	assert_string_contains(dialog.get_text(), dialog.ui_config.empty_text)


func test_the_bullet_points_are_a_list() -> void:
	var dialog := _dialog()

	var bbcode := dialog.build_bbcode(_entries())

	assert_string_contains(bbcode, "[ul]\nNeu: Bestzeiten\nBehoben: Absturz\n[/ul]")


func test_square_brackets_in_the_notes_are_not_read_as_formatting() -> void:
	var dialog := _dialog()
	var entries := (
		Changelog.parse("## 0.1.1 – 02.11.2026\n- Neu: [b]fett[/b] bleibt Text\n").get_entries()
	)

	dialog.show_all(entries)

	assert_string_contains(dialog.get_text(), "[b]fett[/b] bleibt Text")


func test_the_ok_button_closes_and_reports() -> void:
	var dialog := _dialog()
	dialog.show_all(_entries())
	watch_signals(dialog)

	(dialog.get_node("%CloseButton") as Button).pressed.emit()

	assert_false(dialog.is_open())
	assert_signal_emitted(dialog, "closed")


func test_the_button_has_the_text_of_the_config() -> void:
	var dialog := _dialog()

	assert_eq((dialog.get_node("%CloseButton") as Button).text, dialog.ui_config.close_button)


func test_escape_closes_and_reports_once() -> void:
	var dialog := _dialog()
	dialog.show_all(_entries())
	watch_signals(dialog)

	dialog._unhandled_input(_escape_event())
	dialog._unhandled_input(_escape_event())

	assert_false(dialog.is_open())
	assert_signal_emit_count(dialog, "closed", 1)


func test_escape_does_nothing_while_the_dialog_is_closed() -> void:
	var dialog := _dialog()
	watch_signals(dialog)

	dialog._unhandled_input(_escape_event())

	assert_signal_not_emitted(dialog, "closed")


func test_the_text_area_has_the_size_of_the_config() -> void:
	var dialog := _dialog()

	var text_area := dialog.get_node("%Text") as RichTextLabel

	assert_eq(
		text_area.custom_minimum_size,
		Vector2(dialog.ui_config.text_width_px, dialog.ui_config.text_height_px)
	)
	assert_true(text_area.scroll_active)


func test_opening_zooms_the_window_in_and_closing_hides_it_after_zooming_out() -> void:
	# PRD UI-Überarbeitung 5.6 (Etappe 10): wie `UiModal`.
	InterfaceService.setup(InterfaceService.interface_config)
	var dialog := _dialog()

	dialog.show_all(_entries())
	assert_lt((dialog.get_node("%Panel") as Control).scale.x, 1.0)

	dialog.close()
	assert_false(dialog.is_open())
	assert_true(dialog.visible, "zoomt noch zu")
	await wait_seconds(InterfaceService.get_motion().window_close_duration_s + 0.1)
	assert_false(dialog.visible)
