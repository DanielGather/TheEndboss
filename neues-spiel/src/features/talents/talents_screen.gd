class_name TalentsScreen
extends VBoxContainer
## Der Talente-Screen (PRD Feuerball-Talentbaum 8.2, eigener Eintrag der Navigation): links die
## Zauber-Leiste (PRD Talentbäume der Zauber 8: je Fertigkeits-Rune ein Eintrag mit Kills und
## nächstem Rang, unbekannte verdeckt), rechts der Baum des gewählten Zaubers als Glyphe, darüber
## Kills und Weg zum nächsten Rang, daneben der Detailbereich des angeklickten Knotens. Ein Zauber
## ohne Baum zeigt dort seine Kills und dass seine Talente folgen; der Infokasten trägt die
## Akzentfarbe des Zaubers als Rahmen (Regel 14). Linksklick wählt aus, Rechtsklick wählt ab; erst
## "Talente bestätigen" übernimmt alles zusammen. Name, Beschreibung und Werte zeigt der
## Detailbereich.
##
## PRD GUI-Untermenüs P3: Der Infokasten steht oben neben dem Baum und zeigt immer den Fortschritt
## und die Umskill-Regel, darunter das angeklickte Talent oder eine kleine Zeile zur Bedienung. Der
## gesperrte Bestätigen-Knopf nennt seinen Grund, die Kosten stehen daneben. Die Dev-Knöpfe liegen
## in einer eingeklappten Debug-Zeile.
##
## Ein Panel (Beschluss 35): `refresh()` liest den `GameState`, einmal in `_ready()` und bei
## `load_state_changed`,
## `mastery_changed` und `gold_changed`. Zustand der Oberfläche sind nur die gezeigte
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
## Die ausgewählten, noch nicht bestätigten Talente; `null` = wie gespeichert.
var _draft: AbilityMasteryProgress = null
var _message: String = ""
## Ist `_message` ein Fehler (rot) oder ein Hinweis (Akzentfarbe)?
var _is_message_error: bool = true
## Die laufende Vorschau einer Form über der Beschreibung (PRD Talentbäume der Zauber 8).
var _form_preview: TalentFormPreview = null

@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _content: HBoxContainer = %Content
@onready var _ability_list: VBoxContainer = %AbilityList
@onready var _backdrop: ColorRect = %Backdrop
@onready var _tree_title_label: Label = %TreeTitleLabel
@onready var _kills_label: Label = %KillsLabel
@onready var _next_rank_bar: ProgressBar = %NextRankBar
@onready var _next_rank_label: Label = %NextRankLabel
@onready var _glyph: MasteryGlyph = %Glyph
@onready var _progress_heading_label: Label = %ProgressHeadingLabel
@onready var _detail_separator: HSeparator = %DetailSeparator
@onready var _detail_title_label: Label = %DetailTitleLabel
@onready var _detail_description_label: Label = %DetailDescriptionLabel
@onready var _detail_strength_label: Label = %DetailStrengthLabel
@onready var _detail_status_label: Label = %DetailStatusLabel
@onready var _detail_element_label: Label = %DetailElementLabel
@onready var _pick_hint_label: Label = %PickHintLabel
@onready var _cost_label: Label = %CostLabel
@onready var _confirm_button: Button = %ConfirmButton
@onready var _message_label: Label = %MessageLabel
@onready var _respec_hint_label: Label = %RespecHintLabel
@onready var _debug_box: VBoxContainer = %DebugBox
@onready var _dev_toggle: Button = %DevToggle
@onready var _dev_row: HBoxContainer = %DevRow
@onready var _detail_panel: PanelContainer = %DetailPanel
@onready var _detail_style: StyleBoxFlat = (
	(_detail_panel.get_theme_stylebox(&"panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
)


func _ready() -> void:
	_not_loaded_label.text = ui_config.not_loaded_text
	_progress_heading_label.text = ui_config.progress_heading.to_upper()
	_pick_hint_label.text = ui_config.pick_hint_text
	_glyph.node_selected.connect(select_node)
	_glyph.node_deselected.connect(deselect_node)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.mastery_changed.connect(_discard_draft)
	GameState.gold_changed.connect(refresh)
	# Runen und Stab bestimmen, ob eine Wechsel-Rune den Zauber umwandelt (Hinweis an Brand und Co.).
	GameState.meta_progression_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	_detail_panel.add_theme_stylebox_override(&"panel", _detail_style)
	_ability_list.custom_minimum_size.x = ui_config.spell_list_width_px
	# Ohne Baum bleibt sein Platz frei: Der Infokasten springt beim Wechsel nicht.
	(_glyph.get_parent() as Control).custom_minimum_size.x = ui_config.glyph_min_size.x
	_build_dev_row()
	_build_form_preview()
	refresh()


## Liest den `GameState` und zeigt Kopfzeile, Glyphe und Detailbereich der gewählten Fähigkeit.
func refresh() -> void:
	var is_loaded := GameState.has_game() and GameState.game_content != null
	_not_loaded_label.visible = not is_loaded
	_content.visible = is_loaded
	if not is_loaded:
		return

	var entries := TalentSpellEntry.list_all(GameState.save_data, GameState.game_content)
	_choose_default_spell(entries)
	_show_spell_list(entries)
	var tree := _get_tree()
	_set_tree_parts_visible(tree != null)
	var entry := _find_entry(entries, _ability_id)
	if entry != null:
		_detail_style.border_color = entry.accent_color
	if tree == null:
		_show_pending_tree(entry)
		return

	var saved := GameState.get_mastery_progress(tree.ability_id)
	var draft := _get_draft()
	_show_header(tree, saved)
	_glyph.converted_element = TalentElementHint.get_converted_element()
	_glyph.elements = GameState.game_content.element_config
	_glyph.show_tree(tree, draft, saved, ui_config, _selected)
	_show_detail(tree, draft, saved)
	_show_confirm(tree, draft, saved)


## Wählt den Knoten (Rang, Option) aus, wenn der Weg zu ihm führt, und zeigt ihn im Detailbereich
## (ein Linksklick in der Glyphe).
func select_node(rank_index: int, option_index: int) -> void:
	if _get_tree() == null:
		return
	var check := MasteryCalc.check_choice(_get_draft(), _get_tree(), rank_index, option_index)
	if check.is_ok:
		_change_draft(rank_index, option_index)
	_show_node(rank_index, option_index)


## Wählt den Knoten ab, wenn er ausgewählt ist, und zeigt ihn (ein Rechtsklick in der Glyphe).
func deselect_node(rank_index: int, option_index: int) -> void:
	if _get_tree() == null:
		return
	if _get_draft().get_chosen_option_index(rank_index) == option_index:
		_change_draft(rank_index, AbilityMasteryProgress.NOT_CHOSEN)
	_show_node(rank_index, option_index)


func _change_draft(rank_index: int, option_index: int) -> void:
	if _get_tree().ranks[rank_index].is_auto_chosen():
		return
	var saved := GameState.get_mastery_progress(_ability_id)
	_draft = MasteryCalc.with_draft_choice(
		saved, _get_draft(), _get_tree(), rank_index, option_index
	)


func _show_node(rank_index: int, option_index: int) -> void:
	_selected = Vector2i(rank_index, option_index)
	_message = ""
	refresh()


func _get_draft() -> AbilityMasteryProgress:
	return _draft if _draft != null else GameState.get_mastery_progress(_ability_id)


## Der gespeicherte Stand hat sich geändert: Die Auswahl beginnt neu.
func _discard_draft() -> void:
	_draft = null
	refresh()


func _show_header(tree: AbilityMasteryTreeDef, progress: AbilityMasteryProgress) -> void:
	_respec_hint_label.text = ui_config.respec_hint_text.format(
		{"gold": _format_gold(GameState.game_content.mastery.respec_gold_cost)}
	)
	_backdrop.material = tree.glyph_layout.background_material
	_backdrop.visible = _backdrop.material != null
	_tree_title_label.text = ui_config.tree_title_format.format({"name": tree.display_name})
	_kills_label.text = _kills_text(progress.total_kills)
	_next_rank_bar.value = MasteryCalc.get_fraction_to_next_rank(progress, tree)
	var remaining := MasteryCalc.kills_to_next_rank(progress, tree)
	if remaining <= 0:
		_next_rank_label.text = ui_config.all_ranks_text
		return
	_next_rank_label.text = (
		CountText
		. pick(remaining, ui_config.next_rank_one_format, ui_config.next_rank_format)
		. format(
			{
				"remaining": GermanNumberFormat.format_whole_number(remaining),
				"rank": MasteryCalc.ranks_unlocked(progress, tree) + 1,
			}
		)
	)


func _show_detail(
	tree: AbilityMasteryTreeDef, progress: AbilityMasteryProgress, saved: AbilityMasteryProgress
) -> void:
	var has_selection := _selected.x >= 0 and _selected.x < tree.ranks.size()
	_pick_hint_label.visible = not has_selection
	_detail_separator.visible = has_selection
	_detail_title_label.visible = has_selection
	_detail_description_label.visible = has_selection
	_detail_strength_label.visible = has_selection
	_detail_status_label.visible = has_selection
	_detail_element_label.visible = false
	_message_label.text = _message
	_message_label.visible = not _message.is_empty()
	_message_label.theme_type_variation = &"DangerLabel" if _is_message_error else &"AccentLabel"
	if not has_selection:
		_show_form_preview(null, tree.ability_id)
		return

	var rank := tree.ranks[_selected.x]
	var node := rank.options[_selected.y]
	var state := MasteryCalc.get_node_state(progress, tree, _selected.x, _selected.y)
	_detail_title_label.text = (
		"%s · %s"
		% [ui_config.rank_label_format.format({"rank": _selected.x + 1}), node.display_name]
	)
	_detail_description_label.text = node.description
	_show_form_preview(node, tree.ability_id)
	_detail_strength_label.text = _describe_effects(node)
	# Ein Knoten ohne Werte (die Meisterkarte) lässt keine leere Zeile stehen.
	_detail_strength_label.visible = not _detail_strength_label.text.is_empty()
	_detail_element_label.text = TalentElementHint.describe_other_start_spell(
		tree.ability_id, ui_config
	)
	if _detail_element_label.text.is_empty():
		_detail_element_label.text = TalentElementHint.describe(
			node, _glyph.converted_element, _glyph.elements, ui_config
		)
	_detail_element_label.visible = not _detail_element_label.text.is_empty()
	match state:
		MasteryCalc.NodeState.LOCKED, MasteryCalc.NodeState.UNREACHABLE:
			_detail_status_label.text = MasteryGlyph.describe_lock(
				tree, _selected.x, _selected.y, state, ui_config
			)
		MasteryCalc.NodeState.CHOSEN:
			var is_pending := MasteryCalc.is_rank_changed(saved, progress, _selected.x)
			_detail_status_label.text = (
				ui_config.pending_text if is_pending else ui_config.chosen_text
			)
		_:
			_detail_status_label.text = ui_config.pick_hint_text


## Der Knopf zum Bestätigen, daneben die Kosten aller Änderungen; ohne Änderung oder ohne genug Gold
## gesperrt, dann steht der Grund im Knopf.
func _show_confirm(
	tree: AbilityMasteryTreeDef, draft: AbilityMasteryProgress, saved: AbilityMasteryProgress
) -> void:
	var has_changes := MasteryCalc.has_changes(saved, draft, tree)
	var cost := MasteryCalc.get_draft_cost(
		saved, draft, tree, GameState.game_content.mastery.respec_gold_cost
	)
	var gold_amount := GameState.get_gold_amount()
	_confirm_button.disabled = not has_changes or gold_amount < cost
	_confirm_button.text = ui_config.confirm_button_text
	if not has_changes:
		_confirm_button.text = ui_config.no_changes_text
	elif gold_amount < cost:
		_confirm_button.text = ui_config.missing_gold_format.format(
			{"gold": _format_gold(cost - gold_amount)}
		)
	_cost_label.visible = has_changes and cost > 0
	_cost_label.text = ui_config.cost_format.format(
		{"cost": _format_gold(cost), "gold": _format_gold(gold_amount)}
	)


func _format_gold(gold_amount: int) -> String:
	return GermanNumberFormat.format_whole_number(gold_amount)


func _describe_effects(node: MasteryNodeDef) -> String:
	var parts: PackedStringArray = []
	for effect in node.effects:
		parts.append(effect.describe_strength(dungeon_ui_config.strength_texts))
	return " · ".join(parts)


## Ohne gewählten (oder mit einem verdeckten) Zauber: der erste bekannte mit Baum, sonst der erste
## bekannte.
func _choose_default_spell(entries: Array[TalentSpellEntry]) -> void:
	var current := _find_entry(entries, _ability_id)
	if current != null and current.is_known:
		return
	var fallback: TalentSpellEntry = null
	for entry in entries:
		if entry.is_known and entry.has_tree():
			_ability_id = entry.ability_id
			return
		if entry.is_known and fallback == null:
			fallback = entry
	if fallback != null:
		_ability_id = fallback.ability_id


## Die Zauber-Leiste: einmal gebaut (je Fertigkeits-Rune ein Eintrag), bei jedem `refresh()`
## neu beschriftet.
func _show_spell_list(entries: Array[TalentSpellEntry]) -> void:
	var buttons := _get_spell_buttons()
	if buttons.size() != entries.size():
		buttons = _build_spell_list(entries.size())
	for index in entries.size():
		buttons[index].show_entry(entries[index], entries[index].ability_id == _ability_id)


func _build_spell_list(count: int) -> Array[TalentSpellButton]:
	for old_child in _ability_list.get_children():
		_ability_list.remove_child(old_child)
		old_child.queue_free()
	var heading := Label.new()
	heading.text = ui_config.spell_list_heading.to_upper()
	heading.theme_type_variation = &"SectionHeadingLabel"
	_ability_list.add_child(heading)
	var group := ButtonGroup.new()
	var buttons: Array[TalentSpellButton] = []
	for index in count:
		var button := TalentSpellButton.new()
		button.setup(ui_config)
		button.button_group = group
		button.pressed.connect(func() -> void: _show_ability(button.ability_id))
		_ability_list.add_child(button)
		buttons.append(button)
	return buttons


func _get_spell_buttons() -> Array[TalentSpellButton]:
	var buttons: Array[TalentSpellButton] = []
	for child in _ability_list.get_children():
		if child is TalentSpellButton:
			buttons.append(child as TalentSpellButton)
	return buttons


func _find_entry(entries: Array[TalentSpellEntry], ability_id: StringName) -> TalentSpellEntry:
	for entry in entries:
		if entry.ability_id == ability_id:
			return entry
	return null


## Baum, Balken, Umskill-Regel und Bestätigen gibt es nur bei einem Zauber mit Baum.
func _set_tree_parts_visible(has_tree: bool) -> void:
	_glyph.visible = has_tree
	_next_rank_bar.visible = has_tree
	_respec_hint_label.visible = has_tree
	(_confirm_button.get_parent() as Control).visible = has_tree


## Ein Zauber ohne Baum: Überschrift, Kills und dass seine Talente folgen.
func _show_pending_tree(entry: TalentSpellEntry) -> void:
	_backdrop.visible = false
	_show_form_preview(null, &"")
	for label: Control in [
		_pick_hint_label,
		_detail_separator,
		_detail_title_label,
		_detail_description_label,
		_detail_strength_label,
		_detail_status_label,
		_detail_element_label,
		_message_label,
	]:
		label.visible = false
	if entry == null:
		return
	_tree_title_label.text = ui_config.tree_title_format.format({"name": entry.display_name})
	_kills_label.text = _kills_text(entry.progress.total_kills)
	_next_rank_label.text = ui_config.pending_tree_format.format({"name": entry.display_name})


## Die Kills der Fähigkeit in der Zeile über dem Fortschritt („1 Kill“, „1.234 Kills“).
func _kills_text(total_kills: int) -> String:
	var kills_format := CountText.pick(
		total_kills, ui_config.kills_one_format, ui_config.kills_format
	)
	return kills_format.format({"kills": GermanNumberFormat.format_whole_number(total_kills)})


## Die Vorschau der Formen steht im Infokasten über der Beschreibung des Talents (ohne Config
## keine).
func _build_form_preview() -> void:
	if ui_config.form_preview == null:
		return
	_form_preview = TalentFormPreview.new()
	_form_preview.setup(
		ui_config.form_preview,
		GameState.game_content.dungeon.abilities if GameState.game_content != null else null,
		GameState.game_content.element_config if GameState.game_content != null else null
	)
	_detail_description_label.add_sibling(_form_preview)
	_detail_description_label.get_parent().move_child(
		_form_preview, _detail_description_label.get_index()
	)


## Zeigt die Vorschau, wenn `node` eine Form ist; sonst (auch `null`) ist sie weg.
func _show_form_preview(node: MasteryNodeDef, ability_id: StringName) -> void:
	if _form_preview != null:
		_form_preview.show_node(node, ability_id, _detail_style.border_color)


## Dev-Werkzeuge (nur im Debug-Build, PRD 9): Kills gutschreiben, alle Ränge freischalten, den
## Fortschritt der gezeigten Fähigkeit zurücksetzen.
func _build_dev_row() -> void:
	_debug_box.visible = is_debug_build
	_dev_row.visible = false
	if not is_debug_build:
		return
	_dev_toggle.text = ui_config.dev_toggle_text
	_dev_toggle.toggled.connect(func(is_open: bool) -> void: _dev_row.visible = is_open)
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
	# Ein Klick auf den gezeigten Zauber verwirft die Auswahl nicht.
	if ability_id == _ability_id:
		return
	_ability_id = ability_id
	_selected = Vector2i(-1, -1)
	_draft = null
	_message = ""
	refresh()


func _get_tree() -> AbilityMasteryTreeDef:
	if GameState.game_content == null:
		return null
	return GameState.game_content.mastery.get_tree(_ability_id)


## Übernimmt die ausgewählten Talente. Bringt das eine Meisterkarte in den Level-up-Pool, sagt ein
## kurzer Hinweis welche.
func _on_confirm_pressed() -> void:
	if _get_tree() == null:
		return
	var cards_before := _master_card_labels()
	var saved := GameState.get_mastery_progress(_ability_id)
	var draft := _get_draft()
	var cost := MasteryCalc.get_draft_cost(
		saved, draft, _get_tree(), GameState.game_content.mastery.respec_gold_cost
	)
	var outcome := GameState.confirm_mastery_choices(_ability_id, draft.chosen_option_indices)
	_is_message_error = not outcome.is_ok
	_message = outcome.message if not outcome.is_ok else ""
	if outcome.is_ok:
		if cost > 0:
			AudioService.play(SoundEvent.Id.GOLD_SPENT)
		var new_cards: PackedStringArray = []
		for card_label in _master_card_labels():
			if not cards_before.has(card_label):
				new_cards.append(card_label)
		if not new_cards.is_empty():
			_message = ui_config.master_card_format.format({"cards": ", ".join(new_cards)})
	refresh()
	if outcome.is_ok:
		_flash_changed_nodes(saved, draft)


## Die neu bestätigten Knoten leuchten kurz auf (PRD UI-Überarbeitung 5.5).
func _flash_changed_nodes(saved: AbilityMasteryProgress, draft: AbilityMasteryProgress) -> void:
	for button in _glyph.get_buttons():
		var is_new := MasteryCalc.is_rank_changed(saved, draft, button.rank_index)
		if is_new and button.state == MasteryCalc.NodeState.CHOSEN:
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
