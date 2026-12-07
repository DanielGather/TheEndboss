class_name WorkbenchPanel
extends BoxContainer
## Die Werkbank im Schmiede-Fenster (PRD Item-Umschmieden 7, Etappe 4). Links das Stück: Symbol,
## Name mit Qualität, Sockel, Herkunfts-Grenze, Grundwert und Affixe mit Tier und Bereich
## (`GearAffixBlock`), nach einem Wurf darunter blass die alten Affixe. Daneben die Schritte der
## `ReforgeConfig` als schmale Liste (Akzentfarbe je Schritt), rechts der gewählte: Beschreibung,
## seine Wahl (z. B. die Essenz mit Fenster und Chancen) und darunter fest Kosten mit Vorrat, der
## Grund, wenn er nicht geht, und die eine Hauptaktion. Wird das Fenster höher als der Bildschirm,
## rollt nur die Wahl (`FitScrollContainer`, Schmiede-Fenster 08.12.2026); Kosten und Knopf bleiben
## sichtbar. Schmal (`is_stacked`, Seitenleiste) steht das Stück über Liste und Schritt. Ein Stück
## kommt per Hineinziehen (`WorkbenchPieceSlot`) oder Rechtsklick im Raster (`select_piece`) und
## bleibt dabei liegen, wo es ist.
##
## Sie entscheidet nichts: Jeder Schritt (`WorkbenchStep`) fragt den `GameState`. Nach einem
## Schritt spielt das `WorkbenchShow` das Schauspiel; ein erneuter Druck auf den Knopf beendet es
## und würfelt wieder, der Knopf behält den Fokus (PRD 7). Esc beendet zuerst das Schauspiel, dann
## eine Rückfrage.

## Texte, Zeiten und Farben.
@export var ui_config: WorkbenchUiConfig

## Untereinander statt nebeneinander: das Stück oben, darunter Liste und gewählter Schritt. Für
## die schmale Seitenleiste, damit das Fenster nicht das Lager verdeckt.
var is_stacked: bool = false:
	set(new_value):
		is_stacked = new_value
		vertical = new_value

var _piece_id: String = ""
var _steps: Array[WorkbenchStep] = []
var _row_buttons: Array[Button] = []
var _row_markers: Array[ColorRect] = []
var _selected_index: int = 0
var _rows_group: ButtonGroup = ButtonGroup.new()
## Der letzte Schritt an diesem Stück (für „Vorher“), oder null.
var _last_plan: ReforgePlan = null
## Das Ergebnis eines Verderbens, bis das Schauspiel den Ausgang zeigt ("" = keins wartet).
var _pending_result_text: String = ""
## Die Marke eines verderbten Stücks über dem Bild (Etappe 6).
var _piece_mark: CorruptedRuneMark = CorruptedRuneMark.new()

@onready var _piece_heading: Label = %PieceHeading
@onready var _piece_slot: WorkbenchPieceSlot = %PieceSlot
@onready var _piece_icon: ItemIcon = %PieceIcon
@onready var _piece_info: VBoxContainer = %PieceInfo
@onready var _piece_name: Label = %PieceName
@onready var _socket_label: Label = %SocketLabel
@onready var _origin_label: Label = %OriginLabel
@onready var _corrupted_label: Label = %CorruptedLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _affix_block: GearAffixBlock = %AffixBlock
@onready var _before_heading: Label = %BeforeHeading
@onready var _before_block: GearAffixBlock = %BeforeBlock
@onready var _show: WorkbenchShow = %Show
@onready var _actions_heading: Label = %ActionsHeading
@onready var _action_list: VBoxContainer = %ActionList
@onready var _description_label: Label = %DescriptionLabel
@onready var _options_box: VBoxContainer = %OptionsBox
@onready var _detail_scroll: FitScrollContainer = %DetailScroll
@onready var _info_box: VBoxContainer = %InfoBox
@onready var _cost_heading: Label = %CostHeading
@onready var _cost_box: VBoxContainer = %CostBox
@onready var _reason_label: Label = %ReasonLabel
@onready var _confirm: VBoxContainer = %Confirm
@onready var _confirm_label: Label = %ConfirmLabel
@onready var _cancel_button: Button = %CancelButton
@onready var _confirm_button: Button = %ConfirmButton
@onready var _action_button: Button = %ActionButton
@onready var _result_label: Label = %ResultLabel


func _ready() -> void:
	_piece_heading.text = ui_config.piece_heading.to_upper()
	_actions_heading.text = ui_config.actions_heading.to_upper()
	_cost_heading.text = ui_config.cost_heading.to_upper()
	_before_heading.text = ui_config.before_heading
	_empty_label.text = ui_config.empty_slot_text
	_before_block.modulate.a = ui_config.before_alpha
	_detail_scroll.screen_margin_px = ui_config.detail_screen_margin_px
	_detail_scroll.min_height_px = ui_config.detail_min_height_px
	_cancel_button.text = ui_config.cancel_text
	_piece_slot.accepts = can_take_piece
	_piece_slot.piece_dropped.connect(select_piece)
	_action_button.pressed.connect(_on_action_pressed)
	_show.reveal_started.connect(_update_before)
	_show.finished.connect(_update_before)
	_show.reveal_started.connect(_show_pending_result)
	_show.finished.connect(_show_pending_result)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_confirm.visible = false
	_piece_mark.visible = false
	_piece_icon.add_child(_piece_mark)
	_piece_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var corruption := GameState.game_content.reforge_config.corruption
	_corrupted_label.text = corruption.corrupted_note
	_corrupted_label.add_theme_color_override(&"font_color", corruption.corrupted_text_color)
	_build_steps()
	for game_signal: Signal in [
		GameState.inventory_changed,
		GameState.grid_changed,
		GameState.meta_progression_changed,
		GameState.affix_choice_changed,
	]:
		game_signal.connect(_refresh)
	GameState.load_state_changed.connect(_refresh.unbind(1))
	_select_index(0)


## Darf dieses Stück in die Werkbank? Nur Rüstung und Schmuck mit gewürfelten Werten im Besitz.
func can_take_piece(instance_id: String) -> bool:
	if not GameState.has_game() or not GameState.save_data.holdings.has_instance(instance_id):
		return false
	return GameState.save_data.meta_progression.gear.get_affixes(instance_id) != null


## Legt dieses Stück in die Werkbank (wie Hineinziehen); eins, das nicht passt, bleibt draußen.
## Beim Übertragen wird es die Quelle, sobald schon ein Stück in der Werkbank liegt.
func select_piece(instance_id: String) -> void:
	if not can_take_piece(instance_id) or instance_id == _piece_id:
		return
	if not _steps.is_empty() and _steps[_selected_index].take_piece(_piece_id, instance_id):
		return
	_show.skip()
	_piece_id = instance_id
	_forget_last_step()
	_refresh()


func get_piece_id() -> String:
	return _piece_id


## Wählt den Schritt mit dieser ID (wie ein Klick in der Liste).
func select_action(action_id: StringName) -> void:
	for index in _steps.size():
		if _steps[index].action.id == action_id:
			_select_index(index)
			return


func get_action_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for step in _steps:
		ids.append(step.action.id)
	return ids


func get_action_names() -> Array[String]:
	var names: Array[String] = []
	for step in _steps:
		names.append(step.action.display_name)
	return names


## Der Schritt mit dieser ID, oder `null`.
func get_step(action_id: StringName) -> WorkbenchStep:
	for step in _steps:
		if step.action.id == action_id:
			return step
	return null


func get_action_button() -> Button:
	return _action_button


func get_piece_slot() -> WorkbenchPieceSlot:
	return _piece_slot


func get_show() -> WorkbenchShow:
	return _show


func get_affix_block() -> GearAffixBlock:
	return _affix_block


func get_before_block() -> GearAffixBlock:
	return _before_block


## Der Grund, warum der Schritt gerade nicht geht ("" = er geht).
func get_reason_text() -> String:
	return _reason_label.text if _reason_label.visible else ""


func get_result_text() -> String:
	return _result_label.text


## Name, Sockel und Herkunfts-Grenze des Stücks, wie sie dastehen.
func get_piece_texts() -> Array[String]:
	return _visible_texts(_piece_info)


## Die Zeilen vor dem Wurf (Fenster, Chancen, Qualität).
func get_info_texts() -> Array[String]:
	return _visible_texts(_info_box)


func get_cost_texts() -> Array[String]:
	return _visible_texts(_cost_box)


func _build_steps() -> void:
	for action in GameState.game_content.reforge_config.actions:
		var step := WorkbenchStep.create(action, ui_config)
		if step == null:
			push_error("WORKBENCH_UNKNOWN_STEP: %s" % action.id)
			continue
		step.options_changed.connect(_refresh)
		_steps.append(step)
		_add_action_row(step)


## Eine Zeile der Liste: der Akzent des Schritts als Marke, daneben sein Name.
func _add_action_row(step: WorkbenchStep) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	var marker := ColorRect.new()
	marker.color = step.action.accent_color
	marker.custom_minimum_size = Vector2(4.0, 0.0)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(marker)
	var button := Button.new()
	button.text = step.action.display_name
	button.tooltip_text = step.action.description
	button.toggle_mode = true
	button.button_group = _rows_group
	button.theme_type_variation = &"SideNavButton"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_select_index.bind(_steps.size() - 1))
	row.add_child(button)
	_action_list.add_child(row)
	_row_buttons.append(button)
	_row_markers.append(marker)


func _select_index(index: int) -> void:
	if _steps.is_empty():
		return
	_selected_index = index
	_hide_confirm()
	for row_index in _row_buttons.size():
		_row_buttons[row_index].set_pressed_no_signal(row_index == index)
		_row_markers[row_index].modulate.a = 1.0 if row_index == index else 0.3
	for old_option in _options_box.get_children():
		_options_box.remove_child(old_option)
		old_option.queue_free()
	var step := _steps[index]
	step.build_options(_options_box)
	_description_label.text = step.action.description
	_action_button.text = step.action.display_name
	_refresh()


## Liest den Stand neu: Stück, Wahl, Kosten, Grund. Ein laufendes Schauspiel behält seine Zeilen.
func _refresh() -> void:
	if not GameState.has_game() or _steps.is_empty():
		return
	if not _piece_id.is_empty() and not can_take_piece(_piece_id):
		_piece_id = ""
		_forget_last_step()
	_fill_piece()
	var step := _steps[_selected_index]
	step.refresh_options(_piece_id)
	var info_lines: Array[String] = []
	if not _piece_id.is_empty():
		info_lines = step.describe(_piece_id)
	_fill_labels(_info_box, info_lines)
	_fill_costs(step)
	_update_action_button(step)


## Die alten Affixe blass unter „Vorher“: nur, wenn sich die gewürfelten Affixe geändert haben
## (nicht bei einem Sockel), und erst, wenn sich die alten Zeilen aufgelöst haben (sonst stünden sie
## doppelt da).
func _update_before() -> void:
	var shows_before := false
	var hides_before: Array[WorkbenchShow.Phase] = [
		WorkbenchShow.Phase.DISSOLVE,
		WorkbenchShow.Phase.CORRUPT_INFLOW,
		WorkbenchShow.Phase.CORRUPT_FINALE,
	]
	if _last_plan != null and not hides_before.has(_show.get_phase()):
		var before_rolls: Array = _last_plan.affixes_before.to_dict()["affixes"]
		shows_before = before_rolls != _last_plan.affixes_after.to_dict()["affixes"]
	_before_heading.visible = shows_before
	_before_block.visible = shows_before
	if shows_before:
		_before_block.show_lines(_lines_of(_last_plan.affixes_before))


func _fill_piece() -> void:
	var has_piece := not _piece_id.is_empty()
	_empty_label.visible = not has_piece
	_piece_icon.visible = has_piece
	_piece_info.visible = has_piece
	_piece_mark.visible = false
	if not _show.is_running():
		var lines: Array[GearAffixLine] = []
		if has_piece:
			lines = _current_lines()
		_show_lines_if_changed(lines)
	_update_before()
	if not has_piece:
		return
	var game_content := GameState.game_content
	var entry := GameState.save_data.holdings.find_entry(_piece_id)
	var item := game_content.get_item(entry.item_id) as GridEquipmentItemDef
	var piece := GameState.save_data.meta_progression.gear.get_affixes(_piece_id)
	_piece_icon.show_item(item, true)
	var look := QualityLook.create(
		item,
		ItemQuality.get_tier(GameState.save_data.item_qualities, _piece_id),
		GameState.save_data.item_artwork_effects.get(_piece_id, ""),
		game_content
	)
	_piece_name.text = look.name_text if look != null else item.display_name
	if look != null:
		_piece_name.add_theme_color_override(&"font_color", look.color)
	else:
		_piece_name.remove_theme_color_override(&"font_color")
	_socket_label.visible = game_content.socket_config.socket_slots.has(item.equipment_slot)
	_socket_label.text = ui_config.sockets_format.format(
		{"count": str(piece.socket_count), "max": str(game_content.socket_config.max_sockets)}
	)
	var cap := ItemReforge.get_origin_cap(piece, game_content)
	_origin_label.visible = cap > 0
	_origin_label.text = ui_config.origin_cap_format.format({"tier": str(cap)})
	_corrupted_label.visible = piece.is_corrupted
	_piece_mark.visible = piece.is_corrupted


func _fill_costs(step: WorkbenchStep) -> void:
	var lines: Array[String] = []
	if not _piece_id.is_empty():
		var cost := step.get_cost(_piece_id)
		for item_id in cost:
			(
				lines
				. append(
					(
						ui_config
						. cost_line_format
						. format(
							{
								"name": GameState.game_content.get_item(item_id).display_name,
								"need": str(cost[item_id]),
								"owned": str(GameState.save_data.holdings.count_of(item_id)),
							}
						)
					)
				)
			)
	_cost_heading.visible = not lines.is_empty()
	_fill_labels(_cost_box, lines)


## Die Hauptaktion; gesperrt steht der Grund direkt darüber.
func _update_action_button(step: WorkbenchStep) -> void:
	var reason := ui_config.no_piece_reason
	if not _piece_id.is_empty():
		var check := step.check(_piece_id)
		reason = "" if check.is_ok else check.message
	_action_button.disabled = not reason.is_empty() or _confirm.visible
	_action_button.text = step.get_action_text(_piece_id)
	_reason_label.text = reason
	_reason_label.visible = not reason.is_empty()


func _on_action_pressed() -> void:
	_show.skip()
	if _piece_id.is_empty():
		return
	var step := _steps[_selected_index]
	if step.needs_confirmation(_piece_id):
		_ask(step)
		return
	_run(step)


func _run(step: WorkbenchStep) -> void:
	var had_focus := _action_button.has_focus()
	var old_lines := _current_lines()
	var outcome := step.run(_piece_id)
	if not outcome.is_ok:
		AudioService.play(SoundEvent.Id.UI_DENY)
		_reason_label.text = outcome.message
		_reason_label.visible = true
		return
	if not outcome is ReforgePlan:
		# Auswählen: Die Optionen stehen da, das Stück ist noch unverändert.
		_refresh()
		var reveal := step.get_show_style(null)
		_show.play_pulse(_options_box, reveal.ember, true, reveal.sound)
		_focus_action_if(had_focus)
		return
	var plan := outcome as ReforgePlan
	_last_plan = plan
	_show.clear_marks()
	_result_label.text = step.describe_result(plan)
	_result_label.visible = true
	if plan is ItemCorruptionPlan:
		# Der Ausgang steht erst da, wenn ihn das Schauspiel zeigt.
		_pending_result_text = _result_label.text
		_result_label.text = ""
	_play_show(step, plan, old_lines)
	_refresh()
	_focus_action_if(had_focus)


func _focus_action_if(had_focus: bool) -> void:
	if had_focus and not _action_button.disabled:
		_action_button.grab_focus()


## Das Schauspiel nach dem, was sich geändert hat: Verderben, Qualität, Sockel oder Affixe.
func _play_show(step: WorkbenchStep, plan: ReforgePlan, old_lines: Array[GearAffixLine]) -> void:
	if plan is ItemCorruptionPlan:
		var corruption_plan := plan as ItemCorruptionPlan
		_show.play_corruption(
			_affix_block,
			old_lines,
			_lines_of(plan.affixes_after),
			corruption_plan.result,
			corruption_plan.changed_index
		)
		return
	if plan.changes_quality:
		var quality_config := GameState.game_content.quality_config
		var is_better := plan.quality_after > plan.quality_before
		var sound := SoundEvent.Id.REFORGE_QUALITY_UP
		if plan.quality_after < plan.quality_before:
			sound = SoundEvent.Id.REFORGE_QUALITY_DOWN
		_fill_piece()
		_show.play_pulse(
			_piece_name,
			quality_config.get_tier_def(plan.quality_after).color,
			is_better or plan.quality_after == plan.quality_before,
			sound
		)
		return
	if plan.affixes_after.socket_count != plan.affixes_before.socket_count:
		_fill_piece()
		_show.play_pulse(
			_socket_label, step.action.accent_color, true, SoundEvent.Id.REFORGE_SOCKET_ADDED
		)
		return
	var new_lines := _lines_of(plan.affixes_after)
	var style := step.get_show_style(plan)
	var highlights := _find_highlights(step, new_lines)
	for row_index in highlights.size():
		var is_animated := style.animated_rows.is_empty() or style.animated_rows.has(row_index)
		highlights[row_index] = highlights[row_index] and style.marks_high_tiers and is_animated
	_show.play_reroll(
		_affix_block,
		old_lines,
		new_lines,
		highlights,
		style.animated_rows,
		style.steady_rows,
		style.ember,
		style.sound
	)


## Welche neuen Zeilen ein hohes Tier tragen: höchstens `high_tier_max` oder das beste Tier eines
## Fensters aus mehreren Tiers.
func _find_highlights(step: WorkbenchStep, lines: Array[GearAffixLine]) -> Array[bool]:
	var window: GearTierWindowDef = null
	if step is WorkbenchRerollStep:
		window = (step as WorkbenchRerollStep).get_effective_window()
	var highlights: Array[bool] = []
	for line_index in lines.size():
		var line := lines[line_index]
		var has_tier := line_index > 0 and not line.tier_text.is_empty()
		var is_top := (
			window != null
			and window.best_tier < window.worst_tier
			and line.tier == window.best_tier
		)
		highlights.append(has_tier and (line.tier <= ui_config.high_tier_max or is_top))
	return highlights


## Baut die Zeilen nur neu, wenn sich ihr Text ändert: Die Markierung des letzten Wurfs hängt an
## den Zeilen.
func _show_lines_if_changed(lines: Array[GearAffixLine]) -> void:
	var texts: Array[String] = []
	for line in lines:
		texts.append(" ".join(PackedStringArray([line.text, line.tier_text])).strip_edges())
	if _affix_block.visible == lines.is_empty() or texts != _affix_block.get_row_texts():
		_affix_block.show_lines(lines)
		_show.clear_marks()


func _current_lines() -> Array[GearAffixLine]:
	return _lines_of(GameState.save_data.meta_progression.gear.get_affixes(_piece_id))


## Die Zeilen dieser Werte wie im Infokasten: mit Qualität und Rahmen des Stücks.
func _lines_of(piece: ItemAffixes) -> Array[GearAffixLine]:
	if piece == null:
		return [] as Array[GearAffixLine]
	var quality := ItemQuality.get_tier(GameState.save_data.item_qualities, _piece_id)
	return GearAffixLines.build(
		piece,
		GameState.game_content.gear_affixes,
		GameState.game_content.quality_config.get_stat_factor(quality),
		GameState.get_frame_bonus_of(_piece_id)
	)


func _forget_last_step() -> void:
	_last_plan = null
	_pending_result_text = ""
	_result_label.text = ""
	_result_label.visible = false
	_show.clear_marks()


func _show_pending_result() -> void:
	if _pending_result_text.is_empty():
		return
	_result_label.text = _pending_result_text
	_pending_result_text = ""


## Fragt nach, bevor der Schritt geschieht; der Fokus liegt auf „Abbrechen“.
func _ask(step: WorkbenchStep) -> void:
	_confirm_label.text = step.get_confirmation_text(_piece_id)
	_confirm_button.text = step.get_confirm_button_text()
	_confirm.visible = true
	_action_button.disabled = true
	_cancel_button.grab_focus()


func _on_confirm_pressed() -> void:
	_hide_confirm()
	if not _piece_id.is_empty():
		_run(_steps[_selected_index])
	_action_button.grab_focus()


func _on_cancel_pressed() -> void:
	_hide_confirm()
	_refresh()
	_action_button.grab_focus()


func _hide_confirm() -> void:
	_confirm.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _show.is_running():
		get_viewport().set_input_as_handled()
		_show.skip()
	elif _confirm.visible:
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()


func _fill_labels(box: VBoxContainer, lines: Array[String]) -> void:
	var labels := box.get_children()
	for line_index in maxi(lines.size(), labels.size()):
		if line_index >= lines.size():
			(labels[line_index] as Label).visible = false
			continue
		var label: Label = null
		if line_index < labels.size():
			label = labels[line_index] as Label
		else:
			label = Label.new()
			label.theme_type_variation = &"InventoryTextLabel"
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(label)
		label.text = lines[line_index]
		label.visible = true


func _visible_texts(box: Container) -> Array[String]:
	var texts: Array[String] = []
	for child in box.get_children():
		if child is Label and (child as Label).visible:
			texts.append((child as Label).text)
	return texts
