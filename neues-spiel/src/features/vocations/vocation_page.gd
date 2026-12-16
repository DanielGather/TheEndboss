class_name VocationPage
extends VBoxContainer
## Das Berufungs-Fenster (PRD Berufungen und Passivbaum 4.5, Etappe 4), im ganzen Fenster wie der
## Passivbaum (`VocationScreen`). Kopfzeile: links „Zurück“ und Titel (mit Akzentlinie der
## Berufung), in der Mitte die freien Punkte, wie viele verdient sind und woher der nächste kommt
## („Nächster Punkt: Warlock Stufe 4“, `VocationNextPoint`), rechts der Enzyklopädie-Knopf. Darunter
## je nach Stand:
##
## - gesperrt: der Grund (`FeatureLock.describe_vocation_lock`, nennt den Boss);
## - noch keine Berufung: drei große Karten (`VocationCard`). Eine Karte wählen (Klick, Pfeiltasten,
##   Enter), dann die Hauptaktion unten rechts (oder die gewählte Karte noch einmal); dann spielt
##   der Wahl-Moment (`VocationChoiceShow`) und danach steht der Baum da;
## - Berufung gewählt: ihr Baum (`VocationTreeView`), Vergeben und Zurücknehmen sofort und ohne
##   Rückfrage wie im Passivbaum; die gesperrte Kernregel nennt ihren Grund. Die Hauptaktion führt
##   zum Wechsel: dieselben Karten, die aktuelle markiert, der Knopf nennt den Preis (oder warum es
##   nicht geht), danach eine Rückfrage (`UiModal`) und wieder der Wahl-Moment.
##
## Liest den `GameState` und führt über ihn aus; ob ein Knoten sich vergeben ließe und warum nicht,
## fragt sie die reine Entscheidung (`VocationAllocation.plan_allocate`/`plan_change`). Während
## des Wahl-Moments wartet das Neuzeichnen, bis er zu Ende ist.

## Der Spieler will das Fenster verlassen (Knopf „Zurück“).
signal back_requested

## Was das Fenster gerade zeigt.
enum Mode { NOT_LOADED, LOCKED, CHOOSE, CHANGE, TREE }

@export var ui_config: VocationUiConfig
## Zeigt die Dev-Werkzeuge (nur im Debug-Build; Tests setzen es vor `_ready`).
var is_debug_build: bool = OS.is_debug_build()

var _mode: Mode = Mode.NOT_LOADED
var _is_changing: bool = false
var _selected_id: StringName = &""
var _message: String = ""
var _cards: Array[VocationCard] = []
var _backdrop: ShaderMaterial = null
var _show: VocationChoiceShow = null
var _wants_focus: bool = true

@onready var _back_button: Button = %VocationBackButton
@onready var _title_label: Label = %VocationTitleLabel
@onready var _accent_line: ColorRect = %VocationAccentLine
@onready var _center_zone: Control = %VocationCenterZone
@onready var _points_label: Label = %VocationPointsLabel
@onready var _earned_label: Label = %VocationEarnedLabel
@onready var _next_point_label: Label = %VocationNextPointLabel
@onready var _message_label: Label = %VocationMessageLabel
@onready var _not_loaded_label: Label = %VocationNotLoadedLabel
@onready var _locked_box: Control = %VocationLockedBox
@onready var _locked_title_label: Label = %VocationLockedTitleLabel
@onready var _locked_label: Label = %VocationLockedLabel
@onready var _choice_box: Control = %VocationChoiceBox
@onready var _choice_title_label: Label = %VocationChoiceTitleLabel
@onready var _choice_subtitle_label: Label = %VocationChoiceSubtitleLabel
@onready var _card_row: HBoxContainer = %VocationCardRow
@onready var _tree_view: VocationTreeView = %VocationTreeView
@onready var _footer: Control = %VocationFooter
@onready var _hint_label: Label = %VocationHintLabel
@onready var _cancel_button: Button = %VocationCancelButton
@onready var _main_button: Button = %VocationMainButton
@onready var _confirm_modal: UiModal = %VocationConfirmModal
@onready var _confirm_label: Label = %VocationConfirmLabel
@onready var _confirm_cancel_button: Button = %VocationConfirmCancelButton
@onready var _confirm_button: Button = %VocationConfirmButton
@onready var _debug_box: HBoxContainer = %VocationDebugBox
@onready var _dev_toggle: Button = %VocationDevToggle
@onready var _dev_row: HBoxContainer = %VocationDevRow


func _ready() -> void:
	_back_button.text = ui_config.back_button_text
	_back_button.pressed.connect(back_requested.emit)
	_not_loaded_label.text = ui_config.not_loaded_text
	_locked_title_label.text = ui_config.locked_title_text
	_cancel_button.text = ui_config.cancel_change_text
	_cancel_button.pressed.connect(_leave_change)
	_main_button.pressed.connect(_on_main_action)
	_confirm_modal.title = ui_config.confirm_title_text
	_confirm_cancel_button.text = ui_config.confirm_cancel_text
	_confirm_cancel_button.pressed.connect(_confirm_modal.close)
	_confirm_button.text = ui_config.confirm_button_text
	_confirm_button.pressed.connect(_confirm_change)
	_tree_view.ui_config = ui_config
	_tree_view.allocate_requested.connect(_on_allocate_requested)
	_tree_view.refund_requested.connect(_on_refund_requested)
	_build_dev_row()
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	GameState.meta_progression_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	GameState.inventory_changed.connect(refresh)
	refresh()


## Verbindet Hintergrund und Wahl-Moment des Fensters (die Vollbild-Szene ruft es).
func attach_stage(backdrop: ShaderMaterial, show: VocationChoiceShow) -> void:
	_backdrop = backdrop
	_show = show
	_show.finished.connect(_on_show_finished)
	_apply_backdrop()


## Liest den `GameState` und zeigt alles neu (wartet, solange der Wahl-Moment läuft).
func refresh() -> void:
	if is_show_running():
		return
	_mode = _compute_mode()
	_not_loaded_label.visible = _mode == Mode.NOT_LOADED
	_locked_box.visible = _mode == Mode.LOCKED
	_choice_box.visible = _mode in [Mode.CHOOSE, Mode.CHANGE]
	_tree_view.visible = _mode == Mode.TREE
	_footer.visible = _mode in [Mode.CHOOSE, Mode.CHANGE, Mode.TREE]
	_center_zone.visible = _mode in [Mode.CHOOSE, Mode.CHANGE, Mode.TREE]
	_message_label.text = _message
	_message_label.visible = not _message.is_empty()
	_refresh_title()
	match _mode:
		Mode.LOCKED:
			_locked_label.text = FeatureLock.describe_vocation_lock()
		Mode.CHOOSE, Mode.CHANGE:
			_refresh_points()
			_refresh_choice()
		Mode.TREE:
			_refresh_points()
			_refresh_tree()
	_refresh_main_action()
	_apply_backdrop()
	if _wants_focus and is_visible_in_tree():
		_focus_default.call_deferred()


func get_mode() -> Mode:
	return _mode


func get_cards() -> Array[VocationCard]:
	return _cards


func get_tree_view() -> VocationTreeView:
	return _tree_view


func get_main_button() -> Button:
	return _main_button


func get_confirm_modal() -> UiModal:
	return _confirm_modal


func is_show_running() -> bool:
	return _show != null and _show.is_running()


## Esc: erst der laufende Wahl-Moment, dann der Wechsel. true = verbraucht. (Die Rückfrage schließt
## sich selbst.)
func handle_cancel() -> bool:
	if is_show_running():
		_show.skip()
		return true
	if _mode == Mode.CHANGE:
		_leave_change()
		return true
	return false


## Eine Karte wählen; die schon gewählte noch einmal = die Hauptaktion.
func select_vocation(vocation_id: StringName) -> void:
	if vocation_id == _selected_id and not _main_button.disabled:
		_on_main_action()
		return
	_selected_id = vocation_id
	_message = ""
	refresh()


func _compute_mode() -> Mode:
	if not GameState.has_game():
		return Mode.NOT_LOADED
	if not GameState.is_vocation_unlocked():
		return Mode.LOCKED
	if GameState.get_vocation() == null:
		return Mode.CHOOSE
	return Mode.CHANGE if _is_changing else Mode.TREE


func _refresh_title() -> void:
	var vocation := GameState.get_vocation() if GameState.has_game() else null
	_title_label.text = ui_config.title_text
	_accent_line.visible = vocation != null
	if vocation != null:
		_title_label.text = "%s · %s" % [ui_config.title_text, vocation.display_name]
		_accent_line.color = vocation.accent_color


func _refresh_points() -> void:
	var catalog := _catalog()
	var records := GameState.save_data.boss_records
	var free_points := GameState.get_available_vocation_points()
	var points_format := CountText.pick(
		free_points, ui_config.points_one_format, ui_config.points_format
	)
	_points_label.text = points_format.format({"free": free_points})
	var earned := mini(
		VocationAllocation.count_earned_points(records), catalog.max_allocatable_points
	)
	_earned_label.text = ui_config.earned_format.format(
		{"earned": earned, "max": catalog.max_allocatable_points}
	)
	var next_point := VocationNextPoint.find(
		records, GameState.game_content.boss_encounters, catalog, GameState.get_open_boss_ids()
	)
	if next_point == null:
		_next_point_label.text = ui_config.all_points_text
	elif next_point.is_locked:
		_next_point_label.text = ui_config.next_point_locked_format.format(
			{"boss": next_point.boss_name}
		)
	elif next_point.has_tiers and next_point.tier > 1:
		var boss_conditions := GameState.game_content.dungeon.info_ui.boss_conditions
		_next_point_label.text = ui_config.next_point_format.format(
			{
				"boss": next_point.boss_name,
				"conditions": boss_conditions.describe_from_tier(next_point.tier)
			}
		)
	else:
		_next_point_label.text = ui_config.next_point_single_format.format(
			{"boss": next_point.boss_name}
		)


func _refresh_choice() -> void:
	var catalog := _catalog()
	if _cards.is_empty():
		_build_cards(catalog)
	var current := GameState.get_vocation()
	var is_change := _mode == Mode.CHANGE
	_choice_title_label.text = (
		ui_config.change_title_text if is_change else ui_config.choose_title_text
	)
	_choice_subtitle_label.text = (
		ui_config.change_subtitle_text.format({"cost": catalog.change_cost_black_ember})
		if is_change
		else ui_config.choose_subtitle_text
	)
	for card in _cards:
		card.set_selected(card.vocation.id == _selected_id)
		card.set_current(is_change and current != null and card.vocation.id == current.id)
	_cancel_button.visible = is_change
	_hint_label.text = ui_config.choose_hint_text


func _build_cards(catalog: VocationCatalog) -> void:
	for vocation in catalog.vocations:
		var card := VocationCard.new()
		card.setup(vocation, ui_config)
		card.activated.connect(select_vocation.bind(vocation.id))
		_card_row.add_child(card)
		_cards.append(card)


## Zustand und Tooltip-Zeile je Knoten: vergeben, vergebbar, oder der Grund der Entscheidung.
func _refresh_tree() -> void:
	var vocation := GameState.get_vocation()
	var allocated := GameState.get_allocated_vocation_nodes()
	var core_name := ""
	for node_id in allocated:
		var allocated_def := vocation.find_node_def(StringName(node_id))
		if allocated_def.is_core:
			core_name = allocated_def.display_name
	var states: Dictionary[StringName, VocationNodeButton.State] = {}
	var reasons: Dictionary[StringName, String] = {}
	for node_def in vocation.nodes:
		if allocated.has(String(node_def.id)):
			states[node_def.id] = VocationNodeButton.State.ALLOCATED
			reasons[node_def.id] = ui_config.node_allocated_text
			continue
		if node_def.is_core and not core_name.is_empty():
			states[node_def.id] = VocationNodeButton.State.CORE_LOCKED
			reasons[node_def.id] = ui_config.core_locked_format.format({"core": core_name})
			continue
		var plan := VocationAllocation.plan_allocate(
			GameState.get_meta_progression().vocation,
			_catalog(),
			GameState.save_data.boss_records,
			node_def.id
		)
		if plan.is_ok:
			states[node_def.id] = VocationNodeButton.State.AVAILABLE
			reasons[node_def.id] = ui_config.node_available_text
		else:
			states[node_def.id] = VocationNodeButton.State.BLOCKED
			reasons[node_def.id] = plan.message
	_tree_view.show_tree(vocation, states, reasons)
	_cancel_button.visible = false
	_hint_label.text = ui_config.tree_hint_text


## Die Hauptaktion unten rechts; ist sie gesperrt, nennt sie (und der Hinweis) den Grund.
func _refresh_main_action() -> void:
	_main_button.disabled = false
	_main_button.tooltip_text = ""
	_main_button.theme_type_variation = &"PrimaryButton"
	var catalog := _catalog() if GameState.has_game() else null
	var selected := catalog.find_vocation(_selected_id) if catalog != null else null
	match _mode:
		Mode.CHOOSE:
			_main_button.disabled = selected == null
			_main_button.text = (
				ui_config.pick_first_text
				if selected == null
				else ui_config.choose_button_format.format({"name": selected.display_name})
			)
		Mode.CHANGE:
			_refresh_change_action(catalog, selected)
		Mode.TREE:
			_main_button.theme_type_variation = &"SecondaryButton"
			_main_button.text = ui_config.open_change_format.format(
				{"cost": catalog.change_cost_black_ember}
			)


func _refresh_change_action(catalog: VocationCatalog, selected: VocationDef) -> void:
	if selected == null:
		_main_button.disabled = true
		_main_button.text = ui_config.pick_first_text
		return
	var cost := catalog.change_cost_black_ember
	_main_button.text = ui_config.change_button_format.format(
		{"name": selected.display_name, "cost": cost}
	)
	var plan := _plan_change(selected.id)
	if plan.is_ok:
		return
	_main_button.disabled = true
	if plan.code == ErrorCodes.VOCATION_ALREADY_CHOSEN:
		_main_button.text = ui_config.already_current_text
		return
	var reason := plan.message
	if plan.code == ErrorCodes.VOCATION_CHANGE_NO_CURRENCY:
		reason = ui_config.no_currency_format.format({"owned": _owned_black_ember(), "cost": cost})
	_main_button.tooltip_text = reason
	_hint_label.text = reason


func _on_main_action() -> void:
	match _mode:
		Mode.CHOOSE:
			_choose(_selected_id)
		Mode.CHANGE:
			_ask_change()
		Mode.TREE:
			_is_changing = true
			_selected_id = &""
			_message = ""
			_wants_focus = true
			refresh()


func _choose(vocation_id: StringName) -> void:
	_play_moment(vocation_id)
	_finish_choice(GameState.choose_vocation(vocation_id))


func _ask_change() -> void:
	var current := GameState.get_vocation()
	var selected := _catalog().find_vocation(_selected_id)
	if current == null or selected == null:
		return
	_confirm_label.text = (
		ui_config
		. confirm_body_format
		. format(
			{
				"old": current.display_name,
				"new": selected.display_name,
				"cost": _catalog().change_cost_black_ember,
			}
		)
	)
	_confirm_modal.set_accent(selected.accent_color)
	_confirm_modal.open()
	_confirm_button.grab_focus.call_deferred()


func _confirm_change() -> void:
	_confirm_modal.close()
	var vocation_id := _selected_id
	_is_changing = false
	_play_moment(vocation_id)
	var outcome := GameState.change_vocation(vocation_id)
	if not outcome.is_ok:
		_is_changing = true
	_finish_choice(outcome)


## Startet den Wahl-Moment, bevor der `GameState` speichert (so wartet das Neuzeichnen).
func _play_moment(vocation_id: StringName) -> void:
	if _show == null:
		return
	var chosen: VocationCard = null
	var others: Array[Control] = []
	for card in _cards:
		if card.vocation.id == vocation_id:
			chosen = card
		else:
			others.append(card)
	if chosen != null:
		_show.play(chosen, others, chosen.vocation, _backdrop)


func _finish_choice(outcome: Outcome) -> void:
	if outcome.is_ok:
		_message = ""
		return
	if is_show_running():
		_show.skip()
	_show_outcome(outcome)


func _on_show_finished() -> void:
	for card in _cards:
		card.scale = Vector2.ONE
		card.modulate.a = 1.0
	_selected_id = &""
	_wants_focus = true
	refresh()
	if _mode == Mode.TREE:
		UiMotion.fade_slide_in(_tree_view)


func _leave_change() -> void:
	_is_changing = false
	_selected_id = &""
	_message = ""
	_wants_focus = true
	refresh()


## Dev-Werkzeuge (Debug-Build): freischalten, ein Punkt mehr, Schwarzglut für einen Wechsel. Die
## ersten beiden schreiben echte Siege in die Boss-Rekorde (`VocationDebug`).
func _build_dev_row() -> void:
	_debug_box.visible = is_debug_build
	_dev_row.visible = false
	if not is_debug_build:
		return
	_dev_toggle.text = ui_config.dev_toggle_text
	_dev_toggle.toggled.connect(func(is_open: bool) -> void: _dev_row.visible = is_open)
	_add_dev_button(&"DevUnlockButton", ui_config.dev_unlock_text, GameState.debug_unlock_vocation)
	_add_dev_button(
		&"DevAddPointButton", ui_config.dev_add_point_text, GameState.debug_add_vocation_point
	)
	var catalog := _catalog()
	var ember_text := ui_config.dev_add_black_ember_format.format(
		{"count": catalog.change_cost_black_ember}
	)
	_add_dev_button(
		&"DevBlackEmberButton",
		ember_text,
		func() -> Outcome:
			var ember_id := GameState.game_content.runes.black_ember.item_id
			var loot: Dictionary[String, int] = {ember_id: _catalog().change_cost_black_ember}
			return GameState.collect_dungeon_loot(loot)
	)


func _add_dev_button(button_name: StringName, label_text: String, action: Callable) -> void:
	var dev_button := Button.new()
	dev_button.name = button_name
	dev_button.theme_type_variation = &"SecondaryButton"
	dev_button.text = label_text
	dev_button.pressed.connect(func() -> void: _show_outcome(action.call()))
	_dev_row.add_child(dev_button)


func _on_allocate_requested(node_id: StringName) -> void:
	_show_outcome(GameState.allocate_vocation_node(node_id))


func _on_refund_requested(node_id: StringName) -> void:
	_show_outcome(GameState.refund_vocation_node(node_id))


func _show_outcome(outcome: Outcome) -> void:
	_message = "" if outcome.is_ok else outcome.message
	AudioService.play(SoundEvent.Id.UI_CONFIRM if outcome.is_ok else SoundEvent.Id.UI_DENY)
	refresh()


## Der Hintergrund: im Baum die Akzentfarbe der Berufung, bei einer gewählten Karte ein Hauch davon,
## sonst neutral. Mit „Animationen reduzieren“ steht er still.
func _apply_backdrop() -> void:
	if _backdrop == null or is_show_running():
		return
	_backdrop.set_shader_parameter(&"base_color", ui_config.backdrop_base_color)
	_backdrop.set_shader_parameter(&"motion", 0.0 if InterfaceService.is_motion_reduced() else 1.0)
	var vocation: VocationDef = null
	var strength := 0.0
	if _mode == Mode.TREE:
		vocation = GameState.get_vocation()
		strength = 1.0
	elif _mode in [Mode.CHOOSE, Mode.CHANGE] and _selected_id != &"":
		vocation = _catalog().find_vocation(_selected_id)
		strength = ui_config.preview_tint
	if vocation != null:
		_backdrop.set_shader_parameter(&"tint_color", vocation.accent_color)
		_backdrop.set_shader_parameter(&"glow_color", vocation.glow_color)
	_backdrop.set_shader_parameter(&"tint_strength", strength if vocation != null else 0.0)


## Fokus für die Tastatur: die gewählte oder erste Karte, im Baum der erste vergebbare Knoten.
func _focus_default() -> void:
	_wants_focus = false
	if not is_inside_tree():
		return
	if _mode in [Mode.CHOOSE, Mode.CHANGE] and not _cards.is_empty():
		var target: Control = _cards[0]
		for card in _cards:
			if card.is_selected():
				target = card
		target.grab_focus()
	elif _mode == Mode.TREE:
		var node_target := _tree_view.get_focus_target()
		if node_target != null:
			node_target.grab_focus()


func _plan_change(vocation_id: StringName) -> Outcome:
	return VocationAllocation.plan_change(
		GameState.get_meta_progression().vocation,
		_catalog(),
		GameState.save_data.boss_records,
		vocation_id,
		_owned_black_ember()
	)


func _owned_black_ember() -> int:
	var ember_id := GameState.game_content.runes.black_ember.item_id
	return GameState.save_data.holdings.count_of(ember_id)


func _catalog() -> VocationCatalog:
	return GameState.game_content.meta_progression.vocations
