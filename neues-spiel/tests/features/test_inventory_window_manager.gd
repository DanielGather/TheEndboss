extends GutTest

# Neu (PRD Inventar 3.4): die Verwaltung der Fenster: ein Fenster je Schlüssel, ein zweites Öffnen
# holt es nach vorne und lässt es aufblinken, Esc schließt das oberste, zwei Öffnen-Arten
# (schwebend, Seitenleiste) und das Merken der Art über das `SettingsRepository`.

const ManagerScene = preload("res://src/features/inventory_window/inventory_window_manager.tscn")

var _fake_repository: FakeSettingsRepository


func before_each() -> void:
	_fake_repository = FakeSettingsRepository.new()
	InventoryWindowManager.settings_repository = _fake_repository


func after_each() -> void:
	InventoryWindowManager.settings_repository = null


func _build_manager() -> InventoryWindowManager:
	var manager := add_child_autofree(ManagerScene.instantiate()) as InventoryWindowManager
	manager.size = Vector2(1000, 700)
	return manager


func _open(manager: InventoryWindowManager, key: StringName) -> InventoryWindow:
	return manager.open_window(key, "Titel %s" % key, "Lager", Label.new(), Vector2(100, 100))


func _escape() -> InputEventAction:
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	return cancel


func test_a_window_opens_with_title_location_and_content() -> void:
	var manager := _build_manager()
	var content := Label.new()

	var window := manager.open_window(&"bag-1", "Erzbeutel", "Lager", content, Vector2(100, 100))

	assert_true(manager.is_window_open(&"bag-1"))
	assert_eq(window.get_title(), "Erzbeutel")
	assert_eq(window.get_location_text(), "· in Lager")
	assert_eq(content.get_parent(), window.get_content())


func test_opening_an_open_window_brings_it_to_the_front_and_flashes() -> void:
	var manager := _build_manager()
	var first := _open(manager, &"a")
	_open(manager, &"b")

	var again := _open(manager, &"a")

	assert_eq(again, first)
	assert_eq(manager.get_open_windows().size(), 2)
	assert_eq(manager.get_open_windows().back(), first)
	assert_eq(first.self_modulate, first.ui_config.window_flash_color)


func test_a_floating_window_opens_right_of_the_pointer() -> void:
	var manager := _build_manager()
	var window := _open(manager, &"a")

	var offset := Vector2(window.ui_config.window_open_offset_px)
	assert_eq(window.position, Vector2(100, 100) + offset)


func test_a_floating_window_stays_inside_the_screen() -> void:
	var manager := _build_manager()

	var window := manager.open_window(&"a", "T", "Lager", Label.new(), Vector2(990, 690))

	assert_true(Rect2(Vector2.ZERO, manager.size).encloses(Rect2(window.position, window.size)))


func test_the_close_button_closes_the_window() -> void:
	var manager := _build_manager()
	var window := _open(manager, &"a")

	window.close_requested.emit(window)

	assert_false(manager.is_window_open(&"a"))


func test_escape_closes_the_top_window_only() -> void:
	var manager := _build_manager()
	_open(manager, &"a")
	_open(manager, &"b")

	manager._unhandled_input(_escape())

	assert_false(manager.is_window_open(&"b"))
	assert_true(manager.is_window_open(&"a"))


func test_escape_does_nothing_without_an_open_window() -> void:
	var manager := _build_manager()

	assert_false(manager.close_top_window())


func test_the_order_follows_the_last_click() -> void:
	var manager := _build_manager()
	var first := _open(manager, &"a")
	_open(manager, &"b")

	manager.bring_to_front(first)
	manager._unhandled_input(_escape())

	assert_false(manager.is_window_open(&"a"))
	assert_true(manager.is_window_open(&"b"))


func test_the_default_mode_is_floating_and_the_sidebar_is_hidden() -> void:
	var manager := _build_manager()
	_open(manager, &"a")

	assert_eq(manager.get_mode(), WindowOpenMode.Mode.FLOATING)
	assert_false((manager.get_node("%Sidebar") as Control).visible)


func test_switching_to_the_sidebar_moves_open_windows_there() -> void:
	var manager := _build_manager()
	var window := _open(manager, &"a")

	manager.set_mode(WindowOpenMode.Mode.SIDEBAR)

	assert_eq(window.get_parent(), manager.get_node("%SidebarList"))
	assert_true((manager.get_node("%Sidebar") as Control).visible)
	assert_false(window.is_draggable)


func test_a_window_opened_in_sidebar_mode_lands_in_the_sidebar() -> void:
	var manager := _build_manager()
	manager.set_mode(WindowOpenMode.Mode.SIDEBAR)

	var window := _open(manager, &"a")

	assert_eq(window.get_parent(), manager.get_node("%SidebarList"))


func test_switching_back_returns_the_windows_to_the_screen() -> void:
	var manager := _build_manager()
	var window := _open(manager, &"a")
	manager.set_mode(WindowOpenMode.Mode.SIDEBAR)

	manager.set_mode(WindowOpenMode.Mode.FLOATING)

	assert_eq(window.get_parent(), manager)
	assert_true(window.is_draggable)
	assert_false((manager.get_node("%Sidebar") as Control).visible)


func test_the_mode_is_remembered_and_read_back() -> void:
	var manager := _build_manager()

	manager.set_mode(WindowOpenMode.Mode.SIDEBAR)

	assert_eq(_fake_repository.window_open_mode, WindowOpenMode.Mode.SIDEBAR)
	var reopened := _build_manager()
	assert_eq(reopened.get_mode(), WindowOpenMode.Mode.SIDEBAR)


func test_switching_reports_the_new_mode() -> void:
	var manager := _build_manager()
	watch_signals(manager)

	manager.set_mode(WindowOpenMode.Mode.SIDEBAR)

	assert_signal_emitted_with_parameters(manager, "mode_changed", [WindowOpenMode.Mode.SIDEBAR])


func test_a_toast_goes_to_the_toast_label() -> void:
	var manager := _build_manager()

	manager.show_toast("Lager voll!")

	assert_eq(manager.get_toast().get_message(), "Lager voll!")
