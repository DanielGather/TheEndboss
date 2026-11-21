extends GutTest

# Neu, ohne TS-Vorlage (PRD UI-Überarbeitung, Etappe 5): `RatingBadge` zeigt eine Bewertung als
# Plakette: Punkt und Wort in der Farbe der Bewertung.

const BadgeScene = preload("res://src/ui/rating_badge.tscn")


func test_the_badge_shows_the_word_and_the_color() -> void:
	var badge := add_child_autofree(BadgeScene.instantiate()) as RatingBadge
	var color := Color8(0xe8, 0xa2, 0x3a)

	badge.show_rating("Schwer", color)

	assert_eq(badge.get_text(), "Schwer")
	var label := badge.get_node("%RatingLabel") as Label
	assert_eq(label.get_theme_color(&"font_color"), color)
	assert_eq((badge.get_node("%RatingDot") as Control).self_modulate, color)
	assert_eq(badge.theme_type_variation, &"RatingBadge")
