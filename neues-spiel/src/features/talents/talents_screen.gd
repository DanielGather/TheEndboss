class_name TalentsScreen
extends VBoxContainer
## Der Talente-Screen (PRD Feuerball-Talentbaum 8.2, eigener Eintrag der Navigation): links die
## Fähigkeiten mit eigenem Baum (dazu ausgegraut, was noch kommt), rechts der Baum der gewählten
## Fähigkeit als Glyphe, darüber Kills und Weg zum nächsten Rang, darunter der Detailbereich des
## angeklickten Knotens mit "Wählen". Die Wahl ist nie nur über Hover zu sehen: Ein Klick zeigt
## Name, Beschreibung und Werte im Detailbereich.
##
## Ein Panel (Beschluss 35): `refresh()` liest den `GameState`, einmal in `_ready()` und bei
## `load_state_changed` und `mastery_changed`. Zustand der Oberfläche sind nur die gezeigte
## Fähigkeit, der angeklickte Knoten und die letzte Meldung. Während eines Laufs oder Kampfs ist der
## Screen nicht da (beide sind Vollbild): Umwählen geht nur außerhalb.

## Texte und Optik des Screens.
@export var ui_config: MasteryUiConfig
## Die Texte der Effektstärken ("+10 % Schaden"), dieselben wie auf den Level-up-Karten.
@export var dungeon_ui_config: DungeonUiConfig

## Ist das ein Debug-Build? Nur dann gibt es die Dev-Knöpfe (Regel 10). Ein Test setzt es vor dem
## Einhängen.
var is_debug_build: bool = OS.is_debug_build()

var _ability_id: StringName = &""
var _selected: Vector2i = Vector2i(-1, -1)
var _message: String = ""
## Ist `_message` ein Fehler (rot) oder ein Hinweis (Akzentfarbe)?
var _is_message_error: bool = true

@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _content: HBoxContainer = %Content
@onready var _ability_list: VBoxContainer = %AbilityList
@onready var _tree_title_label: Label = %TreeTitleLabel
@onready var _kills_label: Label = %KillsLabel
@onready var _next_rank_bar: ProgressBar = %NextRankBar
@onready var _next_rank_label: Label = %NextRankLabel
@onready var _glyph: MasteryGlyph = %Glyph
@onready var _detail_title_label: Label = %DetailTitleLabel
@onready var _detail_description_label: Label = %DetailDescriptionLabel
@onready var _detail_strength_label: Label = %DetailStrengthLabel
@onready var _detail_status_label: Label = %DetailStatusLabel
@onready var _choose_button: Button = %ChooseButton
@onready var _message_label: Label = %MessageLabel
@onready var _respec_hint_label: Label = %RespecHintLabel
@onready var _dev_row: HBoxContainer = %DevRow


func _ready() -> void:
	_not_loaded_label.text = ui_config.not_loaded_text
	_choose_button.text = ui_config.choose_button_text
	_respec_hint_label.text = ui_config.respec_hint_text
	_glyph.node_selected.connect(select_node)
	_choose_button.pressed.connect(_on_choose_pressed)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.mastery_changed.connect(refresh)
	_build_ability_list()
	_build_dev_row()
	refresh()


## Liest den `GameState` und zeigt Kopfzeile, Glyphe und Detailbereich der gewählten Fähigkeit.
func refresh() -> void:
	var tree := _get_tree()
	var has_tree := GameState.has_game() and tree != null
	_not_loaded_label.visible = not has_tree
	_content.visible = has_tree
	if not has_tree:
		return

	var progress := GameState.get_mastery_progress(tree.ability_id)
	_show_header(tree, progress)
	_glyph.show_tree(tree, progress, ui_config, _selected)
	_show_detail(tree, progress)


## Zeigt den Knoten (Rang, Option) im Detailbereich (ein Klick in der Glyphe).
func select_node(rank_index: int, option_index: int) -> void:
	_selected = Vector2i(rank_index, option_index)
	_message = ""
	refresh()


func _show_header(tree: AbilityMasteryTreeDef, progress: AbilityMasteryProgress) -> void:
	_tree_title_label.text = ui_config.tree_title_format.format({"name": tree.display_name})
	_kills_label.text = ui_config.kills_format.format(
		{"kills": GermanNumberFormat.format_whole_number(progress.total_kills)}
	)
	_next_rank_bar.value = MasteryCalc.get_fraction_to_next_rank(progress, tree)
	var remaining := MasteryCalc.kills_to_next_rank(progress, tree)
	if remaining <= 0:
		_next_rank_label.text = ui_config.all_ranks_text
		return
	_next_rank_label.text = (
		ui_config
		. next_rank_format
		. format(
			{
				"remaining": GermanNumberFormat.format_whole_number(remaining),
				"rank": MasteryCalc.ranks_unlocked(progress, tree) + 1,
			}
		)
	)


func _show_detail(tree: AbilityMasteryTreeDef, progress: AbilityMasteryProgress) -> void:
	var has_selection := _selected.x >= 0 and _selected.x < tree.ranks.size()
	_detail_description_label.visible = has_selection
	_detail_strength_label.visible = has_selection
	_detail_status_label.visible = has_selection
	_choose_button.visible = false
	_message_label.text = _message
	_message_label.visible = not _message.is_empty()
	_message_label.theme_type_variation = &"DangerLabel" if _is_message_error else &"AccentLabel"
	if not has_selection:
		_detail_title_label.text = ui_config.pick_hint_text
		return

	var rank := tree.ranks[_selected.x]
	var node := rank.options[_selected.y]
	var state := MasteryCalc.get_node_state(progress, tree, _selected.x, _selected.y)
	_detail_title_label.text = (
		"%s · %s"
		% [ui_config.rank_label_format.format({"rank": _selected.x + 1}), node.display_name]
	)
	_detail_description_label.text = node.description
	_detail_strength_label.text = _describe_effects(node)
	# Ein Knoten ohne Werte (die Meisterkarte) lässt keine leere Zeile stehen.
	_detail_strength_label.visible = not _detail_strength_label.text.is_empty()
	match state:
		MasteryCalc.NodeState.LOCKED:
			_detail_status_label.text = ui_config.locked_format.format(
				{"kills": GermanNumberFormat.format_whole_number(rank.required_kills)}
			)
		MasteryCalc.NodeState.CHOSEN:
			_detail_status_label.text = ui_config.chosen_text
		_:
			_detail_status_label.visible = false
			_choose_button.visible = true


func _describe_effects(node: MasteryNodeDef) -> String:
	var parts: PackedStringArray = []
	for effect in node.effects:
		parts.append(effect.describe_strength(dungeon_ui_config.strength_texts))
	return " · ".join(parts)


## Die Fähigkeiten mit Baum als Umschalter, danach die noch fehlenden ausgegraut.
func _build_ability_list() -> void:
	var group := ButtonGroup.new()
	for tree in _get_trees():
		var button := Button.new()
		button.text = tree.display_name
		button.toggle_mode = true
		button.button_group = group
		button.theme_type_variation = &"SecondaryButton"
		button.pressed.connect(_show_ability.bind(tree.ability_id))
		_ability_list.add_child(button)
		if _ability_id.is_empty():
			_ability_id = tree.ability_id
			button.button_pressed = true
	for coming_name in ui_config.coming_soon_names:
		var button := Button.new()
		button.text = "%s · %s" % [coming_name, ui_config.coming_soon_text]
		button.disabled = true
		button.theme_type_variation = &"SecondaryButton"
		_ability_list.add_child(button)


## Dev-Werkzeuge (nur im Debug-Build, PRD 9): Kills gutschreiben, alle Ränge freischalten, den
## Fortschritt der gezeigten Fähigkeit zurücksetzen.
func _build_dev_row() -> void:
	_dev_row.visible = is_debug_build
	if not is_debug_build:
		return
	var step := ui_config.dev_kill_step
	_add_dev_button(
		ui_config.dev_add_kills_format.format({"kills": step}),
		func() -> void: GameState.debug_add_mastery_kills(_ability_id, step)
	)
	_add_dev_button(ui_config.dev_unlock_all_text, _unlock_all_ranks)
	_add_dev_button(
		ui_config.dev_reset_text, func() -> void: GameState.debug_reset_mastery(_ability_id)
	)


func _add_dev_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"SecondaryButton"
	button.pressed.connect(action)
	_dev_row.add_child(button)


## Schreibt so viele Kills gut, dass der letzte Rang frei ist.
func _unlock_all_ranks() -> void:
	var tree := _get_tree()
	if tree == null or tree.ranks.is_empty():
		return
	var missing := (
		tree.ranks[-1].required_kills - GameState.get_mastery_progress(_ability_id).total_kills
	)
	if missing > 0:
		GameState.debug_add_mastery_kills(_ability_id, missing)


func _show_ability(ability_id: StringName) -> void:
	_ability_id = ability_id
	_selected = Vector2i(-1, -1)
	_message = ""
	refresh()


func _get_trees() -> Array[AbilityMasteryTreeDef]:
	if GameState.game_content == null:
		return [] as Array[AbilityMasteryTreeDef]
	return GameState.game_content.mastery.trees


func _get_tree() -> AbilityMasteryTreeDef:
	if GameState.game_content == null:
		return null
	return GameState.game_content.mastery.get_tree(_ability_id)


## Wählt den gezeigten Knoten. Bringt die Wahl eine Meisterkarte in den Level-up-Pool (PRD 6:
## Umwählen auf Rang 4 wechselt die Karte), sagt ein kurzer Hinweis welche.
func _on_choose_pressed() -> void:
	var cards_before := _master_card_labels()
	var outcome := GameState.choose_mastery_option(_ability_id, _selected.x, _selected.y)
	_is_message_error = not outcome.is_ok
	_message = outcome.message if not outcome.is_ok else ""
	if outcome.is_ok:
		var new_cards: PackedStringArray = []
		for card_label in _master_card_labels():
			if not cards_before.has(card_label):
				new_cards.append(card_label)
		if not new_cards.is_empty():
			_message = ui_config.master_card_format.format({"cards": ", ".join(new_cards)})
	refresh()
	if outcome.is_ok:
		_flash_selected_node()


## Der gewählte Knoten leuchtet kurz auf (PRD UI-Überarbeitung 5.5).
func _flash_selected_node() -> void:
	for button in _glyph.get_buttons():
		if button.rank_index == _selected.x and button.option_index == _selected.y:
			UiMotion.flash(button)


## Die Namen der Meisterkarten, die die gewählten Talente gerade in den Level-up-Pool bringen.
func _master_card_labels() -> PackedStringArray:
	var labels: PackedStringArray = []
	for card in LevelUpChoices.find_master_cards(
		GameState.game_content.dungeon.abilities.upgrades, GameState.get_chosen_mastery_node_ids()
	):
		labels.append(card.label)
	return labels


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
