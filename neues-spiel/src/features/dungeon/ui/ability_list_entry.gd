class_name AbilityListEntry
extends PanelContainer
## Ein Eintrag der Fähigkeiten-Leiste (neu, ohne Vorbild in der Referenz): ein kleines gezeichnetes
## Symbol der Fähigkeit (`AbilityIcon`) ohne Text. Beim Abklingen deckt eine dunkle Fläche das
## Symbol ab und schrumpft von oben nach unten; ist es wieder frei, ist es ganz zu sehen. Alle
## Werte stehen erst im Infokasten unter dem Zeiger (`AbilityTooltip`).
##
## Ein Baustein: Er kennt weder Spiel noch Welt. Die Leiste gibt ihm je Frame die aktuellen Werte
## (`show_info`); er rechnet nichts. Er fängt die Maus (für den Infokasten), auch in der Pause.

## Die Szene des Infokastens.
@export var tooltip_scene: PackedScene

var _info: AbilityInfo = null
var _config: AbilityListUiConfig = null

@onready var _icon: AbilityIcon = %Icon
@onready var _cooldown_overlay: ColorRect = %CooldownOverlay


## Die Fähigkeit, die der Eintrag zeigt (`null` vor `show_info`).
func get_info() -> AbilityInfo:
	return _info


## Das Symbol des Eintrags.
func get_icon() -> AbilityIcon:
	return _icon


## Zeigt die Fähigkeit mit dem Stand ihrer Abklingzeit.
func show_info(info: AbilityInfo, config: AbilityListUiConfig) -> void:
	_info = info
	_config = config
	var display := config.get_display(info.ability_id)
	# Ohne Text zeigt Godot keinen Tooltip; `_make_custom_tooltip` ersetzt den Inhalt.
	tooltip_text = display.display_name
	_icon.custom_minimum_size = Vector2(config.icon_size_px, config.icon_size_px)
	_icon.show_ability(info.ability_id, display.color)
	_show_cooldown_state(info.cooldown, config)


## Wie viel des Symbols die dunkle Fläche gerade abdeckt, 0 bis 1 (0 = bereit).
func get_covered_fraction() -> float:
	if not _cooldown_overlay.visible:
		return 0.0
	return 1.0 - _cooldown_overlay.anchor_top


## Der Infokasten mit allen Werten der Fähigkeit. Godot gibt ihn nach dem Anzeigen frei, jeder
## Aufruf baut einen neuen.
func _make_custom_tooltip(_for_text: String) -> Object:
	var tooltip := tooltip_scene.instantiate() as AbilityTooltip
	tooltip.show_info(_info, _config)
	return tooltip


func _show_cooldown_state(cooldown: AbilityCooldown, config: AbilityListUiConfig) -> void:
	var covered_fraction := 0.0
	if cooldown.get_remaining_ms() > 0.0:
		covered_fraction = clampf(cooldown.get_progress(), 0.0, 1.0)
	_cooldown_overlay.color = config.cooldown_overlay_color
	_cooldown_overlay.visible = covered_fraction > 0.0
	_cooldown_overlay.anchor_top = 1.0 - covered_fraction
