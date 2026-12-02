class_name DungeonBar
extends PanelContainer
## Die linke Spalte des Dungeon-Detailfensters (PRD UI-Überarbeitung, Etappe 7; vorher eine Leiste
## je Dungeon): Fortschritt, Beschreibung, die Stufenwahl mit Pfeilen (Wunsch von Daniel vom
## 21.11.2026: ◀ eine Stufe leichter, ▶ eine schwerer, ▶ erst, wenn die gewählte Stufe geschafft
## ist), wählbare und aktive Modifikatoren, Stärke gegen Empfehlung mit Bewertung und Balken, die
## Vorbereitung (Verbrauchsgüter, Relikte) und "Dungeon betreten". Ein Baustein ohne eigene Regeln:
## Das Panel (`DungeonPanel`) entscheidet, was gezeigt wird; die Spalte zeigt es und meldet die
## Wünsche (Stufe gewählt, Modifikator geschaltet, betreten).
##
## PRD GUI-Untermenüs P8: drei Gruppen. Der Kopf (Bild, Bilanz, Beschreibung) und die Aktion
## (Sperrhinweis, gewählte Stufe, "Dungeon betreten") stehen fest; dazwischen scrollt die Gruppe
## Stufe und die einklappbare Vorbereitung, damit "Dungeon betreten" bei jeder UI-Größe ohne
## Scrollen sichtbar bleibt. Pfeil links/rechts wechselt die Stufe, solange "Dungeon betreten"
## oder ein Stufenpfeil den Fokus hat.

## Der Spieler hat eine Stufe dieses Dungeons gewählt.
signal tier_selected(dungeon: DungeonDef, tier: int)
## Der Spieler hat einen wählbaren Modifikator zu- oder abgeschaltet.
signal modifier_toggled(dungeon: DungeonDef, modifier_id: String, is_on: bool)
## Der Spieler will diesen Dungeon auf der gewählten Stufe betreten.
signal enter_requested(dungeon: DungeonDef, tier: int)

## Texte, Farben der Bewertung und Maße der Pfeile.
@export var ui_config: DungeonUiConfig

var _dungeon: DungeonDef = null
var _selected_tier: int = 0
var _min_tier: int = 1
var _highest_unlocked_tier: int = 1
var _max_tier: int = 0

@onready var _portrait: PortraitView = %Portrait
@onready var _status_label: Label = %StatusLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _tier_heading: Label = %TierHeading
@onready var _tier_down_button: Button = %TierDownButton
@onready var _tier_label: Label = %TierLabel
@onready var _tier_up_button: Button = %TierUpButton
@onready var _modifier_choice: HFlowContainer = %ModifierChoice
@onready var _modifier_choice_title: Label = %ModifierChoiceTitle
@onready var _modifiers_label: Label = %ModifiersLabel
@onready var _player_power_label: Label = %PlayerPowerLabel
@onready var _recommended_power_label: Label = %RecommendedPowerLabel
@onready var _rating_label: Label = %RatingLabel
@onready var _power_bar: ProgressBar = %PowerBar
@onready var _preparation: ConsumablePreparation = %Preparation
@onready var _selected_label: Label = %SelectedLabel
@onready var _start_block_label: Label = %StartBlockLabel
@onready var _enter_button: Button = %EnterButton


func _ready() -> void:
	_enter_button.text = ui_config.enter_button
	_enter_button.pressed.connect(_on_enter_pressed)
	for arrow: Button in [_tier_down_button, _tier_up_button]:
		arrow.custom_minimum_size = Vector2.ONE * ui_config.tier_button_min_size_px
	_tier_down_button.pressed.connect(_step_tier.bind(-1))
	_tier_up_button.pressed.connect(_step_tier.bind(1))
	_tier_heading.text = ui_config.tier_group_heading
	_portrait.custom_minimum_size = Vector2.ONE * ui_config.detail_portrait_size_px
	for key_target: Button in [_enter_button, _tier_down_button, _tier_up_button]:
		key_target.gui_input.connect(_on_tier_key.bind(key_target))


## Zeigt den Dungeon: Bild, Fortschritt (oder was zur Freischaltung fehlt) und Beschreibung. Ein
## gesperrter lässt sich nicht betreten.
func show_choice(choice: DungeonChoice) -> void:
	_dungeon = choice.dungeon
	var sprite := choice.dungeon.portrait_sprite
	_portrait.show_portrait(
		sprite.walk if sprite != null else null,
		sprite.frame_size if sprite != null else 0,
		choice.dungeon.portrait_scale * ui_config.detail_portrait_zoom,
		choice.dungeon.accent_color,
		ui_config.tile_glow_alpha,
		sprite != null and sprite.smooth_filter
	)
	_description_label.text = choice.dungeon.description
	_description_label.visible = not choice.dungeon.description.is_empty()
	_enter_button.disabled = not choice.is_unlocked
	_status_label.text = describe_status(choice, ui_config)


## Die Stufenwahl: `selected_tier` zwischen den Pfeilen; ◀ bis `min_tier`, ▶ bis
## `highest_unlocked_tier` (die nächste nach der höchsten geschafften) und nie über `max_tier`
## (0 = unbegrenzt). Das Zeigen löst kein Signal aus.
func show_tiers(
	min_tier: int, highest_unlocked_tier: int, max_tier: int, selected_tier: int
) -> void:
	_min_tier = min_tier
	_highest_unlocked_tier = highest_unlocked_tier
	_max_tier = max_tier
	_selected_tier = selected_tier
	_show_selected_tier()


## Die Schalter unter den Stufen: je wählbarem Modifikator ein Knopf (an = zugeschaltet), mit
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


## Stärke des Charakters, empfohlene Stärke und Bewertung (Wort und Farbe), dazu der Balken
## Stärke gegen Empfehlung in der Farbe der Bewertung.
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
	var rating_color := ui_config.get_rating_color(assessment.rating)
	_rating_label.text = ui_config.rating_format.format(
		{"rating": ui_config.get_rating_text(assessment.rating)}
	)
	_rating_label.add_theme_color_override(&"font_color", rating_color)
	_power_bar.max_value = assessment.recommended_power
	_power_bar.value = assessment.player.power
	var fill := _power_bar.get_theme_stylebox(&"fill").duplicate() as StyleBoxFlat
	fill.bg_color = rating_color
	_power_bar.add_theme_stylebox_override(&"fill", fill)


## Sperrt den Start mit diesem Grund (z. B. kein Stab mit Fertigkeits-Rune im aktiven Raster): Der
## Knopf ist aus, der Grund steht darüber und im Tooltip. Leer = keine Sperre. Nach `show_choice`
## aufrufen.
func show_start_block(reason: String) -> void:
	_enter_button.tooltip_text = reason
	_start_block_label.text = reason
	_start_block_label.visible = not reason.is_empty()
	if reason.is_empty():
		return
	_enter_button.disabled = true


## Der Text zum Stand eines Dungeons: der Fortschritt oder, was zur Freischaltung fehlt (auch für
## die Kachel).
static func describe_status(choice: DungeonChoice, texts: DungeonUiConfig) -> String:
	if not choice.is_unlocked and not choice.locked_text.is_empty():
		return choice.locked_text
	if not choice.is_unlocked and not choice.required_boss_name.is_empty():
		return texts.locked_boss_format.format({"boss": choice.required_boss_name})
	if not choice.is_unlocked:
		return texts.locked_format.format(
			{"dungeon": choice.required_dungeon_name, "tier": str(choice.required_tier)}
		)
	if choice.highest_cleared_tier > 0:
		return texts.highest_tier_format.format({"tier": str(choice.highest_cleared_tier)})
	return texts.no_progress_text


## Die gewählte Stufe.
func get_selected_tier() -> int:
	return _selected_tier


func get_tier_down_button() -> Button:
	return _tier_down_button


func get_tier_up_button() -> Button:
	return _tier_up_button


## Der Knopf "Dungeon betreten" (zum Prüfen).
func get_enter_button() -> Button:
	return _enter_button


## Der Grund, aus dem der Start gesperrt ist (leer = frei).
func get_start_block_text() -> String:
	return _start_block_label.text if _start_block_label.visible else ""


## Das Bild im Kopf.
func get_portrait() -> PortraitView:
	return _portrait


## Die Vorbereitung: Verbrauchsgüter und aktive Relikte.
func get_preparation() -> ConsumablePreparation:
	return _preparation


## Der Fortschritt oder, was zur Freischaltung fehlt.
func get_status_text() -> String:
	return _status_label.text


## Der Text der Bewertung, wie er gerade zu sehen ist.
func get_rating_text() -> String:
	return _rating_label.text


## Die Schalter der wählbaren Modifikatoren (zum Prüfen), von links nach rechts.
func get_modifier_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child in _modifier_choice.get_children():
		if child is Button:
			buttons.append(child as Button)
	return buttons


## Die Zeile der Modifikatoren, wie sie gerade zu sehen ist.
func get_modifiers_text() -> String:
	return _modifiers_label.text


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


## Stufe zwischen den Pfeilen, gewählte Stufe mit Beute-Bonus und welche Pfeile gehen.
func _show_selected_tier() -> void:
	_tier_label.text = ui_config.tier_label_format.format({"tier": str(_selected_tier)})
	var can_go_down := _selected_tier > _min_tier
	_tier_down_button.disabled = not can_go_down
	_tier_down_button.tooltip_text = ui_config.tier_down_tooltip if can_go_down else ""
	var is_at_max := _max_tier > 0 and _selected_tier >= _max_tier
	_tier_up_button.disabled = is_at_max or _selected_tier >= _highest_unlocked_tier
	if is_at_max:
		_tier_up_button.tooltip_text = ui_config.tier_max_tooltip_format.format(
			{"tier": str(_selected_tier)}
		)
	elif _tier_up_button.disabled:
		_tier_up_button.tooltip_text = ui_config.tier_up_locked_tooltip_format.format(
			{"tier": str(_selected_tier), "next": str(_selected_tier + 1)}
		)
	else:
		_tier_up_button.tooltip_text = ui_config.tier_up_tooltip
	_selected_label.text = ui_config.tier_selected_format.format({"tier": str(_selected_tier)})
	if _dungeon != null and DropChanceBoost.for_tier(_dungeon, _selected_tier).is_active():
		_selected_label.text += ui_config.tier_drop_bonus_text


func _step_tier(step: int) -> void:
	_selected_tier += step
	_show_selected_tier()
	tier_selected.emit(_dungeon, _selected_tier)


## Pfeil links/rechts auf "Dungeon betreten" oder einem Stufenpfeil wechselt die Stufe, statt den
## Fokus zu verschieben; geht es nicht weiter, bleibt alles, wie es ist.
func _on_tier_key(event: InputEvent, key_target: Button) -> void:
	var step := 0
	if event.is_action_pressed(&"ui_left"):
		step = -1
	elif event.is_action_pressed(&"ui_right"):
		step = 1
	if step == 0:
		return
	key_target.accept_event()
	var arrow := _tier_up_button if step > 0 else _tier_down_button
	if not arrow.disabled:
		_step_tier(step)


func _on_modifier_toggled(is_on: bool, modifier_id: String) -> void:
	modifier_toggled.emit(_dungeon, modifier_id, is_on)


func _on_enter_pressed() -> void:
	enter_requested.emit(_dungeon, _selected_tier)
