class_name UpgradeBarEntry
extends PanelContainer
## Ein Eintrag der Leiste der gewählten Upgrades (PRD Fähigkeiten-Upgrades 12.2): ein Symbol (das
## Zeichen der Option, sonst der erste Buchstabe des Namens), die Stufe als kleine Zahl und ein
## Rahmen in der Farbe der Seltenheit. Ein verbrauchtes Upgrade (Phönixasche) ist ausgegraut. Der
## Tooltip nennt Name, Stufe und die Wirkung der jetzigen Stufe. Ein Baustein ohne Spiellogik.

@onready var _icon_label: Label = %IconLabel
@onready var _stack_label: Label = %StackLabel


## Zeigt die Option auf dieser Stufe. `is_consumed` graut sie aus.
func show_upgrade(
	option: AbilityUpgradeOption,
	stacks: int,
	is_consumed: bool,
	ui_config: DungeonUiConfig,
	pool: UpgradePoolConfig
) -> void:
	_icon_label.text = option.icon if not option.icon.is_empty() else option.label.left(1)
	_stack_label.text = str(stacks)
	_stack_label.visible = stacks > 1
	custom_minimum_size = Vector2.ONE * ui_config.upgrade_bar_icon_size_px
	modulate.a = ui_config.upgrade_bar_consumed_alpha if is_consumed else 1.0
	tooltip_text = (
		ui_config
		. upgrade_bar_tooltip_format
		. format(
			{
				"name": option.label,
				"stack": str(stacks),
				"strength":
				option.get_effect_for_stack(stacks).describe_strength(ui_config.strength_texts),
			}
		)
	)
	var border := StyleBoxFlat.new()
	border.bg_color = ui_config.upgrade_bar_background_color
	border.border_color = pool.get_color(option.rarity)
	border.set_border_width_all(ui_config.upgrade_bar_border_px)
	border.set_corner_radius_all(4)
	add_theme_stylebox_override(&"panel", border)


## Das gezeigte Zeichen (zum Prüfen).
func get_icon_text() -> String:
	return _icon_label.text


## Die Stufenzahl, wie sie zu sehen ist; leer bei Stufe 1.
func get_stack_text() -> String:
	return _stack_label.text if _stack_label.visible else ""
