class_name MilestoneBonusRow
extends HBoxContainer
## Eine Zeile der Bonus-Liste im Reiter „Meilensteine“: Symbol, Name, Punkte, der Bonus daraus und
## die Knöpfe „−“ und „+“. Sie zeigt nur und meldet die Knöpfe (Call down, signal up); was sie
## bewirken, entscheidet das Panel.

## Einen Punkt in diesen Bonus legen.
signal invest_requested(stat: Stats.StatKey)
## Einen Punkt aus diesem Bonus zurücknehmen.
signal withdraw_requested(stat: Stats.StatKey)

var _bonus: MetaBonusDef = null

@onready var _icon_label: Label = %IconLabel
@onready var _name_label: Label = %NameLabel
@onready var _points_label: Label = %PointsLabel
@onready var _value_label: Label = %ValueLabel
@onready var _minus_button: Button = %MinusButton
@onready var _plus_button: Button = %PlusButton


func _ready() -> void:
	_minus_button.pressed.connect(func() -> void: withdraw_requested.emit(_bonus.stat))
	_plus_button.pressed.connect(func() -> void: invest_requested.emit(_bonus.stat))


## Zeigt diesen Bonus mit `points` Punkten; `can_invest`: ist ein Punkt frei?
func show_bonus(
	bonus: MetaBonusDef, points: int, can_invest: bool, ui_config: MilestonesUiConfig
) -> void:
	_bonus = bonus
	var definition := Stats.get_definition(bonus.stat)
	_icon_label.text = bonus.icon
	_name_label.text = bonus.display_name
	_name_label.custom_minimum_size.x = ui_config.name_min_width_px
	_points_label.text = ui_config.invested_format.format({"points": points})
	_value_label.text = (
		ui_config
		. bonus_value_format
		. format(
			{
				"value": "+" + _format_value(definition, points * bonus.value_per_point),
				"name": bonus.display_name,
			}
		)
	)
	_value_label.modulate.a = 1.0 if points > 0 else 0.5
	_minus_button.text = ui_config.minus_text
	_plus_button.text = ui_config.plus_text
	_minus_button.tooltip_text = ui_config.minus_tooltip_format.format({"name": bonus.display_name})
	_plus_button.tooltip_text = ui_config.plus_tooltip_format.format({"name": bonus.display_name})
	_minus_button.custom_minimum_size = ui_config.button_min_size
	_plus_button.custom_minimum_size = ui_config.button_min_size
	_minus_button.disabled = points <= 0
	_plus_button.disabled = not can_invest


func get_stat() -> Stats.StatKey:
	return _bonus.stat


## Der Wert im Format des Charakterwerts, mit deutschem Komma ("0,4").
static func _format_value(definition: StatDefinition, value: float) -> String:
	return Stats.format_stat_value(definition.format, value).replace(".", ",")
