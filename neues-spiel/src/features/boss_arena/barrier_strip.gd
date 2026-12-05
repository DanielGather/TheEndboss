class_name BarrierStrip
extends Node2D
## Der Barriere-Balken über der Lebensleiste der Figur (PRD Barriere, Schwarzglut und Verderben
## 4.3): so breit wie sie, mit eigener Form (Rauten-Spitze am Ende der Füllung), Symbol und eigener
## Zahl, in der Akzentfarbe der Barriere und mit bewegtem Licht (`BarrierShimmer`). Zeichnet neu
## nur, wenn sich etwas ändert.

var _look: BarrierLook = null
var _accent_color: Color = Color.WHITE
var _bar_rect: Rect2 = Rect2()
var _fraction: float = 0.0
var _value_text: String = ""
var _shows_value: bool = false


## Legt den Balken über `life_bar_rect` (Lebensleiste, relativ zur Körpermitte); die Zahl steht
## nur, wenn auch die Lebensleiste ihre zeigt (`health_bar_config.shows_value`).
func setup(config: BarrierConfig, health_bar_config: HealthBarConfig, life_bar_rect: Rect2) -> void:
	_look = config.look
	_accent_color = config.accent_color
	_shows_value = health_bar_config.shows_value
	var height := life_bar_rect.size.y * _look.strip_height_share
	var top := life_bar_rect.position.y - _look.strip_gap - height
	_bar_rect = Rect2(life_bar_rect.position.x, top, life_bar_rect.size.x, height)
	material = BarrierShimmer.create_material(_look, _bar_rect.position.x, _bar_rect.size.x)
	queue_redraw()


func has_look() -> bool:
	return _look != null


## Zeigt die Barriere (aufgerundet, wie das Leben) und den Füllstand 0 bis 1. Der Text steht auch
## ohne Zahl im Balken bereit (`get_value_text`).
func show_barrier(barrier: float, fraction: float) -> void:
	var value_text := "%s %d" % [Stats.get_definition(Stats.StatKey.BARRIER).icon, ceili(barrier)]
	if value_text == _value_text and is_equal_approx(fraction, _fraction):
		return
	_value_text = value_text
	_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


## Steht die Zahl im Balken (wie bei der Lebensleiste darunter)?
func shows_value() -> bool:
	return _shows_value


func get_value_text() -> String:
	return _value_text


func get_fraction() -> float:
	return _fraction


## Der ganze Balken (Hintergrund), relativ zur Körpermitte.
func get_bar_rect() -> Rect2:
	return _bar_rect


## Die Füllung: von links bis zum Füllstand, am Ende eine Rauten-Spitze (leer ohne Barriere).
func get_fill_polygon() -> PackedVector2Array:
	var fill_width := _bar_rect.size.x * _fraction
	if fill_width <= 0.0:
		return PackedVector2Array()
	var tip := minf(_look.strip_tip_length, fill_width)
	var left := _bar_rect.position.x
	var right := left + fill_width
	var top := _bar_rect.position.y
	var bottom := _bar_rect.end.y
	return PackedVector2Array(
		[
			Vector2(left, top),
			Vector2(right - tip, top),
			Vector2(right, (top + bottom) / 2.0),
			Vector2(right - tip, bottom),
			Vector2(left, bottom),
		]
	)


func _draw() -> void:
	if _look == null:
		return
	draw_rect(_bar_rect, _look.strip_background_color)
	var fill := get_fill_polygon()
	if not fill.is_empty():
		draw_colored_polygon(fill, Color(_accent_color, _look.strip_fill_alpha))
	if _shows_value:
		_draw_value()


## Symbol und Zahl mittig im Balken, mit dunklem Rand.
func _draw_value() -> void:
	var font := ThemeDB.fallback_font
	var font_size := _look.strip_font_size_px
	var text_size := font.get_string_size(_value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var center := _bar_rect.get_center()
	var baseline_y := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var origin := Vector2(center.x - text_size.x / 2.0, baseline_y)
	draw_string_outline(
		font,
		origin,
		_value_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		_look.strip_text_outline_px,
		_look.strip_text_outline_color
	)
	draw_string(
		font, origin, _value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _look.strip_text_color
	)
