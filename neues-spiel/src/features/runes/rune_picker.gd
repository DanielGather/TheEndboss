class_name RunePicker
extends Control
## Das Fenster „Rune wählen“ (PRD GUI-Untermenüs P1): Ein Klick auf einen Runenplatz öffnet es. Es
## zeigt die Rune, die im Platz steckt (mit „Herausnehmen“), und nur die Runen im Lager, die in
## diesen Platz passen, mit Stufe, Anzahl und Wirkung, dahinter jede verderbte Rune als eigene Zeile
## (Einzelstück mit Zusatzbonus im Namen). Ein Klick auf eine Rune setzt sie ein oder
## tauscht sie in einem Schritt (`GameState.swap_rune`) und schließt das Fenster; geht es nicht,
## bleibt es offen und sagt, warum. Verschmelzen geht in der Zeile der Rune.
## Es liest den `GameState` und frischt bei jeder Änderung auf, solange es offen ist.

## Das Fenster wurde geschlossen.
signal closed

var _staff_instance_id: String = ""
var _slot_index: int = RuneSocketing.SKILL_SLOT
var _rows: Array[RuneListRow] = []
## Die Knöpfe „Verschmelzen“ (Item-ID der Rune -> Knopf); nur wo genug Runen da sind.
var _merge_buttons: Dictionary[String, Button] = {}

@onready var _modal: UiModal = %Modal
@onready var _current_box: VBoxContainer = %CurrentBox
@onready var _current_heading: Label = %CurrentHeading
@onready var _current_label: Label = %CurrentLabel
@onready var _remove_button: Button = %RemoveButton
@onready var _list_heading: Label = %ListHeading
@onready var _empty_list_label: Label = %EmptyListLabel
@onready var _rune_list: VBoxContainer = %RuneList
@onready var _feedback_label: Label = %FeedbackLabel


func _ready() -> void:
	_modal.closed.connect(closed.emit)
	_remove_button.pressed.connect(_on_remove_pressed)
	GameState.inventory_changed.connect(_refresh_if_open)
	GameState.stats_changed.connect(_refresh_if_open)
	GameState.grid_changed.connect(_refresh_if_open)


## Öffnet das Fenster für diesen Platz dieses Stabs (`RuneSocketing.SKILL_SLOT` oder ab 0).
func open_for(staff_instance_id: String, slot_index: int) -> void:
	_staff_instance_id = staff_instance_id
	_slot_index = slot_index
	_feedback_label.visible = false
	refresh()
	_modal.open()
	if not _rows.is_empty():
		_rows[0].grab_focus()
	else:
		_remove_button.grab_focus()


func close() -> void:
	_modal.close()


func is_open() -> bool:
	return _modal.is_open()


func get_slot_index() -> int:
	return _slot_index


func get_title_text() -> String:
	return _modal.title


## Name der Rune im Platz; leer, wenn er frei ist.
func get_current_text() -> String:
	return _current_label.text if _current_box.visible else ""


func get_remove_button() -> Button:
	return _remove_button


## Die Zeilen der Liste von oben nach unten.
func get_list_rows() -> Array[RuneListRow]:
	return _rows


func get_list_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows:
		texts.append(row.text)
	return texts


## Der Knopf „Verschmelzen“ hinter dieser Rune (Item-ID), oder `null`, wenn es keinen gibt.
func get_merge_button(rune_item_id: String) -> Button:
	return _merge_buttons.get(rune_item_id)


func is_empty_hint_visible() -> bool:
	return _empty_list_label.visible


func get_empty_hint_text() -> String:
	return _empty_list_label.text


func get_feedback_text() -> String:
	return _feedback_label.text if _feedback_label.visible else ""


## Liest den `GameState` und zeigt Platz und passende Runen.
func refresh() -> void:
	if not GameState.has_game() or GameState.game_content.runes == null:
		return
	var ui := GameState.game_content.runes.ui
	var is_skill_slot := (
		_slot_index == RuneSocketing.SKILL_SLOT or _slot_index == RuneSocketing.BOUND_SLOT
	)
	_modal.title = _get_title(ui)
	_modal.set_accent(ui.accent_color)
	_current_heading.text = ui.picker_current_heading.to_upper()
	_remove_button.text = ui.picker_remove_text
	_list_heading.text = ui.picker_list_heading.to_upper()
	_empty_list_label.text = ui.empty_skill_list_text if is_skill_slot else ui.empty_list_text
	if _slot_index == RuneSocketing.TRIGGER_SLOT:
		_empty_list_label.text = ui.empty_trigger_list_text
	var current := _find_current_rune()
	_current_box.visible = current != null
	_remove_button.visible = current != null
	_current_label.text = _describe_current(current)
	_show_list(ui, is_skill_slot)


func _get_title(ui: RuneUiConfig) -> String:
	match _slot_index:
		RuneSocketing.SKILL_SLOT:
			return ui.picker_skill_title
		RuneSocketing.BOUND_SLOT:
			return ui.picker_bound_title
		RuneSocketing.TRIGGER_SLOT:
			return ui.picker_trigger_title
	return ui.picker_support_title


func _show_list(ui: RuneUiConfig, is_skill_slot: bool) -> void:
	for old_line in _rune_list.get_children():
		_rune_list.remove_child(old_line)
		old_line.queue_free()
	_rows.clear()
	_merge_buttons.clear()
	var game_content := GameState.game_content
	var quantities := GameState.save_data.holdings.get_quantities()
	var skill := game_content.runes.get_skill_rune(
		GameState.get_staff_runes().get_set(_staff_instance_id).skill_rune_id
	)
	if _slot_index == RuneSocketing.TRIGGER_SLOT:
		_show_trigger_list(quantities, ui)
		_empty_list_label.visible = _rows.is_empty()
		return
	for rune_item_id in game_content.runes.get_item_ids():
		var count: int = quantities.get(rune_item_id, 0)
		var item := game_content.runes.get_item(rune_item_id)
		if count <= 0 or item.is_skill_rune() != is_skill_slot:
			continue
		# Der Bindungsplatz nimmt nie den Hauptzauber (RUNE_BOUND_SAME_SPELL).
		if _slot_index == RuneSocketing.BOUND_SLOT and skill != null and item.skill_rune == skill:
			continue
		var row := _add_row(
			item, item.support_rune, item.display_name, count, _describe(item, ui), skill, ui
		)
		row.tooltip_text = "\n".join(RuneTexts.build_item_lines(item, game_content, ui, skill))
		row.pressed.connect(_on_row_pressed.bind(rune_item_id))
		if not item.is_skill_rune():
			_add_merge_button(
				row.get_parent() as HBoxContainer, rune_item_id, item.level, count, ui
			)
	if not is_skill_slot:
		_show_pieces(skill, ui)
	_empty_list_label.visible = _rows.is_empty()


## Je Auslöser-Rune im Besitz eine Zeile (PRD Zauber, Auslöser, Runenwörter 5.3): Name, Anzahl und
## Wirkung ihrer Stufe, dahinter der Knopf zum Verschmelzen.
func _show_trigger_list(quantities: Dictionary[String, int], ui: RuneUiConfig) -> void:
	var runes := GameState.game_content.runes
	for trigger_item_id in runes.get_trigger_item_ids():
		var count: int = quantities.get(trigger_item_id, 0)
		if count <= 0:
			continue
		var item := runes.get_trigger_item(trigger_item_id)
		var row := _add_row(
			item,
			null,
			item.display_name,
			count,
			item.trigger_rune.describe_level(item.level),
			null,
			ui
		)
		row.tooltip_text = "\n".join(
			RuneTexts.build_trigger_item_lines(item, GameState.game_content, ui)
		)
		row.pressed.connect(_on_row_pressed.bind(trigger_item_id))
		_add_merge_button(row.get_parent() as HBoxContainer, trigger_item_id, item.level, count, ui)


## Je verderbte Rune im Besitz eine Zeile (Einzelstück, PRD Barriere/Schwarzglut/Verderben 6.6);
## ein Klick setzt genau dieses Stück ein. Verschmelzen lässt es sich nicht.
func _show_pieces(skill: SkillRuneDef, ui: RuneUiConfig) -> void:
	var game_content := GameState.game_content
	for grid_entry in GameState.save_data.holdings.get_all_entries():
		var item := game_content.runes.get_corrupted_item(grid_entry.item_id)
		if item == null:
			continue
		var piece := GameState.get_corrupted_runes().get_rune(grid_entry.instance_id)
		var bonus := RuneTexts.find_bonus(piece, game_content)
		var row := _add_row(
			item,
			item.support_rune,
			RuneTexts.describe_corrupted_name(item, piece, game_content),
			1,
			RuneTexts.describe_level(item.support_rune, item.level, ui, bonus),
			skill,
			ui,
			bonus
		)
		var tooltip_lines := RuneTexts.build_corrupted_item_lines(item, ui, bonus)
		tooltip_lines.append_array(
			RuneTexts.build_corrupted_detail_lines(
				item.support_rune, item.level, bonus, game_content
			)
		)
		row.tooltip_text = "\n".join(tooltip_lines)
		row.pressed.connect(_on_piece_pressed.bind(grid_entry.instance_id))


## Eine Zeile der Liste (in einer eigenen Reihe, hinter die ein Knopf passt): Bild, Name mit
## Anzahl, Wirkung und, wenn sie mit der Fertigkeit nicht wirkt, warum (ohne `support_rune` eine
## Fertigkeits-Rune). `bonus`: das Zeichen einer verderbten Rune.
func _add_row(
	item: ItemDef,
	support_rune: SupportRuneDef,
	rune_name: String,
	count: int,
	effect: String,
	skill: SkillRuneDef,
	ui: RuneUiConfig,
	bonus: CorruptionBonusDef = null
) -> RuneListRow:
	var line := HBoxContainer.new()
	_rune_list.add_child(line)
	var row := RuneListRow.new()
	row.theme_type_variation = &"InventoryButton"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(row)
	var row_text := ui.list_row_format.format(
		{"name": rune_name, "count": str(count), "effect": effect}
	)
	var fits := (
		skill == null
		or support_rune == null
		or RuneTexts.fits_skill(support_rune, skill, GameState.game_content)
	)
	if not fits:
		row_text += "\n" + RuneTexts.describe_not_fitting(support_rune, skill, ui)
	row.show_rune(item, row_text, ui.list_row_height_px, bonus)
	row.show_fitting(fits, ui.inactive_alpha)
	_rows.append(row)
	return row


## Die Wirkung in der zweiten Zeile: bei einer Unterstützungs-Rune die ihrer Stufe, bei einer
## Fertigkeits-Rune ihre Beschreibung.
func _describe(item: RuneItemDef, ui: RuneUiConfig) -> String:
	if item.is_skill_rune():
		return item.skill_rune.description
	return RuneTexts.describe_level(item.support_rune, item.level, ui)


## Hinter einer Unterstützungs- oder Auslöser-Rune (Item-ID, Stufe), von der genug zum Verschmelzen
## da sind, steht der Knopf dazu (gesperrt mit Grund, solange etwas fehlt).
func _add_merge_button(
	line: HBoxContainer, rune_item_id: String, level: int, count: int, ui: RuneUiConfig
) -> void:
	var config := GameState.game_content.runes.config
	if level >= config.max_level or count < config.runes_per_merge:
		return
	var button := Button.new()
	button.text = ui.merge_button_text
	button.theme_type_variation = &"SecondaryButton"
	button.custom_minimum_size.y = ui.list_row_height_px
	var check := GameState.check_rune_merge(rune_item_id)
	button.disabled = not check.is_ok
	button.tooltip_text = (
		RuneTexts.describe_merge(level, GameState.game_content, ui)
		if check.is_ok
		else check.message
	)
	button.pressed.connect(_on_merge_pressed.bind(rune_item_id))
	line.add_child(button)
	_merge_buttons[rune_item_id] = button


## Die Rune im Platz (ein Stapel oder eine verderbte Rune); `null`, wenn er frei ist.
func _find_current_rune() -> ItemDef:
	var runes := GameState.game_content.runes
	var rune_set := GameState.get_staff_runes().get_set(_staff_instance_id)
	if _slot_index == RuneSocketing.SKILL_SLOT:
		return runes.get_item(RuneItemDef.skill_item_id(rune_set.skill_rune_id))
	if _slot_index == RuneSocketing.BOUND_SLOT:
		return runes.get_item(RuneItemDef.skill_item_id(rune_set.bound_skill_rune_id))
	if _slot_index == RuneSocketing.TRIGGER_SLOT:
		return runes.get_trigger_item(rune_set.get_trigger_item_id())
	var socketed := rune_set.get_support(_slot_index)
	if socketed == null:
		return null
	return runes.find_item(socketed.get_item_id())


## Der Name der Rune im Platz, bei einer verderbten mit ihrem Zusatzbonus; leer, wenn er frei ist.
func _describe_current(current: ItemDef) -> String:
	if current == null:
		return ""
	if not current is CorruptedRuneItemDef:
		return current.display_name
	var socketed := GameState.get_staff_runes().get_set(_staff_instance_id).get_support(_slot_index)
	return RuneTexts.describe_corrupted_name(
		current as CorruptedRuneItemDef,
		GameState.get_corrupted_runes().get_rune(socketed.instance_id),
		GameState.game_content
	)


## Nach Erfolg schließt das Fenster; sonst sagt es, warum nicht.
func _finish(outcome: Outcome) -> void:
	if outcome.is_ok:
		close()
		return
	_feedback_label.visible = true
	_feedback_label.text = outcome.message


func _on_row_pressed(rune_item_id: String) -> void:
	_finish(GameState.swap_rune(_staff_instance_id, rune_item_id, _slot_index))


func _on_piece_pressed(rune_instance_id: String) -> void:
	_finish(GameState.swap_corrupted_rune(_staff_instance_id, rune_instance_id, _slot_index))


func _on_remove_pressed() -> void:
	_finish(GameState.remove_rune(_staff_instance_id, _slot_index))


func _on_merge_pressed(rune_item_id: String) -> void:
	var outcome := GameState.merge_runes(rune_item_id)
	_feedback_label.visible = not outcome.is_ok
	_feedback_label.text = outcome.message


func _refresh_if_open() -> void:
	if is_open():
		refresh()
