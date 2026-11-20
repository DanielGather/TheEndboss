class_name GlowTexture
extends RefCounted
## Ein weicher, runder Verlauf von einer Farbe in der Mitte zu durchsichtig am Rand, für
## Leuchtkreise unter Objekten (Magnet, Schatz-Goblin). Darstellungsdetail, kein Spielwert: Die
## Größe kommt über die Skalierung (`get_scale_for_radius`).

## Kantenlänge des Verlaufsbilds in Pixeln.
const SIZE_PX: int = 64


static func build(color: Color) -> GradientTexture2D:
	var clear := color
	clear.a = 0.0
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, clear)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = SIZE_PX
	texture.height = SIZE_PX
	return texture


## Die Skalierung, mit der das Bild einen Kreis mit diesem Radius (Pixel) zeigt.
static func get_scale_for_radius(radius_px: float) -> float:
	return radius_px / (SIZE_PX / 2.0)
