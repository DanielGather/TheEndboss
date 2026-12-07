class_name FitScrollContainer
extends ScrollContainer
## Eine Rollfläche, die so hoch ist wie ihr Inhalt, solange das Fenster um sie herum auf den
## Bildschirm passt; erst darüber rollt sie (Schmiede-Fenster, 08.12.2026). Ein gewöhnlicher
## `ScrollContainer` hat keine Mindesthöhe und fiele in einem Fenster, das sich seinem Inhalt
## anpasst, auf null zusammen.
##
## Das Fenster ist der oberste Vorfahr, der noch in einem Container hängt: der Knoten unter einem
## Nicht-Container (das schwebende Fenster) oder unter einer anderen Rollfläche (die Liste der
## Seitenleiste). Seine übrigen Teile behalten ihre Höhe; die Rollfläche bekommt, was bis zur
## Bildschirmhöhe übrig bleibt, aber nie weniger als `min_height_px` (ein kürzerer Inhalt bleibt so
## kurz, wie er ist). Sie folgt dem Fenster und ihrem Inhalt; neben einer höheren Spalte ändert sich
## die Höhe des Fensters nicht, wenn der Inhalt wächst. Rollen geht nur senkrecht.

## Abstand des Fensters zum Bildrand, oben und unten zusammen, in Pixeln.
var screen_margin_px: float = 0.0:
	set(new_value):
		screen_margin_px = new_value
		_queue_fit()
## Weiter rollt die Fläche nicht zusammen, auch wenn das Fenster dann nicht ganz passt, in Pixeln.
var min_height_px: float = 0.0:
	set(new_value):
		min_height_px = new_value
		_queue_fit()

var _window: Control = null
var _content: Control = null
var _is_fit_queued: bool = false


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_ENTER_TREE:
			_watch_window()
			if not get_viewport().size_changed.is_connected(_queue_fit):
				get_viewport().size_changed.connect(_queue_fit)
		NOTIFICATION_CHILD_ORDER_CHANGED:
			_watch_content()
		NOTIFICATION_EXIT_TREE:
			_unwatch_window()
			if get_viewport().size_changed.is_connected(_queue_fit):
				get_viewport().size_changed.disconnect(_queue_fit)


func _watch_window() -> void:
	_unwatch_window()
	_window = _find_window()
	if _window != null:
		_window.minimum_size_changed.connect(_queue_fit)
	_queue_fit()


func _watch_content() -> void:
	var content := get_child(0) as Control if get_child_count() > 0 else null
	if content == _content:
		return
	if _content != null and _content.minimum_size_changed.is_connected(_queue_fit):
		_content.minimum_size_changed.disconnect(_queue_fit)
	_content = content
	if _content != null:
		_content.minimum_size_changed.connect(_queue_fit)
	_queue_fit()


func _unwatch_window() -> void:
	if _window != null and _window.minimum_size_changed.is_connected(_queue_fit):
		_window.minimum_size_changed.disconnect(_queue_fit)
	_window = null


func _find_window() -> Control:
	var window: Control = self
	while window.get_parent() is Container and window.get_parent() is not ScrollContainer:
		window = window.get_parent() as Control
	return window if window != self else null


func _queue_fit() -> void:
	if _is_fit_queued or not is_inside_tree():
		return
	_is_fit_queued = true
	_fit.call_deferred()


## Setzt die Mindesthöhe: der Inhalt, gedeckelt durch den Platz, den das Fenster übrig lässt.
func _fit() -> void:
	_is_fit_queued = false
	if not is_inside_tree() or get_child_count() == 0:
		return
	var content := get_child(0) as Control
	if content == null:
		return
	var content_height := content.get_combined_minimum_size().y
	var limit := INF
	if _window != null:
		var others := _window.get_combined_minimum_size().y - get_combined_minimum_size().y
		limit = get_viewport_rect().size.y - screen_margin_px - others
	var height := minf(content_height, maxf(min_height_px, limit))
	if not is_equal_approx(height, custom_minimum_size.y):
		custom_minimum_size.y = height
