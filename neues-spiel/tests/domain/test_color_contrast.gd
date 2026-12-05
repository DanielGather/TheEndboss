extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.4, Etappe 15, Regel 14): Text in einer Akzentfarbe
# braucht mindestens 4,5 : 1 Kontrast zum Hintergrund (WCAG). `ColorContrast.readable` hellt eine zu
# dunkle Farbe zu Weiß hin auf, bis sie reicht, und lässt eine ausreichende unverändert.

const BACKGROUND: Color = Color(0.14, 0.22, 0.18)


func test_white_on_black_has_the_highest_ratio() -> void:
	assert_almost_eq(ColorContrast.ratio(Color.WHITE, Color.BLACK), 21.0, 0.01)
	assert_almost_eq(ColorContrast.ratio(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_almost_eq(ColorContrast.ratio(BACKGROUND, BACKGROUND), 1.0, 0.001)


func test_a_readable_color_stays_as_it_is() -> void:
	var bright := Color(0.9, 0.9, 0.6)
	assert_eq(ColorContrast.readable(bright, BACKGROUND, 4.5), bright)


func test_a_dark_color_is_lightened_until_it_reaches_the_ratio() -> void:
	var dark := Color(0.9, 0.3, 0.3)
	assert_lt(ColorContrast.ratio(dark, BACKGROUND), 4.5)

	var readable := ColorContrast.readable(dark, BACKGROUND, 4.5)

	assert_gte(ColorContrast.ratio(readable, BACKGROUND), 4.5)
	assert_gt(readable.r, readable.g, "der Farbton bleibt rot")
	assert_lt(ColorContrast.ratio(readable, BACKGROUND), 6.0, "nur so hell wie nötig")
