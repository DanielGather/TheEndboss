class_name DungeonBar
extends PanelContainer
## Eine Leiste des Dungeon-Fensters: ein Dungeon mit Name, Beschreibung, Fortschritt, Stufenreihe,
## Modifikatoren der gewählten Stufe, Stärke gegen Empfehlung und dem Knopf "Dungeon betreten".
## Ein Baustein ohne eigene Regeln: Das Fenster (`DungeonPanel`) entscheidet, was gezeigt wird; die
## Leiste zeigt es und meldet die Wünsche (Stufe gewählt, betreten). Ein gesperrter Dungeon ist
## abgeblendet, zeigt statt der Stufen, was fehlt (als Text, nicht nur als Farbe), und lässt sich
## nicht betreten.

## Der Spieler hat eine Stufe dieses Dungeons gewählt.
signal tier_selected(dungeon: DungeonDef, tier: int)
## Der Spieler hat einen wählbaren Modifikator zu- oder abgeschaltet.
signal modifier_toggled(dungeon: DungeonDef, modifier_id: String, is_on: bool)
## Der Spieler will diesen Dungeon auf der gewählten Stufe betreten.
signal enter_requested(dungeon: DungeonDef, tier: int)
## Der Spieler hat auf das "i" geklickt: Die Info-Box soll angepinnt werden.
signal info_pinned(dungeon: DungeonDef, tier: int)

## Texte, Farben der Bewertung und Maße der Stufenknöpfe.
@export var ui_config: DungeonUiConfig

var _dungeon: DungeonDef = null
var _selected_tier: int = 0

@onready var _name_label: Label = %NameLabel
@onready var _info_button: InfoButton = %InfoButton
@onready var _status_label: Label = %StatusLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _tier_strip: HFlowContainer = %TierStrip
@onready var _modifier_choice: HFlowContainer = %ModifierChoice
@onready var _modifier_choice_title: Label = %ModifierChoiceTitle
@onready var _modifiers_label: Label = %ModifiersLabel
@onready var _assessment_row: HBoxContainer = %AssessmentRow
@onready var _player_power_label: Label = %PlayerPowerLabel
@onready var _recommended_power_label: Label = %RecommendedPowerLabel
@onready var _rating_label: Label = %RatingLabel
@onready var _selected_label: Label = %SelectedLabel
@onready var _enter_button: Button = %EnterButton


func _ready() -> void:
	_enter_button.text = ui_config.enter_button
	_enter_button.pressed.connect(_on_enter_pressed)
	_info_button.pressed.connect(_on_info_pressed)


## Zeigt den Dungeon: Name, Beschreibung, und je nach Freischaltung die Stufenreihe oder den
## Hinweis, was fehlt. Die Stufenreihe füllt `show_tiers`.
func show_choice(choice: DungeonChoice) -> void:
	_dungeon = choice.dungeon
	_name_label.text = choice.dungeon.display_name
	_description_label.text = choice.dungeon.description
	_description_label.visible = not choice.dungeon.description.is_empty()
	modulate = Color.WHITE if choice.is_unlocked else ui_config.locked_modulate
	_tier_strip.visible = choice.is_unlocked
	_assessment_row.visible = choice.is_unlocked
	_selected_label.visible = choice.is_unlocked
	_modifier_choice.visible = false
	_modifiers_label.visible = false
	_enter_button.disabled = not choice.is_unlocked
	_info_button.visible = choice.is_unlocked
	_status_label.text = _build_status_text(choice)


## Die Stufenknöpfe: `first_tier` bis `last_unlocked_tier` wählbar, danach `locked_count` gesperrte
## zur Vorschau. `selected_tier` ist hervorgehoben (die Auswahl löst kein Signal aus).
func show_tiers(
	first_tier: int, last_unlocked_tier: int, locked_count: int, selected_tier: int
) -> void:
	_selected_tier = selected_tier
	for button in _tier_strip.get_children():
		_tier_strip.remove_child(button)
		button.free()
	var button_group := ButtonGroup.new()
	for tier in range(first_tier, last_unlocked_tier + locked_count + 1):
		_tier_strip.add_child(_build_tier_button(tier, tier <= last_unlocked_tier, button_group))
	_show_selected_tier()


## Die Schalter neben den Stufen: je wählbarem Modifikator ein Knopf (an = zugeschaltet), mit
## Tooltip (Wirkung und Beute-Bonus). Ohne wählbare Modifikatoren ist die Reihe weg. Ein Klick
## meldet `modifier_toggled`.
func show_selectable_modifiers(
	selectable: Array[DungeonModifierDef], chosen_ids: PackedStringArray
) -> void:
	for child in _modifier_choice.get_children():
		if child != _modifier_choice_title:
			_modifier_choice.remove_child(child)
			child.free()
	_modifier_choice.visible = not selectable.is_empty()
	_modifier_choice_title.text = ui_config.modifier_choice_title
	for modifier in selectable:
		_modifier_choice.add_child(_build_modifier_button(modifier, chosen_ids.has(modifier.id)))


## Modifikatoren des Laufs (feste und gewählte) und die Beute, die sie zusammen bringen; ohne
## Modifikatoren ist die Zeile weg.
func show_modifiers(active: Array[DungeonModifierDef], loot_multiplier: float = 1.0) -> void:
	_modifiers_label.visible = not active.is_empty()
	var labels: Array[String] = []
	var explanations: Array[String] = []
	for modifier in active:
		labels.append(modifier.label)
		explanations.append(
			ui_config.modifier_entry_format.format(
				{"label": modifier.label, "description": modifier.description}
			)
		)
	_modifiers_label.text = ui_config.modifiers_card_format.format({"labels": ", ".join(labels)})
	if loot_multiplier > 1.0:
		_modifiers_label.text += ui_config.modifiers_loot_format.format(
			{"bonus": _format_bonus_percent((loot_multiplier - 1.0) * 100.0)}
		)
	_modifiers_label.tooltip_text = "\n".join(explanations)


## Stärke des Charakters, empfohlene Stärke und Bewertung (Wort und Farbe).
func show_assessment(assessment: TierAssessment) -> void:
	_player_power_label.text = ui_config.power_player_format.format(
		{"power": GermanNumberFormat.format_whole_number(assessment.player.power)}
	)
	_player_power_label.tooltip_text = (
		ui_config
		. power_tooltip_format
		. format(
			{
				"dps": GermanNumberFormat.format_whole_number(assessment.player.dps),
				"ehp": GermanNumberFormat.format_whole_number(assessment.player.ehp),
			}
		)
	)
	_recommended_power_label.text = ui_config.power_recommended_format.format(
		{"power": GermanNumberFormat.format_whole_number(assessment.recommended_power)}
	)
	_rating_label.text = ui_config.rating_format.format(
		{"rating": ui_config.get_rating_text(assessment.rating)}
	)
	_rating_label.add_theme_color_override(
		&"font_color", ui_config.get_rating_color(assessment.rating)
	)


## Richtet das "i" ein: Beschriftung und Tooltip aus den Texten der Box, und die Fabrik, die die Box
## für den Tooltip baut (sie bekommt die gewählte Stufe).
func setup_info(texts: DungeonInfoUiConfig, box_factory: Callable) -> void:
	_info_button.text = texts.info_button_text
	_info_button.tooltip_text = texts.info_button_tooltip
	_info_button.tooltip_factory = func() -> Control:
		return box_factory.call(_dungeon, _selected_tier)


## Die gewählte Stufe.
func get_selected_tier() -> int:
	return _selected_tier


## Das "i" (zum Prüfen und Bedienen).
func get_info_button() -> InfoButton:
	return _info_button


## Die Stufenknöpfe von links nach rechts (zum Prüfen).
func get_tier_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for button in _tier_strip.get_children():
		buttons.append(button as Button)
	return buttons


## Der Knopf "Dungeon betreten" (zum Prüfen).
func get_enter_button() -> Button:
	return _enter_button


## Der Text neben dem Namen: der Fortschritt oder, was zur Freischaltung fehlt.
func get_status_text() -> String:
	return _status_label.text


## Der Text der Bewertung, wie er gerade zu sehen ist.
func get_rating_text() -> String:
	return _rating_label.text


## Die Zeile der Modifikatoren, wie sie gerade zu sehen ist.
## Die Schalter der wählbaren Modifikatoren (zum Prüfen), von links nach rechts.
func get_modifier_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child in _modifier_choice.get_children():
		if child is Button:
			buttons.append(child as Button)
	return buttons


func get_modifiers_text() -> String:
	return _modifiers_label.text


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
		button.tooltip_text = ui_config.tier_locked_tooltip_format.format({"tier": str(tier)})
	button.set_pressed_no_signal(tier == _selected_tier)
	button.pressed.connect(_on_tier_pressed.bind(tier))
	return button


func _build_modifier_button(modifier: DungeonModifierDef, is_on: bool) -> Button:
	var button := Button.new()
	button.text = modifier.label
	button.theme_type_variation = &"NavButton"
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(0, ui_config.tier_button_min_size_px)
	button.tooltip_text = (
		ui_config
		. modifier_choice_tooltip_format
		. format(
			{
				"description": modifier.description,
				"bonus": _format_bonus_percent(modifier.loot_bonus_percent),
			}
		)
	)
	button.set_pressed_no_signal(is_on)
	button.toggled.connect(_on_modifier_toggled.bind(modifier.id))
	return button


func _format_bonus_percent(bonus_percent: float) -> String:
	return GermanNumberFormat.format_whole_number(roundf(bonus_percent))


func _show_selected_tier() -> void:
	_selected_label.text = ui_config.tier_selected_format.format({"tier": str(_selected_tier)})
	var bonus_points := _dungeon.get_drop_chance_bonus_points(_selected_tier) if _dungeon else 0.0
	if bonus_points > 0.0:
		_selected_label.text += ui_config.tier_drop_bonus_format.format(
			{"points": GermanNumberFormat.format_whole_number(roundf(bonus_points))}
		)


func _build_status_text(choice: DungeonChoice) -> String:
	if not choice.is_unlocked and not choice.locked_text.is_empty():
		return choice.locked_text
	if not choice.is_unlocked and not choice.required_boss_name.is_empty():
		return ui_config.locked_boss_format.format({"boss": choice.required_boss_name})
	if not choice.is_unlocked:
		return ui_config.locked_format.format(
			{"dungeon": choice.required_dungeon_name, "tier": str(choice.required_tier)}
		)
	if choice.highest_cleared_tier > 0:
		return ui_config.highest_tier_format.format({"tier": str(choice.highest_cleared_tier)})
	return ui_config.no_progress_text


func _on_tier_pressed(tier: int) -> void:
	_selected_tier = tier
	_show_selected_tier()
	tier_selected.emit(_dungeon, tier)


func _on_modifier_toggled(is_on: bool, modifier_id: String) -> void:
	modifier_toggled.emit(_dungeon, modifier_id, is_on)


func _on_info_pressed() -> void:
	info_pinned.emit(_dungeon, _selected_tier)


func _on_enter_pressed() -> void:
	enter_requested.emit(_dungeon, _selected_tier)
