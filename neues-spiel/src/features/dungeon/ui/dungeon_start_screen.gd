class_name DungeonStartScreen
extends Control
## Der Start-Bildschirm des Dungeons (DungeonStartScreen.tsx in TheIdle): ein Rahmen "Dungeon" über
## der abgedunkelten, noch stillen Welt mit der Einleitung, der Fähigkeit, mit der der Lauf beginnt
## (immer der Feuerball, PRD 7.2: nur Anzeige, keine Auswahl), und dem Knopf "Dungeon betreten".
## Neu ist "Zurück" (die Referenz zeigt den Bildschirm als Seite der Navigation).
##
## Die Einleitung nennt die Tasten aus der InputMap (`InputActionText`, Regel 3): Bewegen (WASD) und
## Pause (Esc); dass der Feuerball im Dungeon von selbst zielt, steht im Text. Ein Baustein: Er
## meldet die Wünsche, die Welt beginnt den Lauf oder schließt.

## Der Spieler hat einen anderen Dungeon oder eine andere Stufe gewählt.
signal selection_changed(dungeon: DungeonDef, tier: int)
## Der Spieler will den Lauf beginnen.
signal enter_requested
## Der Spieler will zurück zur Hauptszene.
signal back_requested

## Überschrift, Einleitung und Knöpfe.
@export var ui_config: DungeonUiConfig

var _selected_dungeon: DungeonDef = null

@onready var _panel: TitledPanel = %Panel
@onready var _dungeon_heading_label: Label = %DungeonHeadingLabel
@onready var _dungeon_list: VBoxContainer = %DungeonList
@onready var _modifiers_label: Label = %ModifiersLabel
@onready var _tier_label: Label = %TierLabel
@onready var _tier_minus_button: Button = %TierMinusButton
@onready var _tier_spin_box: SpinBox = %TierSpinBox
@onready var _tier_plus_button: Button = %TierPlusButton
@onready var _tier_hint_label: Label = %TierHintLabel
@onready var _player_power_label: Label = %PlayerPowerLabel
@onready var _recommended_power_label: Label = %RecommendedPowerLabel
@onready var _rating_label: Label = %RatingLabel
@onready var _intro_label: Label = %IntroLabel
@onready var _ability_heading_label: Label = %AbilityHeadingLabel
@onready var _ability_name_label: Label = %AbilityNameLabel
@onready var _ability_description_label: Label = %AbilityDescriptionLabel
@onready var _enter_button: Button = %EnterButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_panel.title = ui_config.start_title
	_intro_label.text = build_intro_text()
	_ability_heading_label.text = ui_config.start_ability_heading
	_enter_button.text = ui_config.enter_button
	_back_button.text = ui_config.start_back_button
	_dungeon_heading_label.text = ui_config.dungeon_heading
	_tier_label.text = ui_config.tier_label
	_tier_minus_button.text = ui_config.tier_minus_button
	_tier_plus_button.text = ui_config.tier_plus_button
	_tier_minus_button.pressed.connect(_change_tier.bind(-1))
	_tier_plus_button.pressed.connect(_change_tier.bind(1))
	_tier_spin_box.value_changed.connect(_on_tier_changed)
	_enter_button.pressed.connect(enter_requested.emit)
	_back_button.pressed.connect(back_requested.emit)


## Die Einleitung mit den Tasten zum Bewegen und zur Pause aus der InputMap.
func build_intro_text() -> String:
	var move_actions: Array[StringName] = [&"move_up", &"move_left", &"move_down", &"move_right"]
	var keys: Dictionary[String, String] = {
		"move": InputActionText.get_keys_text(move_actions),
		"pause": InputActionText.get_key_text(&"ui_cancel"),
	}
	return ui_config.start_intro_format.format(keys)


## Die Fähigkeit, mit der der Lauf beginnt (Name und Beschreibung aus ihrer Config).
func show_ability(ability: AbilityDef) -> void:
	_ability_name_label.text = ability.display_name
	_ability_description_label.text = ability.description


## Zeigt die Dungeons als Karten (PRD_Dungeon_Skalierung 14.1): Name, Beschreibung und die höchste
## geschaffte Stufe, bei einem gesperrten Dungeon statt dessen, was fehlt. Ein gesperrter Dungeon
## ist abgeblendet und nicht wählbar; der Hinweis steht im Text, nicht nur in der Farbe.
## `selected` ist der gewählte Dungeon.
func show_dungeons(choices: Array[DungeonChoice], selected: DungeonDef) -> void:
	_selected_dungeon = selected
	for card in _dungeon_list.get_children():
		_dungeon_list.remove_child(card)
		card.free()
	var card_group := ButtonGroup.new()
	for choice in choices:
		var card := Button.new()
		card.toggle_mode = true
		card.button_group = card_group
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.disabled = not choice.is_unlocked
		card.text = _build_card_text(choice)
		card.button_pressed = choice.dungeon == selected
		card.pressed.connect(_on_card_pressed.bind(choice.dungeon))
		_dungeon_list.add_child(card)


## Die Stufenwahl: von `min_tier` bis `max_tier` (die höchste wählbare), `tier` ist gewählt. Die
## Stufe zu setzen löst `selection_changed` nicht aus.
func show_tier_range(min_tier: int, max_tier: int, tier: int) -> void:
	_tier_spin_box.set_block_signals(true)
	_tier_spin_box.min_value = min_tier
	_tier_spin_box.max_value = max_tier
	_tier_spin_box.value = tier
	_tier_spin_box.set_block_signals(false)
	_tier_minus_button.disabled = tier <= min_tier
	_tier_plus_button.disabled = tier >= max_tier
	var shows_limit := max_tier < DungeonProgress.UNLIMITED_TIER
	_tier_hint_label.visible = shows_limit
	_tier_hint_label.text = ui_config.tier_unlocked_format.format({"tier": str(max_tier)})


## Die Modifikatoren der gewählten Stufe mit ihrer Erklärung (PRD_Dungeon_Skalierung 14.2); ohne
## Modifikatoren ist die Zeile weg.
func show_modifiers(active: Array[DungeonModifierDef]) -> void:
	_modifiers_label.visible = not active.is_empty()
	var lines: Array[String] = [ui_config.modifiers_heading]
	for modifier in active:
		lines.append(
			ui_config.modifier_entry_format.format(
				{"label": modifier.label, "description": modifier.description}
			)
		)
	_modifiers_label.text = "\n".join(lines)


## Die Stärke des Charakters, die empfohlene und die Bewertung: als Wort und in der Farbe.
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


## Die gewählte Stufe.
func get_selected_tier() -> int:
	return roundi(_tier_spin_box.value)


## Die Karten der Dungeons (zum Prüfen und Fokussieren).
func get_dungeon_cards() -> Array[Button]:
	var cards: Array[Button] = []
	for card in _dungeon_list.get_children():
		cards.append(card as Button)
	return cards


## Der Text der Bewertung, wie er gerade zu sehen ist.
func get_rating_text() -> String:
	return _rating_label.text


func _build_card_text(choice: DungeonChoice) -> String:
	var lines: Array[String] = [choice.dungeon.display_name]
	if not choice.dungeon.description.is_empty():
		lines.append(choice.dungeon.description)
	if not choice.is_unlocked:
		lines.append(
			ui_config.locked_format.format(
				{"dungeon": choice.required_dungeon_name, "tier": str(choice.required_tier)}
			)
		)
	elif choice.highest_cleared_tier > 0:
		lines.append(
			ui_config.highest_tier_format.format({"tier": str(choice.highest_cleared_tier)})
		)
	else:
		lines.append(ui_config.no_progress_text)
	if not choice.modifier_labels.is_empty():
		lines.append(
			ui_config.modifiers_card_format.format({"labels": ", ".join(choice.modifier_labels)})
		)
	return "\n".join(lines)


func _on_card_pressed(dungeon: DungeonDef) -> void:
	_selected_dungeon = dungeon
	selection_changed.emit(dungeon, get_selected_tier())


func _change_tier(step: int) -> void:
	_tier_spin_box.value = clampf(
		_tier_spin_box.value + step, _tier_spin_box.min_value, _tier_spin_box.max_value
	)


func _on_tier_changed(_new_value: float) -> void:
	selection_changed.emit(_get_selected_dungeon(), get_selected_tier())


func _get_selected_dungeon() -> DungeonDef:
	return _selected_dungeon


## Zeigt den Bildschirm; der Fokus liegt auf "Dungeon betreten", damit Enter den Lauf beginnt.
func open() -> void:
	visible = true
	_enter_button.grab_focus()


func close() -> void:
	visible = false
