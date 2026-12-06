class_name DamageMeterBar
extends ColorRect
## Ein Balken des Live-Meters (PRD Damage-Meter A5): diese Fläche ist die Bahn, darauf liegt die
## Füllung in der Farbe der Zeile, so lang wie ihr Anteil am höchsten DPS. Die Füllung gleitet zur
## neuen Länge (`UiMotion.slide_to`); mit „Animationen reduzieren“ springt sie. Die Füllung ist ein
## freies Kind (kein Container), sonst setzte der Container ihre Größe zurück.

## Anteil am höchsten DPS (0–1), wie zuletzt gezeigt.
var _ratio: float = 0.0
## Zeigt der Balken schon etwas? Das erste Bild springt, erst danach gleitet die Füllung.
var _has_shown: bool = false
var _fill: ColorRect = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill = ColorRect.new()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fill)
	resized.connect(_on_resized)


## Setzt Länge (Anteil 0–1) und Farbe der Füllung.
func show_fill(ratio: float, fill_color: Color) -> void:
	_ratio = clampf(ratio, 0.0, 1.0)
	_fill.color = fill_color
	if _has_shown and size.x > 0.0:
		UiMotion.slide_to(_fill, _get_fill_rect())
	else:
		UiMotion.jump_to(_fill, _get_fill_rect())
	_has_shown = true


func get_ratio() -> float:
	return _ratio


## Die Füllung (zum Prüfen von Länge und Farbe).
func get_fill() -> ColorRect:
	return _fill


func _get_fill_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(size.x * _ratio, size.y))


func _on_resized() -> void:
	UiMotion.jump_to(_fill, _get_fill_rect())
