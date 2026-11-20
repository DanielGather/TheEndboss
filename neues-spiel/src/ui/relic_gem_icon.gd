class_name RelicGemIcon
extends Control
## Das Bild eines Relikts (PRD_Sockel_Praegen 4.5): sein `icon`, oder solange es keins gibt, ein
## gezeichneter Edelstein in der Farbe seiner Stufe mit leichtem Glanz. Ein 1×1-Relikt ist ein
## Sechseck, ein 1×2-Relikt ein länglicher Kristall entlang der längeren Seite (gedreht im Raster
## also waagrecht). Größe über `size` oder `custom_minimum_size`.

## Anteil der Fläche, den der Stein füllt (Rand ringsum).
const FILL_SHARE: float = 0.78
## Wie stark der Glanz die Farbe aufhellt (0 bis 1).
const SHINE_AMOUNT: float = 0.55

var _relic: RelicDef = null
var _color: Color = Color.WHITE


## Zeigt dieses Relikt in dieser Farbe; mit `size_px` über 0 auch die Mindestgröße (in Listen).
func setup(relic: RelicDef, tier_color: Color, size_px: int = 0) -> void:
	_relic = relic
	_color = tier_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if size_px > 0:
		var height_factor := 2 if relic.size == RelicDef.Size.ONE_BY_TWO else 1
		custom_minimum_size = Vector2(size_px, size_px * height_factor)
	queue_redraw()


func _draw() -> void:
	if _relic == null:
		return
	if _relic.icon != null:
		draw_texture_rect(_relic.icon, Rect2(Vector2.ZERO, size), false)
		return
	var points := _build_gem_points()
	draw_colored_polygon(points, _color)
	draw_polyline(points + PackedVector2Array([points[0]]), _color.darkened(0.45), 1.5, true)
	var center := size / 2.0
	var shine := PackedVector2Array([points[0], points[1], center])
	draw_colored_polygon(shine, _color.lightened(SHINE_AMOUNT))


## Die Ecken des Steins: ein Sechseck (1×1) oder ein Kristall mit Spitzen an den kurzen Enden.
func _build_gem_points() -> PackedVector2Array:
	var center := size / 2.0
	var half := size * FILL_SHARE / 2.0
	if _relic.size == RelicDef.Size.ONE_BY_ONE:
		var radius := minf(half.x, half.y)
		var hexagon := PackedVector2Array()
		for corner in 6:
			hexagon.append(center + Vector2.from_angle(corner * TAU / 6.0 - PI / 2.0) * radius)
		return hexagon
	var is_horizontal := size.x > size.y
	var long_half := half.x if is_horizontal else half.y
	var short_half := half.y if is_horizontal else half.x
	var tip := short_half * 0.9
	var crystal := PackedVector2Array(
		[
			Vector2(0.0, -long_half),
			Vector2(short_half, -long_half + tip),
			Vector2(short_half, long_half - tip),
			Vector2(0.0, long_half),
			Vector2(-short_half, long_half - tip),
			Vector2(-short_half, -long_half + tip),
		]
	)
	for index in crystal.size():
		var corner := crystal[index]
		crystal[index] = center + (Vector2(corner.y, corner.x) if is_horizontal else corner)
	return crystal
