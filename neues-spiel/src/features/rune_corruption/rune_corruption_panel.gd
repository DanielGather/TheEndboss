class_name RuneCorruptionPanel
extends VBoxContainer
## Das Fenster „Schwarzglut“ des Juweliers (PRD Barriere/Schwarzglut/Verderben 5.1, 6.1, 6.7,
## Etappe 9) mit zwei Reitern: „Verderben“ (eine Unterstützungs-Rune aus dem Lager und Schwarzglut
## werden zu einer verderbten Rune, die fünf Ausgänge stehen mit ihren Chancen offen da) und
## „Zerlegen“ (eine Rune ab Stufe 3, auch eine verderbte, wird zu Schwarzglut). Links die Runen im
## Lager, rechts die Bühne (`RuneCorruptionShow`) mit der gewählten Rune, darunter was es kostet
## oder bringt, die Warnung und die einzige Hauptaktion. Beides fragt vorher nach („Abbrechen“ im
## Fokus); nach dem Verderben spielt die Bühne das Schauspiel, das Ergebnis steht danach als Text
## da.
##
## Es entscheidet nichts: Prüfen und Ausführen macht der `GameState`. Esc überspringt zuerst das
## Schauspiel, schließt dann die Rückfrage, danach das Fenster (`UiModal`). Texte aus der
## `RuneCorruptionUiConfig`.

## Die beiden Reiter.
enum Mode { CORRUPT, DISMANTLE }

## Texte, Zeiten und Farben.
@export var ui_config: RuneCorruptionUiConfig

var _mode: Mode = Mode.CORRUPT
## Die gewählte Rune: Item-ID eines Stapels oder Instanz-ID einer verderbten Rune (`_is_piece`).
var _selected_key: String = ""
var _is_piece: bool = false
var _rows: Array[RuneListRow] = []
var _selected_row: RuneListRow = null
var _confirmed_action: Callable = Callable()
## Zeigt die Bühne gerade das Ergebnis des letzten Verderbens (statt der gewählten Rune)?
var _is_showing_result: bool = false
var _result_name: String = ""
var _pending_result: String = ""
var _pending_result_color: Color = Color.WHITE

@onready var _tabs: UiTabs = %Tabs
@onready var _encyclopedia_button: Button = %EncyclopediaButton
@onready var _list_heading: Label = %ListHeading
@onready var _rune_list: VBoxContainer = %RuneList
@onready var _empty_label: Label = %EmptyLabel
@onready var _stage: RuneCorruptionShow = %Stage
@onready var _detail_name: Label = %DetailName
@onready var _info_label: Label = %InfoLabel
@onready var _chances_heading: Label = %ChancesHeading
@onready var _chances_box: VBoxContainer = %ChancesBox
@onready var _result_label: Label = %ResultLabel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _confirm: VBoxContainer = %Confirm
@onready var _confirm_label: Label = %ConfirmLabel
@onready var _cancel_button: Button = %CancelButton
@onready var _confirm_button: Button = %ConfirmButton
@onready var _warning_label: Label = %WarningLabel
@onready var _block_label: Label = %BlockLabel
@onready var _action_button: Button = %ActionButton


func _ready() -> void:
	_tabs.set_tabs([ui_config.corrupt_tab_text, ui_config.dismantle_tab_text] as Array[String])
	_tabs.set_marker_color(ui_config.accent_color)
	_tabs.tab_selected.connect(func(index: int) -> void: select_mode(index as Mode))
	_list_heading.text = ui_config.list_heading.to_upper()
	_chances_heading.text = ui_config.chances_heading.to_upper()
	_warning_label.text = ui_config.irreversible_text
	_cancel_button.text = ui_config.cancel_text
	_cancel_button.pressed.connect(_on_cancel_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_action_button.pressed.connect(_on_action_pressed)
	_stage.finished.connect(_on_show_finished)
	GameState.inventory_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	refresh()


## Wechselt den Reiter (wie ein Klick darauf).
func select_mode(mode: Mode) -> void:
	_stage.skip()
	_mode = mode
	_tabs.select(mode)
	_selected_key = ""
	_clear_messages()
	refresh()
	grab_start_focus()


func get_mode() -> Mode:
	return _mode


## Wählt diese Rune (wie ein Klick in der Liste): Item-ID eines Stapels oder, mit `is_piece`, die
## Instanz-ID einer verderbten Rune.
func select_rune(key: String, is_piece: bool = false) -> void:
	_stage.skip()
	_selected_key = key
	_is_piece = is_piece
	_clear_messages()
	refresh()
	grab_start_focus()


## Liest den Stand neu: Liste, Bühne und Hauptaktion.
func refresh() -> void:
	if not GameState.has_game() or GameState.game_content.runes == null:
		return
	if not _exists(_selected_key, _is_piece):
		_selected_key = ""
	_fill_list()
	_fill_detail()


## Setzt die Tastatur auf den nächsten Schritt: die Hauptaktion, wenn sie geht, sonst die gewählte
## oder erste Rune, sonst den Enzyklopädie-Knopf.
func grab_start_focus() -> void:
	if not is_visible_in_tree():
		return
	var candidates: Array[Control] = []
	if not _action_button.disabled:
		candidates.append(_action_button)
	candidates.append(_selected_row)
	for row in _rows:
		if not row.disabled:
			candidates.append(row)
			break
	candidates.append(_encyclopedia_button)
	for candidate in candidates:
		if candidate != null and candidate.is_inside_tree():
			candidate.grab_focus()
			return


## Verwirft eine offene Rückfrage (beim Schließen des Fensters) und beendet das Schauspiel.
func drop_question() -> void:
	_hide_confirm()
	_stage.skip()


func get_list_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows:
		texts.append(row.text)
	return texts


func get_action_button() -> Button:
	return _action_button


func get_stage() -> RuneCorruptionShow:
	return _stage


## Die Zeilen der Chancen (leer beim Zerlegen).
func get_chance_texts() -> Array[String]:
	var texts: Array[String] = []
	if not _chances_box.visible:
		return texts
	for line: Label in _chances_box.get_children():
		texts.append(line.text)
	return texts


## Was das letzte Verderben oder Zerlegen ergab (leer = nichts, oder das Schauspiel läuft noch).
func get_result_text() -> String:
	return _result_label.text if _result_label.visible else ""


## Der Grund über der Hauptaktion (leer = keiner).
func get_block_text() -> String:
	return _block_label.text if _block_label.visible else ""


func _catalog() -> RuneCatalog:
	return GameState.game_content.runes


func _dismantle_min_level() -> int:
	return _catalog().black_ember.dismantle_min_level


## Gibt es die Rune noch im Besitz?
func _exists(key: String, is_piece: bool) -> bool:
	if key.is_empty():
		return false
	var holdings := GameState.save_data.holdings
	if is_piece:
		return holdings.find_entry(key) != null
	return holdings.count_of(key) > 0


func _fill_list() -> void:
	for old_line in _rune_list.get_children():
		_rune_list.remove_child(old_line)
		old_line.queue_free()
	_rows.clear()
	_selected_row = null
	var catalog := _catalog()
	var quantities := GameState.save_data.holdings.get_quantities()
	for rune_item_id in catalog.get_item_ids():
		var item := catalog.get_item(rune_item_id)
		var count: int = quantities.get(rune_item_id, 0)
		if count <= 0 or item.is_skill_rune():
			continue
		_add_row(item, rune_item_id, false, item.display_name, count, null)
	if _mode == Mode.DISMANTLE:
		_add_piece_rows()
	if _selected_key.is_empty():
		_select_first_row()
	_empty_label.visible = _rows.is_empty()
	_empty_label.text = (
		ui_config.empty_corrupt_text
		if _mode == Mode.CORRUPT
		else ui_config.empty_dismantle_text.format({"level": str(_dismantle_min_level())})
	)


## Beim Zerlegen auch jede verderbte Rune im Besitz (Einzelstück, mit dem Zeichen ihres Bonus).
func _add_piece_rows() -> void:
	var game_content := GameState.game_content
	for grid_entry in GameState.save_data.holdings.get_all_entries():
		var item := _catalog().get_corrupted_item(grid_entry.item_id)
		if item == null:
			continue
		var piece := GameState.get_corrupted_runes().get_rune(grid_entry.instance_id)
		_add_row(
			item,
			grid_entry.instance_id,
			true,
			RuneTexts.describe_corrupted_name(item, piece, game_content),
			1,
			RuneTexts.find_bonus(piece, game_content)
		)


func _add_row(
	item: ItemDef,
	key: String,
	is_piece: bool,
	rune_name: String,
	count: int,
	bonus: CorruptionBonusDef
) -> void:
	var row := RuneListRow.new()
	row.theme_type_variation = &"InventoryButton"
	row.toggle_mode = true
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row_text := ui_config.list_row_format.format({"name": rune_name, "count": str(count)})
	var level := _level_of(item)
	if _mode == Mode.DISMANTLE and level < _dismantle_min_level():
		row_text += ui_config.too_low_suffix_format.format({"level": str(_dismantle_min_level())})
		row.disabled = true
	row.show_rune(item, row_text, ui_config.list_row_height_px, bonus)
	row.set_meta(&"key", key)
	row.set_meta(&"is_piece", is_piece)
	row.button_pressed = key == _selected_key and is_piece == _is_piece
	if row.button_pressed:
		_selected_row = row
	row.pressed.connect(select_rune.bind(key, is_piece))
	_rune_list.add_child(row)
	_rows.append(row)


## Ohne Wahl ist die erste Rune gewählt, die sich nehmen lässt.
func _select_first_row() -> void:
	for row in _rows:
		if row.disabled:
			continue
		_selected_key = String(row.get_meta(&"key"))
		_is_piece = bool(row.get_meta(&"is_piece"))
		row.button_pressed = true
		_selected_row = row
		return


static func _level_of(item: ItemDef) -> int:
	if item is CorruptedRuneItemDef:
		return (item as CorruptedRuneItemDef).level
	return (item as RuneItemDef).level


## Die gewählte Rune als Item (`null` = keine).
func _selected_item() -> ItemDef:
	if _selected_key.is_empty():
		return null
	if not _is_piece:
		return _catalog().get_item(_selected_key)
	var grid_entry := GameState.save_data.holdings.find_entry(_selected_key)
	return _catalog().get_corrupted_item(grid_entry.item_id) if grid_entry != null else null


func _selected_bonus() -> CorruptionBonusDef:
	if not _is_piece:
		return null
	return RuneTexts.find_bonus(
		GameState.get_corrupted_runes().get_rune(_selected_key), GameState.game_content
	)


func _selected_name() -> String:
	var item := _selected_item()
	if item == null:
		return ""
	if item is CorruptedRuneItemDef:
		return RuneTexts.describe_corrupted_name(
			item as CorruptedRuneItemDef,
			GameState.get_corrupted_runes().get_rune(_selected_key),
			GameState.game_content
		)
	return item.display_name


func _fill_detail() -> void:
	var is_corrupt := _mode == Mode.CORRUPT
	if not _is_showing_result:
		_stage.show_rune(_selected_item(), _selected_bonus())
		_detail_name.text = _selected_name()
	elif not _stage.is_running():
		_detail_name.text = _result_name
	var ember_count := GameState.save_data.holdings.count_of(_catalog().black_ember.item_id)
	_info_label.text = (
		ui_config.ember_line_format.format(
			{"have": str(ember_count), "cost": str(_catalog().corruption.black_ember_cost)}
		)
		if is_corrupt
		else (
			ui_config
			. dismantle_line_format
			. format(
				{
					"quantity": str(_catalog().black_ember.dismantle_quantity),
					"have": str(ember_count),
				}
			)
		)
	)
	_chances_heading.visible = is_corrupt
	_chances_box.visible = is_corrupt
	_warning_label.visible = is_corrupt
	if is_corrupt:
		_fill_chances()
	_update_action_button()


## Die fünf Ausgänge mit ihren Chancen aus den Gewichten der `RuneCorruptionConfig`.
func _fill_chances() -> void:
	for old_line in _chances_box.get_children():
		_chances_box.remove_child(old_line)
		old_line.queue_free()
	var config := _catalog().corruption
	var outcomes: Array[String] = [
		ui_config.bonus_outcome_format.format({"count": str(config.bonuses.size())}),
		ui_config.overload_outcome_format.format({"max": str(_catalog().config.max_item_level)}),
		ui_config.transform_outcome_text,
		ui_config.nothing_outcome_text,
		ui_config.shatter_outcome_text,
	]
	var weights: Array[int] = [
		config.bonus_weight,
		config.overload_weight,
		config.transform_weight,
		config.nothing_weight,
		config.shatter_weight,
	]
	for index in outcomes.size():
		var line := Label.new()
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text = ui_config.chance_line_format.format(
			{"chance": _percent_of(weights[index]), "outcome": outcomes[index]}
		)
		if index == RuneCorruption.Result.SHATTER:
			line.theme_type_variation = &"DangerLabel"
		_chances_box.add_child(line)


## Der Anteil dieses Gewichts an allen fünf, in Prozent.
func _percent_of(weight: int) -> String:
	var config := _catalog().corruption
	var total := (
		config.bonus_weight
		+ config.overload_weight
		+ config.transform_weight
		+ config.nothing_weight
		+ config.shatter_weight
	)
	return RuneTexts.format_number(100.0 * weight / maxi(total, 1))


## Die Hauptaktion; gesperrt steht der Grund direkt darüber.
func _update_action_button() -> void:
	var check := _check_selected()
	if _mode == Mode.CORRUPT:
		_action_button.text = ui_config.corrupt_button_format.format(
			{"cost": str(_catalog().corruption.black_ember_cost)}
		)
	else:
		_action_button.text = ui_config.dismantle_button_format.format(
			{"quantity": str(_catalog().black_ember.dismantle_quantity)}
		)
	_action_button.disabled = check == null or not check.is_ok or _stage.is_running()
	var reason := ""
	if check == null:
		reason = ui_config.choose_rune_text
	elif not check.is_ok:
		reason = check.message
	_block_label.text = reason
	_block_label.visible = not reason.is_empty()


## Die Prüfung des `GameState` für die gewählte Rune (`null` = keine gewählt).
func _check_selected() -> Outcome:
	if _selected_key.is_empty():
		return null
	if _mode == Mode.CORRUPT:
		return GameState.check_rune_corruption(_selected_key)
	if _is_piece:
		return GameState.check_corrupted_rune_dismantle(_selected_key)
	return GameState.check_rune_dismantle(_selected_key)


func _on_action_pressed() -> void:
	var rune_name := _selected_name()
	if _mode == Mode.CORRUPT:
		_ask(
			ui_config.corrupt_confirm_format.format(
				{"rune": rune_name, "shatter": _percent_of(_catalog().corruption.shatter_weight)}
			),
			ui_config.confirm_corrupt_text,
			_corrupt.bind(_selected_key)
		)
		return
	_ask(
		ui_config.dismantle_confirm_format.format(
			{"rune": rune_name, "quantity": str(_catalog().black_ember.dismantle_quantity)}
		),
		ui_config.confirm_dismantle_text,
		_dismantle.bind(_selected_key, _is_piece)
	)


## Verdirbt die Rune und spielt das Schauspiel; das Ergebnis steht danach da.
func _corrupt(rune_item_id: String) -> void:
	var before := _catalog().get_item(rune_item_id)
	var outcome := GameState.corrupt_rune(rune_item_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	var plan := outcome as RuneCorruptionPlan
	var after: ItemDef = null
	if not plan.instance_id.is_empty():
		after = _catalog().get_corrupted_item(
			CorruptedRuneItemDef.item_id_for(plan.roll.rune_id, plan.roll.level)
		)
	var bonus: CorruptionBonusDef = null
	if not String(plan.roll.bonus_id).is_empty():
		bonus = _catalog().corruption.get_bonus(plan.roll.bonus_id)
	_is_showing_result = true
	_result_name = ""
	if after != null:
		_result_name = RuneTexts.describe_corrupted_name(
			after as CorruptedRuneItemDef,
			GameState.get_corrupted_runes().get_rune(plan.instance_id),
			GameState.game_content
		)
	_pending_result = _describe_result(plan.roll, after, bonus)
	_pending_result_color = _result_color(plan.roll.result, bonus)
	_feedback_label.text = ""
	_result_label.visible = true
	_result_label.text = ui_config.skip_hint_text
	_result_label.remove_theme_color_override(&"font_color")
	_result_label.theme_type_variation = &"DimLabel"
	_detail_name.text = before.display_name
	_stage.play(before, plan.roll, after, bonus)
	_update_action_button()


## Farbe des Ergebnisses: die des Bonus, beim Zerbrechen die Gefahrenfarbe, sonst der Akzent.
func _result_color(result: RuneCorruption.Result, bonus: CorruptionBonusDef) -> Color:
	if bonus != null:
		return bonus.accent_color
	var variation := &"DangerLabel" if result == RuneCorruption.Result.SHATTER else &"AccentLabel"
	return get_theme_color(&"font_color", variation)


## Der Text des Ergebnisses je Ausgang.
func _describe_result(
	rolled: RuneCorruptionRoll, after: ItemDef, bonus: CorruptionBonusDef
) -> String:
	match rolled.result:
		RuneCorruption.Result.BONUS:
			return ui_config.result_bonus_format.format(
				{"bonus": bonus.display_name, "text": bonus.describe()}
			)
		RuneCorruption.Result.OVERLOAD:
			return ui_config.result_overload_format.format({"level": str(rolled.level)})
		RuneCorruption.Result.TRANSFORM:
			return ui_config.result_transform_format.format({"rune": after.short_name})
		RuneCorruption.Result.NOTHING:
			return ui_config.result_nothing_text
	return ui_config.result_shatter_text


func _on_show_finished() -> void:
	_detail_name.text = _result_name
	_result_label.theme_type_variation = &"AccentLabel"
	_result_label.add_theme_color_override(&"font_color", _pending_result_color)
	_result_label.text = _pending_result
	_update_action_button()
	grab_start_focus()


## Zerlegt die Rune (Stapel oder Einzelstück) zu Schwarzglut.
func _dismantle(key: String, is_piece: bool) -> void:
	var outcome := (
		GameState.dismantle_corrupted_rune(key) if is_piece else GameState.dismantle_rune(key)
	)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.RUNE_DISMANTLED)
	_result_label.visible = true
	_result_label.theme_type_variation = &"AccentLabel"
	_result_label.remove_theme_color_override(&"font_color")
	_result_label.text = ui_config.result_dismantle_format.format(
		{"quantity": str((outcome as RuneDismantlePlan).result_quantity)}
	)
	UiMotion.flash(_info_label)
	refresh()
	grab_start_focus()


func _report_failure(outcome: Outcome) -> void:
	_feedback_label.text = outcome.message
	AudioService.play(SoundEvent.Id.UI_DENY)


func _clear_messages() -> void:
	_is_showing_result = false
	_feedback_label.text = ""
	_result_label.visible = false
	_hide_confirm()


## Fragt nach, bevor etwas Unwiderrufliches geschieht; der Fokus liegt auf „Abbrechen“.
func _ask(question: String, confirm_text: String, action: Callable) -> void:
	_confirm_label.text = question
	_confirm_button.text = confirm_text
	_confirmed_action = action
	_confirm.visible = true
	_action_button.disabled = true
	_cancel_button.grab_focus()


func _on_confirm_pressed() -> void:
	var action := _confirmed_action
	_hide_confirm()
	if action.is_valid():
		action.call()


func _on_cancel_pressed() -> void:
	_hide_confirm()
	_update_action_button()
	grab_start_focus()


func _hide_confirm() -> void:
	_confirm.visible = false
	_confirmed_action = Callable()


## Esc überspringt zuerst das Schauspiel und schließt dann die Rückfrage; danach schließt es das
## Fenster (`UiModal`).
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _stage.is_running():
		get_viewport().set_input_as_handled()
		_stage.skip()
		return
	if _confirm.visible:
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()
