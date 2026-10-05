extends GutTest

# Neu, ohne TS-Vorlage (die Referenz setzt `canvas.style.cursor = "none"`): Der `CursorAdapter`
# kapselt den Mauszeiger des Betriebssystems (Regel 3). Er hat keine Entscheidung, nur zwei
# Aufrufe; geprüft wird, dass sie den Modus der Maus umschalten (und danach wieder auf sichtbar
# stehen). Ohne Fenster (headless, wie der Test-Lauf) bleibt `Input.mouse_mode` wirkungslos: Dort
# sind die Tests `pending`, wie bei `DisplayAdapter`. Das Verhalten im echten Fenster ist von Hand
# geprüft (siehe NOTES.md); die Arena und der Zielcursor testen mit `FakeCursorAdapter`, dass sie
# die Aufrufe machen.


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _has_window() -> bool:
	return DisplayServer.get_name() != "headless"


func test_hiding_the_system_cursor_hides_the_mouse_but_keeps_it_working() -> void:
	if not _has_window():
		pending("Ohne Fenster (headless) ändert `Input.mouse_mode` nichts.")
		return

	# `HIDDEN` versteckt den Zeiger und liefert weiter Mausbewegungen (anders als `CAPTURED`).
	CursorAdapter.new().hide_system_cursor()

	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_HIDDEN)


func test_showing_the_system_cursor_makes_the_mouse_visible_again() -> void:
	if not _has_window():
		pending("Ohne Fenster (headless) ändert `Input.mouse_mode` nichts.")
		return

	var adapter := CursorAdapter.new()
	adapter.hide_system_cursor()

	adapter.show_system_cursor()

	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)


func test_both_calls_work_without_a_window() -> void:
	# Im Test-Lauf (headless) dürfen beide Aufrufe nichts Schlimmes tun.
	var adapter := CursorAdapter.new()

	adapter.hide_system_cursor()
	adapter.show_system_cursor()

	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)
