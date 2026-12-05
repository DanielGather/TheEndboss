class_name ColorContrast
extends RefCounted
## Kontrast zweier Farben nach WCAG (relative Leuchtdichte) und eine lesbare Fassung einer
## Akzentfarbe (Regel 14: Text in der Akzentfarbe nur mit mindestens 4,5 : 1 Kontrast). Reine
## Funktionen (Regel 5).

## Schritt, um den `readable` eine Farbe zu Weiß hin aufhellt.
const LIGHTEN_STEP: float = 0.05


## Das Kontrastverhältnis zweier Farben, 1 (gleich) bis 21 (Schwarz und Weiß).
static func ratio(first: Color, second: Color) -> float:
	var brighter := maxf(_luminance(first), _luminance(second))
	var darker := minf(_luminance(first), _luminance(second))
	return (brighter + 0.05) / (darker + 0.05)


## `color`, so weit zu Weiß hin aufgehellt, dass sie auf `background` mindestens `min_ratio`
## Kontrast hat; ist sie schon lesbar, unverändert.
static func readable(color: Color, background: Color, min_ratio: float) -> Color:
	var shown := color
	var share := 0.0
	while ratio(shown, background) < min_ratio and share < 1.0:
		share = minf(1.0, share + LIGHTEN_STEP)
		shown = color.lerp(Color(1.0, 1.0, 1.0, color.a), share)
	return shown


static func _luminance(color: Color) -> float:
	return 0.2126 * _channel(color.r) + 0.7152 * _channel(color.g) + 0.0722 * _channel(color.b)


static func _channel(value: float) -> float:
	if value <= 0.03928:
		return value / 12.92
	return pow((value + 0.055) / 1.055, 2.4)
