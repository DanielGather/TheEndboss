class_name WorkbenchTransferStep
extends WorkbenchStep
## „Übertragen“ (PRD Boss-Ressourcen und Unikate 4.1): 1 Gebundene Seele setzt einen Affix einer
## Quelle (gleicher Ausrüstungs-Platz) an einen Platz des Stücks in der Werkbank. Die Quelle kommt
## in einen eigenen Platz (Hineinziehen oder Rechtsklick, sobald ein Stück in der Werkbank liegt)
## und zerfällt dabei ohne Rückgabe; die Herkunfts-Grenze des Ziels deckelt das Tier. Vorher steht
## der Affix, wie er am Ziel sitzen wird, und die Werkbank fragt jedes Mal nach.

const ItemIconScene = preload("res://src/ui/item_icon.tscn")

var _source_id: String = ""
var _source_index: int = 0
var _target_index: int = 0
var _slot: WorkbenchPieceSlot = null
var _source_icon: ItemIcon = null
var _source_label: Label = null
var _source_affix_heading: Label = null
var _source_list: VBoxContainer = null
var _target_list: VBoxContainer = null


func build_options(box: Container) -> void:
	WorkbenchStepWidgets.add_heading(box, ui_config.transfer_source_affix_heading)
	_slot = WorkbenchPieceSlot.new()
	_slot.theme_type_variation = &"RecipeIconFrame"
	_slot.custom_minimum_size = Vector2(0.0, 56.0)
	_slot.hover_color = action.accent_color
	_slot.accepts = _accepts_source
	_slot.piece_dropped.connect(select_source)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(row)
	_source_icon = ItemIconScene.instantiate() as ItemIcon
	_source_icon.icon_size_px = 40
	_source_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_source_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_source_icon)
	_source_label = Label.new()
	_source_label.theme_type_variation = &"InventoryTextLabel"
	_source_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_source_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_source_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_source_label)
	box.add_child(_slot)
	WorkbenchStepWidgets.add_heading(box, ui_config.transfer_source_affix_heading)
	_source_affix_heading = box.get_child(box.get_child_count() - 1) as Label
	_source_list = VBoxContainer.new()
	box.add_child(_source_list)
	WorkbenchStepWidgets.add_heading(box, ui_config.transfer_target_heading)
	_target_list = VBoxContainer.new()
	box.add_child(_target_list)


func refresh_options(piece_id: String) -> void:
	if not _source_id.is_empty() and (_source_id == piece_id or not _is_owned_piece(_source_id)):
		_source_id = ""
	var gear := GameState.save_data.meta_progression.gear if GameState.has_game() else null
	var source_texts: Array[String] = []
	var target_texts: Array[String] = []
	if gear != null and not _source_id.is_empty():
		source_texts = WorkbenchStepWidgets.describe_places(
			_source_id, gear.get_affixes(_source_id)
		)
	if gear != null and not piece_id.is_empty():
		target_texts = WorkbenchStepWidgets.describe_places(piece_id, gear.get_affixes(piece_id))
	_source_index = _source_index if _source_index < source_texts.size() else 0
	_target_index = _target_index if _target_index < target_texts.size() else 0
	WorkbenchStepWidgets.fill_choice_buttons(
		_source_list, source_texts, _source_index, select_source_index
	)
	WorkbenchStepWidgets.fill_choice_buttons(
		_target_list, target_texts, _target_index, select_target_index
	)
	_source_affix_heading.visible = not source_texts.is_empty()
	_fill_slot()


## Legt dieses Stück als Quelle dazu (wie Hineinziehen); eins, das nicht passt, bleibt draußen.
func select_source(instance_id: String) -> void:
	if not _accepts_source(instance_id):
		return
	_source_id = instance_id
	_source_index = 0
	options_changed.emit()


func select_source_index(place_index: int) -> void:
	_source_index = place_index
	options_changed.emit()


func select_target_index(place_index: int) -> void:
	_target_index = place_index
	options_changed.emit()


func get_source_id() -> String:
	return _source_id


## Die Texte der Affixe der Quelle und der Plätze des Ziels (für Tests).
func get_place_texts() -> Array[Array]:
	return [
		WorkbenchStepWidgets.get_button_texts(_source_list),
		WorkbenchStepWidgets.get_button_texts(_target_list),
	]


func take_piece(piece_id: String, instance_id: String) -> bool:
	if piece_id.is_empty() or instance_id == piece_id or not _accepts_source(instance_id):
		return false
	select_source(instance_id)
	return true


func describe(piece_id: String) -> Array[String]:
	if _source_id.is_empty():
		return [ui_config.transfer_crumble_text] as Array[String]
	var moved := GameState.get_transferred_affix(piece_id, _source_id, _source_index)
	if moved == null:
		return [ui_config.transfer_crumble_text] as Array[String]
	var lines: Array[String] = [
		ui_config.transfer_preview_format.format(
			{"affix": WorkbenchStepWidgets.describe_rolled(piece_id, moved)}
		)
	]
	var source := GameState.save_data.meta_progression.gear.get_affixes(_source_id)
	var source_tier := source.affixes[_source_index].tier
	if moved.tier != source_tier:
		lines.append(
			ui_config.transfer_capped_format.format(
				{"from": str(source_tier), "to": str(moved.tier)}
			)
		)
	lines.append(ui_config.transfer_crumble_text)
	return lines


func get_cost(_piece_id: String) -> Dictionary[String, int]:
	return BossReforge.get_resource_cost(
		GameState.game_content.reforge_config.transfer_item_id, GameState.game_content
	)


func check(piece_id: String) -> Outcome:
	# Ein Unikat als Ziel nennt seine Sperre gleich, nicht erst nach der Wahl einer Quelle.
	var unique := ItemReforge.check_not_unique(
		GameState.save_data.holdings, piece_id, GameState.game_content
	)
	if not unique.is_ok:
		return unique
	if _source_id.is_empty():
		return Outcome.failure(
			ErrorCodes.WORKBENCH_SELECTION_MISSING, ui_config.transfer_no_source_reason
		)
	return GameState.check_transfer(piece_id, _source_id, _source_index, _target_index)


func run(piece_id: String) -> Outcome:
	return GameState.transfer_affix(piece_id, _source_id, _source_index, _target_index)


func needs_confirmation(_piece_id: String) -> bool:
	return true


func get_confirmation_text(_piece_id: String) -> String:
	return ui_config.transfer_confirm_format.format({"source": _source_name()})


func get_confirm_button_text() -> String:
	return action.display_name


func describe_result(plan: ReforgePlan) -> String:
	var moved := plan.affixes_after.affixes[_target_index]
	return ui_config.result_transfer_format.format(
		{"affix": WorkbenchStepWidgets.describe_rolled(plan.instance_id, moved)}
	)


func get_show_style(_plan: ReforgePlan) -> WorkbenchShowStyle:
	return WorkbenchShowStyle.create(
		action.accent_color, SoundEvent.Id.REFORGE_TRANSFER, [_target_index + 1] as Array[int]
	)


func _accepts_source(instance_id: String) -> bool:
	return _is_owned_piece(instance_id)


func _is_owned_piece(instance_id: String) -> bool:
	if not GameState.has_game() or not GameState.save_data.holdings.has_instance(instance_id):
		return false
	return GameState.save_data.meta_progression.gear.get_affixes(instance_id) != null


func _source_name() -> String:
	var entry := GameState.save_data.holdings.find_entry(_source_id)
	if entry == null:
		return ""
	return GameState.game_content.get_item(entry.item_id).display_name


func _fill_slot() -> void:
	if _slot == null:
		return
	var has_source := not _source_id.is_empty()
	_source_icon.visible = has_source
	_source_label.text = _source_name() if has_source else ui_config.transfer_empty_source_text
	if has_source:
		var entry := GameState.save_data.holdings.find_entry(_source_id)
		_source_icon.show_item(GameState.game_content.get_item(entry.item_id), true)
