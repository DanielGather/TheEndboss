class_name RatingBadge
extends PanelContainer
## Eine Bewertung als Plakette (PRD UI-Überarbeitung, Etappe 5; neu, ohne Vorbild in TheIdle):
## Punkt und Wort in der Farbe der Bewertung auf einer zurückhaltenden Pille. Die Farbe trägt die
## Bedeutung nie allein, das Wort steht immer dabei.

@onready var _dot: Panel = %RatingDot
@onready var _label: Label = %RatingLabel


## Zeigt dieses Wort in dieser Farbe.
func show_rating(text: String, color: Color) -> void:
	_label.text = text
	_label.add_theme_color_override(&"font_color", color)
	_dot.self_modulate = color


func get_text() -> String:
	return _label.text


## Die Farbe des Punkts (die Farbe der Bewertung).
func get_dot_color() -> Color:
	return _dot.self_modulate
