class_name BossSelectRow
extends HBoxContainer
## Eine Zeile der Boss-Auswahl: der Name des Boss, seine bisherigen Kämpfe, die Stufenwahl mit
## Affixen, Belohnung und Bewertung der gewählten Stufe (PRD Balancing-Leiter 7.4) und der Knopf
## "Kampf beginnen". Ein Baustein: Er kennt weder den `GameState` noch die Arena, er zeigt, was ihm
## `show_boss`, `show_tiers` und `show_tier_view` sagen, und meldet Wünsche per Signal.

## Der Spieler will den Kampf gegen diesen Boss beginnen.
signal fight_requested
## Der Spieler hat diese Stufe gewählt.
signal tier_selected(tier: int)
## Der Spieler hat auf das "i" der Stufen geklickt (die Erklärung soll als Fenster bleiben).
signal tier_info_pinned(tier: int)

## Die Texte der Boss-Auswahl (Stufenknöpfe, Tooltips); das Panel setzt sie vor dem Einhängen.
var ui_config: BossSelectUiConfig

var _selected_tier: int = 1

@onready var _name_label: Label = %NameLabel
@onready var _record_label: Label = %RecordLabel
@onready var _fight_button: Button = %FightButton
@onready var _tier_box: VBoxContainer = %TierBox
@onready var _tier_label: Label = %TierLabel
@onready var _tier_strip: HFlowContainer = %TierStrip
@onready var _tier_info_button: InfoButton = %TierInfoButton
@onready var _scaling_label: Label = %ScalingLabel
@onready var _affix_label: Label = %AffixLabel
@onready var _reward_label: Label = %RewardLabel
@onready var _power_label: Label = %PowerLabel
@onready var _rating_label: Label = %RatingLabel


func _ready() -> void:
	_fight_button.pressed.connect(fight_requested.emit)
	_tier_info_button.pressed.connect(func() -> void: tier_info_pinned.emit(_selected_tier))
	_tier_box.visible = false


## Zeigt diesen Boss: Name, Text der bisherigen Kämpfe und die Beschriftung des Knopfes.
func show_boss(boss_name: String, record_text: String, fight_text: String) -> void:
	_name_label.text = boss_name
	_record_label.text = record_text
	_fight_button.text = fight_text


## Die Stufenknöpfe: 1 bis `tier_count`, wählbar bis `highest_unlocked`, `selected` gedrückt. Ohne
## Stufen (`tier_count` unter 2) bleibt die Stufenwahl verborgen.
func show_tiers(tier_count: int, highest_unlocked: int, selected: int) -> void:
	_selected_tier = selected
	_tier_box.visible = tier_count > 1
	_tier_label.text = ui_config.tier_label
	for button in _tier_strip.get_children():
		_tier_strip.remove_child(button)
		button.queue_free()
	var button_group := ButtonGroup.new()
	for tier in range(1, tier_count + 1):
		_tier_strip.add_child(_build_tier_button(tier, tier <= highest_unlocked, button_group))


## Richtet das "i" der Stufen ein: Beschriftung, Tooltip-Text und die Fabrik, die die Erklärung
## der gewählten Stufe als Tooltip baut (sie bekommt die Stufe).
func setup_tier_info(button_text: String, tooltip: String, box_factory: Callable) -> void:
	_tier_info_button.text = button_text
	_tier_info_button.tooltip_text = tooltip
	_tier_info_button.tooltip_factory = func() -> Control: return box_factory.call(_selected_tier)


## Zeigt was wächst, Affixe, Belohnung und Bewertung der gewählten Stufe.
func show_tier_view(view: BossTierView) -> void:
	_scaling_label.text = view.scaling_text
	_affix_label.text = view.affix_text
	_affix_label.tooltip_text = view.affix_tooltip
	_reward_label.text = view.reward_text
	_power_label.text = view.power_text
	_power_label.tooltip_text = view.power_tooltip
	_rating_label.text = view.rating_text
	_rating_label.add_theme_color_override(&"font_color", view.rating_color)


func get_selected_tier() -> int:
	return _selected_tier


## Die Stufenknöpfe von links nach rechts (nur lesen).
func get_tier_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for button in _tier_strip.get_children():
		buttons.append(button as Button)
	return buttons


func _build_tier_button(tier: int, is_unlocked: bool, button_group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = str(tier)
	button.theme_type_variation = &"NavButton"
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.toggle_mode = true
	button.button_group = button_group
	button.custom_minimum_size = Vector2.ONE * ui_config.tier_button_min_size_px
	button.disabled = not is_unlocked
	if not is_unlocked:
		button.tooltip_text = ui_config.tier_locked_tooltip_format.format(
			{"tier": str(tier), "previous": str(tier - 1)}
		)
	button.set_pressed_no_signal(tier == _selected_tier)
	button.pressed.connect(_on_tier_pressed.bind(tier))
	return button


func _on_tier_pressed(tier: int) -> void:
	_selected_tier = tier
	tier_selected.emit(tier)
