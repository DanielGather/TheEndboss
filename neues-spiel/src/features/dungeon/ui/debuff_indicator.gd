class_name DebuffIndicator
extends Control
## Die Anzeige einer Heilungsreduktion neben dem Lebensbalken (PRD Fähigkeiten-Upgrades 10.3): ein
## Kreis mit dem Zeichen der Reduktion, der mit der Restzeit abläuft, und daneben die Stärke
## ("-50 %"). Ein Baustein: Die Welt gibt ihm den aktiven Debuff je Bild (`show_debuff`) oder
## blendet
## ihn aus (`hide_debuff`). Er fängt keine Klicks.

## Texte, Maße und Farben (Stärke als Text, Größe des Kreises).
@export var ui_config: DungeonUiConfig

var _remaining_fraction: float = 0.0
var _color: Color = Color.WHITE

@onready var _icon_label: Label = %IconLabel
@onready var _reduction_label: Label = %ReductionLabel


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2.ONE * ui_config.debuff_indicator_size_px


## Zeigt den Debuff: Zeichen, Stärke und wie viel der Dauer noch übrig ist.
func show_debuff(debuff: ActiveDebuff) -> void:
	_icon_label.text = debuff.def.icon_text
	_icon_label.add_theme_color_override(&"font_color", debuff.def.tint_color)
	_reduction_label.text = ui_config.debuff_reduction_format.format(
		{"percent": UpgradeStrengthTexts.format_number(debuff.def.reduction * 100.0)}
	)
	tooltip_text = debuff.def.describe()
	_color = debuff.def.tint_color
	_remaining_fraction = debuff.get_remaining_fraction()
	visible = true
	queue_redraw()


func hide_debuff() -> void:
	visible = false


## Der Anteil der Dauer, der noch übrig ist (zum Prüfen).
func get_remaining_fraction() -> float:
	return _remaining_fraction


## Die Stärke, wie sie zu sehen ist ("−50 %").
func get_reduction_text() -> String:
	return _reduction_label.text


func _draw() -> void:
	var edge := minf(size.x, size.y)
	var center := Vector2(edge, edge) / 2.0
	var radius := edge / 2.0 - ui_config.debuff_ring_width_px
	draw_arc(
		center, radius, 0.0, TAU, 32, Color(_color, 0.25), ui_config.debuff_ring_width_px, true
	)
	draw_arc(
		center,
		radius,
		-PI / 2.0,
		-PI / 2.0 + TAU * _remaining_fraction,
		32,
		_color,
		ui_config.debuff_ring_width_px,
		true
	)
