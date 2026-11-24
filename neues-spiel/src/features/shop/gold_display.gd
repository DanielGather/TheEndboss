class_name GoldDisplay
extends HBoxContainer
## Der Goldstand des Spielers (PRD Gold 4): Münz-Symbol und Betrag, im Kopf der Shop-Seite und über
## dem Lager. Liest nur den `GameState` und frischt bei `gold_changed` auf.

## Symbol, Farbe und Format.
@export var ui_config: SaleUiConfig

@onready var _icon: TextureRect = %CoinsIcon
@onready var _amount_label: Label = %AmountLabel


func _ready() -> void:
	_icon.texture = ui_config.coins_icon
	_icon.modulate = ui_config.gold_color
	_icon.custom_minimum_size = Vector2.ONE * ui_config.icon_size_px
	_amount_label.add_theme_color_override(&"font_color", ui_config.gold_color)
	GameState.gold_changed.connect(refresh)
	GameState.load_state_changed.connect(refresh.unbind(1))
	refresh()


func refresh() -> void:
	_amount_label.text = ui_config.format_gold(GameState.get_gold_amount())
