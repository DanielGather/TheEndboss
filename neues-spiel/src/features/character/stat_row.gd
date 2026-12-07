class_name StatRow
extends MarginContainer
## Eine Zeile der Werteübersicht (StatRow.tsx in TheIdle): Symbol, Name und der Endwert
## (zählt bei einer Änderung hoch, `CountUpLabel`, PRD UI-Überarbeitung 5.4);
## hat die Ausrüstung einen flachen Bonus, steht er als Etikett daneben ("+5") und der Wert ist
## hervorgehoben. Die Erklärung des Werts steht im Tooltip der Zeile, nicht dauerhaft darin
## (PRD GUI-Untermenüs P1, G10). Ein Klick klappt die Aufschlüsselung auf und zu: "Basis X ·
## Ausrüstung +Y · Gesamt Z" (mit "(+N %)", wenn es einen Prozent-Bonus gibt; der hat im Spiel
## noch keine Quelle, die Zeile ist wie in der Referenz generisch dafür gebaut).
##
## Der Baustein zeigt nur, was er bekommt (`show_stat`: Definition und Aufschlüsselung, beides aus
## `GameState.get_final_stats()`), und kennt den `GameState` nicht. Der Knopf (`%Frame`) liegt unter
## dem Inhalt und füllt die Zeile; der Inhalt fängt keine Klicks.

var _stat_definition: StatDefinition = null
var _stat_breakdown: StatBreakdown = null
var _is_breakdown_shown: bool = false

@onready var _frame: Button = %Frame
@onready var _icon_label: Label = %IconLabel
@onready var _name_label: Label = %NameLabel
@onready var _value_label: CountUpLabel = %ValueLabel
@onready var _bonus_label: Label = %BonusLabel
@onready var _breakdown_label: Label = %BreakdownLabel


## Der Text der Aufschlüsselung (`StatRow.tsx`): Basis, Ausrüstung (mit Vorzeichen, auch bei 0), bei
## einem Rahmenbonus eine eigene Quelle "Rahmen +X" und bei Boni des Passivbaums "Passivbaum +X"
## (beide stecken nicht in "Ausrüstung") und Gesamt, jeweils im Format des Werts.
static func format_breakdown(definition: StatDefinition, breakdown: StatBreakdown) -> String:
	var equipment_text := _format_signed(
		definition, breakdown.flat_bonus - breakdown.frame_bonus - breakdown.passive_bonus, true
	)
	if breakdown.percent_bonus != 0.0:
		var percent_sign := "+" if breakdown.percent_bonus > 0.0 else ""
		equipment_text += (
			" (%s%s)"
			% [
				percent_sign,
				Stats.format_stat_value(Stats.StatFormat.PERCENT, breakdown.percent_bonus)
			]
		)
	var frame_text := ""
	if breakdown.frame_bonus != 0.0:
		frame_text = " · Rahmen %s" % _format_signed(definition, breakdown.frame_bonus)
	if breakdown.passive_bonus != 0.0:
		frame_text += " · Passivbaum %s" % _format_signed(definition, breakdown.passive_bonus)
	# Der Grundwert des Angriffsschadens kommt vom Stab im aktiven Raster.
	# Der Stab steht als Zahl da, die Prozente rechnen von ihm (PRD Schadensrechnung wie in PoE).
	var is_attack := definition.key == Stats.StatKey.ATTACK_DAMAGE
	var base_label := "Stab" if is_attack else "Basis"
	var base_format := Stats.StatFormat.NUMBER if is_attack else definition.format
	return (
		"%s %s · Ausrüstung %s%s · Gesamt %s"
		% [
			base_label,
			Stats.format_stat_value(base_format, breakdown.base),
			equipment_text,
			frame_text,
			Stats.format_stat_value(definition.format, breakdown.total)
		]
	)


## Ein Wert mit Vorzeichen: "+5", "-3". Null bekommt das Plus nur, wenn `plus_for_zero` gesetzt ist
## (die Aufschlüsselung schreibt "Ausrüstung +0", das Etikett zeigt eine 0 gar nicht).
static func _format_signed(
	definition: StatDefinition, value: float, plus_for_zero: bool = false
) -> String:
	var sign_prefix := "+" if value > 0.0 or (plus_for_zero and value == 0.0) else ""
	return sign_prefix + Stats.format_stat_value(definition.format, value)


func _ready() -> void:
	_frame.pressed.connect(_on_frame_pressed)
	_update_breakdown()


## Zeigt diesen Wert. Eine aufgeklappte Aufschlüsselung bleibt offen und zeigt die neuen Zahlen.
func show_stat(definition: StatDefinition, breakdown: StatBreakdown) -> void:
	_stat_definition = definition
	_stat_breakdown = breakdown
	_icon_label.text = definition.icon
	_name_label.text = definition.label
	_frame.tooltip_text = definition.description

	var has_flat_bonus := breakdown.flat_bonus != 0.0
	var has_bonus := has_flat_bonus or breakdown.percent_bonus != 0.0
	_value_label.show_value(
		breakdown.total,
		func(value: float) -> String: return Stats.format_stat_value(definition.format, value)
	)
	_value_label.theme_type_variation = &"AccentLabel" if has_bonus else &""
	_bonus_label.visible = has_flat_bonus
	_bonus_label.text = _format_signed(definition, breakdown.flat_bonus)
	_update_breakdown()


func is_breakdown_shown() -> bool:
	return _is_breakdown_shown


func _update_breakdown() -> void:
	_breakdown_label.visible = _is_breakdown_shown
	_frame.set_pressed_no_signal(_is_breakdown_shown)
	if _stat_definition != null:
		_breakdown_label.text = format_breakdown(_stat_definition, _stat_breakdown)


func _on_frame_pressed() -> void:
	_is_breakdown_shown = not _is_breakdown_shown
	_update_breakdown()
