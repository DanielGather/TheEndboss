class_name EntityHealthBar
extends Node2D
## Die dezente Lebensleiste über einer Figur (`entityHealthBar.visuals.ts` in TheIdle, für
## Spielfigur und Boss gemeinsam): ein abgerundeter Balken, zentriert über der Körpermitte, mit der
## Füllung von links bis zum Bruchteil des Lebens. `position` ist die Körpermitte der Figur (der
## Aufrufer führt sie nach); Breite, Höhe, Abstand nach oben, Ecken und Farben stehen in der
## `HealthBarConfig` (Regel 8: unabhängig von Skalierung und Hitbox der Figur).
##
## Die Szene führt nur aus: Sie zeigt, was ihr `show_fraction` sagt (die Aufrufer geben `hp /
## max_hp` roh, deshalb begrenzt die Leiste auf 0 bis 1). Die Geometrie ist in Rechtecken lesbar
## (`get_bar_rect`, `get_fill_rect`), das Zeichnen steht in `_draw`.

var _config: HealthBarConfig = null
var _fraction: float = 1.0
## Bis hierhin kann sich das Leben füllen (Am Abgrund); 1 = keine Grenze.
var _life_cap_fraction: float = 1.0
var _value_text: String = ""


## Die Config, aus der Maße und Farben kommen. Darf vor und nach dem Einhängen gerufen werden.
func setup(health_bar_config: HealthBarConfig) -> void:
	_config = health_bar_config
	queue_redraw()


## Zeigt diesen Bruchteil des Lebens, begrenzt auf 0 bis 1.
func show_fraction(hp_fraction: float) -> void:
	_fraction = clampf(hp_fraction, 0.0, 1.0)
	queue_redraw()


## Zeigt Leben und Maximum: die Füllung zum Bruchteil und, wenn die Config es will (`shows_value`),
## die Zahl "aktuell / maximal" mittig im Balken. Aufgerundet, damit ein lebender Gegner nie "0"
## zeigt.
func show_health(hp: float, max_hp: float) -> void:
	_value_text = "%d / %d" % [ceili(maxf(hp, 0.0)), ceili(max_hp)]
	show_fraction(hp / max_hp if max_hp > 0.0 else 0.0)


## Zeigt die Grenze, bis zu der sich das Leben füllt (Bruchteil, 1 = keine): eine Marke und der
## abgedunkelte Rest dahinter.
func show_life_cap(cap_fraction: float) -> void:
	var clamped := clampf(cap_fraction, 0.0, 1.0)
	if clamped == _life_cap_fraction:
		return
	_life_cap_fraction = clamped
	queue_redraw()


## Der Teil hinter der Grenze des Lebens (leer ohne Grenze).
func get_life_cap_rect() -> Rect2:
	if _life_cap_fraction >= 1.0:
		return Rect2()
	var bar_rect := get_bar_rect()
	var cap_x := bar_rect.position.x + bar_rect.size.x * _life_cap_fraction
	return Rect2(
		Vector2(cap_x, bar_rect.position.y), Vector2(bar_rect.end.x - cap_x, bar_rect.size.y)
	)


## Der Text im Balken (leer, solange `show_health` nie gerufen wurde).
func get_value_text() -> String:
	return _value_text


## Wird die Zahl gezeichnet?
func has_value() -> bool:
	return _config != null and _config.shows_value and not _value_text.is_empty()


## Der gezeigte Bruchteil, 0 bis 1.
func get_fraction() -> float:
	return _fraction


func has_config() -> bool:
	return _config != null


## Der ganze Balken (Hintergrund), relativ zur Körpermitte: zentriert, `offset_y` darüber.
func get_bar_rect() -> Rect2:
	return Rect2(-_config.width / 2.0, -_config.offset_y, _config.width, _config.height)


## Der gefüllte Teil, von links bis zum Bruchteil der Breite.
func get_fill_rect() -> Rect2:
	var bar_rect := get_bar_rect()
	return Rect2(bar_rect.position, Vector2(bar_rect.size.x * _fraction, bar_rect.size.y))


## Gibt es etwas zu füllen? Bei leerem Leben bleibt nur der Hintergrund.
func has_fill() -> bool:
	return _fraction > 0.0


## Der Radius der Ecken in ganzen Pixeln (der Rahmen des Balkens rundet ganzzahlig).
func get_corner_radius() -> int:
	return roundi(_config.corner_radius)


func _draw() -> void:
	if _config == null:
		return
	draw_style_box(_build_style(_config.background_color), get_bar_rect())
	if has_fill():
		draw_style_box(_build_style(_config.fill_color), get_fill_rect())
	_draw_life_cap()
	if has_value():
		_draw_value()


## Am Abgrund: der abgedunkelte Rest hinter der Grenze und die Marke an ihr.
func _draw_life_cap() -> void:
	var blocked := get_life_cap_rect()
	if not blocked.has_area():
		return
	draw_rect(blocked, _config.life_cap_blocked_color)
	draw_line(
		Vector2(blocked.position.x, blocked.position.y),
		Vector2(blocked.position.x, blocked.end.y),
		_config.life_cap_mark_color,
		_config.life_cap_mark_width
	)


## Die Zahl, mittig im Balken (waagerecht und senkrecht), mit Rand.
func _draw_value() -> void:
	var font := ThemeDB.fallback_font
	var font_size := _config.value_font_size_px
	var text_size := font.get_string_size(_value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var bar_rect := get_bar_rect()
	var baseline_y := (
		bar_rect.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	)
	var text_origin := Vector2(bar_rect.get_center().x - text_size.x / 2.0, baseline_y)
	draw_string_outline(
		font,
		text_origin,
		_value_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		_config.value_outline_size_px,
		_config.value_outline_color
	)
	draw_string(
		font,
		text_origin,
		_value_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		_config.value_color
	)


func _build_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(get_corner_radius())
	return style
