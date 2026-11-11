class_name InventoryWindowManager
extends Control
## Verwaltet die offenen Fenster von Taschen und Stationen (PRD Inventar 3.4): Es öffnet ein Fenster
## je Schlüssel (ein zweites Öffnen holt das Fenster nach vorne und lässt es aufblinken), schließt
## es (✕, `close_window`) und schließt mit Esc (Action `ui_cancel`) das oberste. Ist keines offen,
## fängt es Esc nicht ab: Das Pausen- und Zurück-Verhalten bleibt wie bisher.
##
## Zwei Öffnen-Arten (`WindowOpenMode`): schwebend (neben dem Mauszeiger, verschiebbar) oder in
## einer Seitenleiste rechts (gestapelt, nicht verschiebbar). Die Art ist eine Geräte-Einstellung
## und wird über das `SettingsRepository` gemerkt (`settings_repository`, von der Hauptszene
## gesetzt; null = nichts wird gemerkt). Beim Umschalten ziehen offene Fenster mit um.
##
## Die Ebene deckt das ganze Fenster des Spiels ab (`top_level`) und nimmt selbst keine Mausklicks
## an; nur die Fenster und die Seitenleiste tun es. Das Manager kennt weder `GameState` noch Items:
## Wer ein Fenster öffnet, gibt Schlüssel, Titel, Ort und den fertigen Inhalt mit.

## Die Öffnen-Art hat gewechselt.
signal mode_changed(new_mode: WindowOpenMode.Mode)
## Ein Fenster wurde geöffnet oder geschlossen (die Menge der offenen Fenster hat sich geändert).
signal windows_changed

## Wo die Öffnen-Art gemerkt wird (Gerät, nicht Spielstand). Die Hauptszene setzt es; null im Test
## ohne Datei.
static var settings_repository: SettingsRepository = null

## Texte und Maße der Fenster.
@export var ui_config: InventoryGridUiConfig
## Ein Fenster (`InventoryWindow`).
@export var window_scene: PackedScene

var _mode: WindowOpenMode.Mode = WindowOpenMode.Mode.FLOATING
var _windows_by_key: Dictionary[StringName, InventoryWindow] = {}
## Die offenen Fenster, das oberste zuletzt.
var _focus_order: Array[InventoryWindow] = []

@onready var _sidebar: PanelContainer = %Sidebar
@onready var _sidebar_list: VBoxContainer = %SidebarList
@onready var _toast: ToastLabel = %Toast


func _ready() -> void:
	top_level = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit_to_viewport()
	get_viewport().size_changed.connect(_fit_to_viewport)
	if settings_repository != null:
		_mode = settings_repository.load_window_open_mode(WindowOpenMode.Mode.FLOATING)
	_update_sidebar_visibility()


## Zeigt eine Kurzmeldung unten in der Mitte (`ToastLabel`).
func show_toast(message: String) -> void:
	_toast.show_message(message)


func get_toast() -> ToastLabel:
	return _toast


func get_mode() -> WindowOpenMode.Mode:
	return _mode


## Schaltet die Öffnen-Art um und merkt sie. Offene Fenster ziehen um. Ein Speicherfehler ändert
## die Art trotzdem (sie gilt bis zum Beenden); er wird in der Konsole gemeldet.
func set_mode(new_mode: WindowOpenMode.Mode) -> void:
	if new_mode == _mode:
		return
	_mode = new_mode
	for window in _focus_order:
		_attach(window)
	_update_sidebar_visibility()
	if settings_repository != null:
		var outcome := settings_repository.save_window_open_mode(new_mode)
		if not outcome.is_ok:
			push_error("%s: %s" % [outcome.code, outcome.message])
	mode_changed.emit(new_mode)


## Öffnet das Fenster mit diesem Schlüssel. `content` wird in den Inhaltsbereich gehängt; schwebend
## öffnet das Fenster neben `pointer_position` (Bildschirmkoordinaten). Ist das Fenster schon offen,
## kommt es nach vorne und blinkt (`content` wird dann nicht benutzt und bleibt dem Aufrufer).
func open_window(
	window_key: StringName,
	title: String,
	location: String,
	content: Control,
	pointer_position: Vector2
) -> InventoryWindow:
	var existing_window: InventoryWindow = _windows_by_key.get(window_key, null)
	if existing_window != null:
		bring_to_front(existing_window)
		existing_window.flash()
		return existing_window

	var window := window_scene.instantiate() as InventoryWindow
	window.window_key = window_key
	_windows_by_key[window_key] = window
	_focus_order.append(window)
	window.close_requested.connect(_on_close_requested)
	window.focus_requested.connect(bring_to_front)
	_attach(window)
	window.set_titles(title, location)
	window.get_content().add_child(content)
	if _mode == WindowOpenMode.Mode.FLOATING:
		window.reset_size()
		window.position = (
			pointer_position - global_position + Vector2(ui_config.window_open_offset_px)
		)
		window.keep_inside(Rect2(Vector2.ZERO, size))
	_update_sidebar_visibility()
	move_child(_toast, -1)
	window.play_open_animation.call_deferred()
	windows_changed.emit()
	return window


func close_window(window_key: StringName) -> void:
	var window: InventoryWindow = _windows_by_key.get(window_key, null)
	if window == null:
		return
	_windows_by_key.erase(window_key)
	_focus_order.erase(window)
	window.get_parent().remove_child(window)
	window.queue_free()
	_update_sidebar_visibility()
	windows_changed.emit()


## Schließt das oberste Fenster. false, wenn keines offen war.
func close_top_window() -> bool:
	if _focus_order.is_empty():
		return false
	close_window(_focus_order.back().window_key)
	return true


func bring_to_front(window: InventoryWindow) -> void:
	_focus_order.erase(window)
	_focus_order.append(window)
	if _mode == WindowOpenMode.Mode.FLOATING:
		move_child(window, -1)
		move_child(_toast, -1)


func is_window_open(window_key: StringName) -> bool:
	return _windows_by_key.has(window_key)


func get_open_window(window_key: StringName) -> InventoryWindow:
	return _windows_by_key.get(window_key, null)


## Die offenen Fenster, das oberste zuletzt.
func get_open_windows() -> Array[InventoryWindow]:
	return _focus_order.duplicate()


## Die Schlüssel der offenen Fenster, das oberste zuerst (für Shift + Klick).
func get_open_window_keys_top_first() -> Array[StringName]:
	var keys: Array[StringName] = []
	for window_index in range(_focus_order.size() - 1, -1, -1):
		keys.append(_focus_order[window_index].window_key)
	return keys


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and close_top_window():
		get_viewport().set_input_as_handled()


## Hängt das Fenster in die Ebene (schwebend) oder die Seitenleiste.
func _attach(window: InventoryWindow) -> void:
	var is_floating := _mode == WindowOpenMode.Mode.FLOATING
	window.is_draggable = is_floating
	var target: Control = self if is_floating else _sidebar_list
	if window.get_parent() == target:
		return
	if window.get_parent() != null:
		window.get_parent().remove_child(window)
	target.add_child(window)
	if is_floating:
		window.reset_size()
		window.keep_inside(Rect2(Vector2.ZERO, size))


func _update_sidebar_visibility() -> void:
	_sidebar.visible = _mode == WindowOpenMode.Mode.SIDEBAR and not _focus_order.is_empty()


func _fit_to_viewport() -> void:
	global_position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size


func _on_close_requested(window: InventoryWindow) -> void:
	close_window(window.window_key)
