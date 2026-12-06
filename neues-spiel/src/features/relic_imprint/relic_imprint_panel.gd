class_name RelicImprintPanel
extends VBoxContainer
## Das Fenster „Prägen“ des Juweliers (PRD_Sockel_Praegen 6): links die Items mit Sockeln (aktives
## Raster und Lager, Schalter „nur mit freiem Sockel“), in der Mitte die Relikte im Lager (nicht
## passende mit Grund), rechts das gewählte Item mit seinen Sockeln (je geprägtes Relikt
## „Überprägen“, „Umprägen…“, „Leeren“) und der Knopf „Prägen“ mit Kosten und XP. Überprägen und
## Leeren fragen nach („… wird dabei zerstört“). Beim Umprägen wählt man danach das Ziel-Item links.
## Unten die Regeln aus den Configs. Es entscheidet nichts: Prüfen und Ausführen macht der
## `GameState`. Texte aus der `RelicImprintConfig`.
##
## PRD GUI-Untermenüs P13: Das Fenster steht in einem `UiModal` (Titel und ✕ im Kopf); oben rechts
## der Enzyklopädie-Knopf (Seite Relikte). Ohne Wahl ist das erste Item mit freiem Sockel
## vorgewählt. „Prägen“ steht unten in der Detailspalte und nennt gesperrt den Grund darüber. Die
## Tastatur steht immer auf dem nächsten Schritt (Prägen, sonst Relikt, sonst Item); die Rückfrage
## fokussiert „Abbrechen“, Esc schließt sie. Die Dev-Knöpfe stehen eingeklappt ganz unten.

## Kein Sockel gewählt (Überprägen, Umprägen).
const NO_INDEX: int = -1

var _selected_item_id: String = ""
var _selected_relic_id: String = ""
var _overwrite_index: int = NO_INDEX
var _remint_index: int = NO_INDEX
var _remint_target_id: String = ""
var _confirmed_action: Callable = Callable()
## Die Knöpfe der Listen für den Fokus (nach jedem Neuaufbau neu).
var _selected_item_button: Button = null
var _selected_relic_button: Button = null
var _first_fitting_relic_button: Button = null

@onready var _encyclopedia_button: Button = %EncyclopediaButton
@onready var _items_heading: Label = %ItemsHeading
@onready var _free_only_check: CheckBox = %FreeOnlyCheck
@onready var _item_list: VBoxContainer = %ItemList
@onready var _relics_heading: Label = %RelicsHeading
@onready var _relic_list: VBoxContainer = %RelicList
@onready var _detail_name: Label = %DetailName
@onready var _socket_rows: VBoxContainer = %SocketRows
@onready var _hint_label: Label = %HintLabel
@onready var _block_label: Label = %BlockLabel
@onready var _imprint_button: Button = %ImprintButton
@onready var _confirm: VBoxContainer = %Confirm
@onready var _confirm_label: Label = %ConfirmLabel
@onready var _confirm_button: Button = %ConfirmButton
@onready var _cancel_button: Button = %CancelButton
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _debug_box: VBoxContainer = %DebugBox
@onready var _dev_toggle: Button = %DevToggle
@onready var _dev_row: HBoxContainer = %DevRow
@onready var _dev_free_check: CheckBox = %DevFreeCheck
@onready var _dev_clear_button: Button = %DevClearButton
@onready var _rules_label: Label = %RulesLabel


func _ready() -> void:
	var config := _config()
	_items_heading.text = config.items_heading.to_upper()
	_relics_heading.text = config.relics_heading.to_upper()
	_free_only_check.text = config.free_only_text
	_confirm_button.text = config.confirm_button_text
	_cancel_button.text = config.cancel_button_text
	_dev_free_check.text = config.dev_free_text
	_dev_clear_button.text = config.dev_clear_all_text
	_dev_toggle.text = config.dev_toggle_text
	_debug_box.visible = OS.is_debug_build()
	_dev_toggle.toggled.connect(func(is_open: bool) -> void: _dev_row.visible = is_open)
	_rules_label.text = _build_rules_text()
	_free_only_check.toggled.connect(func(_on: bool) -> void: refresh())
	_imprint_button.pressed.connect(_on_imprint_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_cancel_button.pressed.connect(_on_cancel_pressed)
	_dev_free_check.toggled.connect(func(_on: bool) -> void: refresh())
	_dev_clear_button.pressed.connect(_on_dev_clear_pressed)
	GameState.grid_changed.connect(refresh)
	GameState.relics_changed.connect(refresh)
	GameState.inventory_changed.connect(refresh)
	refresh()


## Wählt dieses Item (wie ein Klick in der Liste).
func select_item(instance_id: String) -> void:
	if _remint_index != NO_INDEX:
		_remint_target_id = instance_id
	else:
		_selected_item_id = instance_id
		_overwrite_index = NO_INDEX
	_feedback_label.text = ""
	_hide_confirm()
	refresh()
	grab_start_focus()


## Wählt dieses Relikt aus dem Lager (wie ein Klick in der Liste).
func select_relic(instance_id: String) -> void:
	_selected_relic_id = instance_id
	_feedback_label.text = ""
	_hide_confirm()
	refresh()
	grab_start_focus()


## Setzt die Tastatur auf den nächsten Schritt: „Prägen“, wenn es geht, sonst das gewählte oder
## erste passende Relikt (nur mit gewähltem Item), sonst das gewählte Item, sonst den
## Enzyklopädie-Knopf (P13, G5).
func grab_start_focus() -> void:
	if not is_visible_in_tree():
		return
	var candidates: Array[Button] = []
	if _imprint_button.visible and not _imprint_button.disabled:
		candidates.append(_imprint_button)
	if _remint_index == NO_INDEX and not _selected_item_id.is_empty():
		candidates.append_array([_selected_relic_button, _first_fitting_relic_button])
	candidates.append_array([_selected_item_button, _encyclopedia_button])
	for candidate in candidates:
		if candidate != null and candidate.is_inside_tree():
			candidate.grab_focus()
			return


## Liest den Stand neu und baut die drei Spalten.
func refresh() -> void:
	if not GameState.has_game():
		return
	_drop_vanished_selection()
	if _selected_item_id.is_empty():
		_selected_item_id = _first_holder_with_free_socket()
	_fill_items()
	_fill_relics()
	_fill_detail()


## Das gewählte Item oder die gewählte Fassung (leer, wenn es keines gibt).
func get_selected_item_id() -> String:
	return _selected_item_id


## Die Texte der Item-Liste (für Tests).
func get_item_texts() -> Array[String]:
	return _texts_of(_item_list)


## Die Texte der Relikt-Liste (für Tests).
func get_relic_texts() -> Array[String]:
	return _texts_of(_relic_list)


func get_imprint_button() -> Button:
	return _imprint_button


func _config() -> RelicImprintConfig:
	return GameState.game_content.relic_imprint


func _is_free() -> bool:
	return OS.is_debug_build() and _dev_free_check.button_pressed


func _drop_vanished_selection() -> void:
	var holdings := GameState.save_data.holdings
	if not _holder_exists(_selected_item_id):
		_selected_item_id = ""
		_overwrite_index = NO_INDEX
		_remint_index = NO_INDEX
	if holdings.find_entry(_selected_relic_id) == null:
		_selected_relic_id = ""
	if not _holder_exists(_remint_target_id):
		_remint_target_id = ""


## Das erste Item (sonst die erste Fassung) mit freiem Sockel, sonst das erste mit Sockeln (G7).
func _first_holder_with_free_socket() -> String:
	var first_holder := ""
	for holder in _holder_ids():
		var sockets := _sockets_of_id(holder)
		if sockets.get_free() > 0:
			return holder
		if first_holder.is_empty():
			first_holder = holder
	return first_holder


## Alle Träger in der Reihenfolge der Liste: Items mit Sockeln, dann die gezeigten Fassungen.
func _holder_ids() -> Array[String]:
	var holders: Array[String] = []
	for grid_entry in GameState.save_data.get_all_grid_entries():
		var sockets := _sockets_of(grid_entry)
		if sockets != null and (sockets.count > 0 or not sockets.minted.is_empty()):
			holders.append(grid_entry.instance_id)
	var tree_config := GameState.game_content.passive_tree
	if tree_config == null:
		return holders
	var allocated := GameState.get_allocated_passive_nodes()
	for socket in tree_config.sockets:
		var holder := TreeSockets.holder_id(socket.id)
		if TreeSockets.is_allocated(holder, allocated):
			holders.append(holder)
	return holders


## Ein Knopf einer Liste; der Text bricht um, statt das Fenster zu verbreitern (G9).
func _list_button(text: String, is_pressed: bool) -> Button:
	var list_button := Button.new()
	list_button.toggle_mode = true
	list_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	list_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list_button.text = text
	list_button.button_pressed = is_pressed
	return list_button


func _fill_items() -> void:
	_clear(_item_list)
	_selected_item_button = null
	var game_content := GameState.game_content
	for grid_entry in GameState.save_data.get_all_grid_entries():
		var sockets := _sockets_of(grid_entry)
		if sockets == null or (sockets.count == 0 and sockets.minted.is_empty()):
			continue
		if _free_only_check.button_pressed and sockets.get_free() == 0:
			continue
		var item_button := _list_button(
			"%s  %s" % [_item_name(grid_entry), _pip_text(sockets)],
			(
				grid_entry.instance_id == _selected_item_id
				or grid_entry.instance_id == _remint_target_id
			)
		)
		if item_button.button_pressed:
			_selected_item_button = item_button
		item_button.pressed.connect(select_item.bind(grid_entry.instance_id))
		_item_list.add_child(item_button)
	_fill_tree_sockets()
	if _item_list.get_child_count() == 0:
		_item_list.add_child(_dim_label(_config().no_items_text))
	_hint_label.visible = _remint_index != NO_INDEX
	if _remint_index != NO_INDEX:
		var source := _sockets_of_id(_selected_item_id)
		_hint_label.text = _config().remint_hint_format.format(
			{"relic": SocketPips.describe_minted(source.minted[_remint_index], game_content)}
		)


## Die Fassungen des Passivbaums stehen unter den Items (PRD Stäbe/Runen/Passivbaum 7.7): jede
## vergebene, dazu jede, die noch ein Relikt trägt.
func _fill_tree_sockets() -> void:
	var tree_config := GameState.game_content.passive_tree
	if tree_config == null:
		return
	var allocated := GameState.get_allocated_passive_nodes()
	for socket in tree_config.sockets:
		var holder := TreeSockets.holder_id(socket.id)
		var sockets := _sockets_of_id(holder)
		var is_allocated := TreeSockets.is_allocated(holder, allocated)
		if not is_allocated and sockets.minted.is_empty():
			continue
		if _free_only_check.button_pressed and (not is_allocated or sockets.get_free() == 0):
			continue
		var socket_button := _list_button(
			"%s  %s" % [_holder_name(holder), _pip_text(sockets)],
			holder == _selected_item_id or holder == _remint_target_id
		)
		if socket_button.button_pressed:
			_selected_item_button = socket_button
		socket_button.pressed.connect(select_item.bind(holder))
		_item_list.add_child(socket_button)


func _fill_relics() -> void:
	_clear(_relic_list)
	_selected_relic_button = null
	_first_fitting_relic_button = null
	var game_content := GameState.game_content
	var relics := GameState.get_relics()
	for grid_entry in GameState.save_data.get_all_grid_entries():
		var relic_item := game_content.get_item(grid_entry.item_id) as RelicItemDef
		if relic_item == null:
			continue
		var rolls_t: PackedFloat32Array = relics.relic_rolls.get(
			grid_entry.instance_id, PackedFloat32Array()
		)
		var relic_button := _list_button(
			relic_item.display_name, grid_entry.instance_id == _selected_relic_id
		)
		if not relic_item.relic.rolls.is_empty():
			relic_button.text += (
				" · "
				+ game_content.relics.visual.format_roll_quality(
					relic_item.relic.roll_quality(rolls_t)
				)
			)
		relic_button.tooltip_text = "\n".join(
			RelicLook.describe_lines(relic_item.relic, rolls_t, game_content)
		)
		relic_button.add_theme_color_override(
			&"font_color", game_content.relics.visual.get_tier_color(relic_item.relic.tier)
		)
		var reason := _misfit_reason(grid_entry.instance_id, relic_item.relic)
		if not reason.is_empty():
			relic_button.text += " (%s)" % reason
			relic_button.disabled = true
		elif _first_fitting_relic_button == null:
			_first_fitting_relic_button = relic_button
		if relic_button.button_pressed:
			_selected_relic_button = relic_button
		relic_button.pressed.connect(select_relic.bind(grid_entry.instance_id))
		_relic_list.add_child(relic_button)
	if _relic_list.get_child_count() == 0:
		_relic_list.add_child(_dim_label(_config().no_relics_text))


## Grund, warum dieses Relikt nicht auf das gewählte Item passt; leer, wenn es passt oder nichts
## gewählt ist.
func _misfit_reason(relic_instance_id: String, relic: RelicDef) -> String:
	if _selected_item_id.is_empty() or _remint_index != NO_INDEX:
		return ""
	var check := GameState.check_imprint_relic(
		_selected_item_id, relic_instance_id, _overwrite_index, true
	)
	if check.code == ErrorCodes.RELIC_TOO_LARGE_FOR_TREE_SOCKET:
		return GameState.game_content.passive_tree.socket_only_small_text
	if check.code != ErrorCodes.RELIC_IMPRINT_NO_SOCKET:
		return ""
	var needs_format := CountText.pick(
		relic.socket_cost(), _config().needs_sockets_one_format, _config().needs_sockets_format
	)
	return needs_format.format({"count": str(relic.socket_cost())})


func _fill_detail() -> void:
	_clear(_socket_rows)
	var sockets := _sockets_of_id(_selected_item_id)
	_imprint_button.visible = sockets != null
	if sockets == null:
		_detail_name.text = ""
		_block_label.visible = false
		_dev_clear_button.disabled = true
		return
	_dev_clear_button.disabled = false
	_detail_name.text = _holder_name(_selected_item_id)
	for line in SocketPips.build_lines(sockets, GameState.game_content):
		_socket_rows.add_child(_dim_label(line))
	for index in sockets.minted.size():
		_socket_rows.add_child(_build_socket_row(sockets, index))
	_update_action_button()


## Ein geprägtes Relikt: oben sein Name, darunter die drei Knöpfe (so bleibt der Name lesbar,
## auch wenn die Spalte schmal ist; P13, G9).
func _build_socket_row(sockets: ItemSockets, index: int) -> VBoxContainer:
	var config := _config()
	var socket_box := VBoxContainer.new()
	var name_label := Label.new()
	name_label.text = SocketPips.describe_minted(sockets.minted[index], GameState.game_content)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	socket_box.add_child(name_label)
	var row := HBoxContainer.new()
	socket_box.add_child(row)
	var overwrite_button := Button.new()
	overwrite_button.text = config.overwrite_button_text
	overwrite_button.toggle_mode = true
	overwrite_button.button_pressed = _overwrite_index == index
	overwrite_button.theme_type_variation = &"SecondaryButton"
	overwrite_button.pressed.connect(_on_overwrite_pressed.bind(index))
	row.add_child(overwrite_button)
	var remint_button := Button.new()
	remint_button.text = config.remint_button_text
	remint_button.toggle_mode = true
	remint_button.button_pressed = _remint_index == index
	remint_button.theme_type_variation = &"SecondaryButton"
	remint_button.pressed.connect(_on_remint_pressed.bind(index))
	row.add_child(remint_button)
	var clear_button := Button.new()
	clear_button.text = config.clear_button_text
	clear_button.theme_type_variation = &"SecondaryButton"
	clear_button.pressed.connect(_on_clear_pressed.bind(index))
	row.add_child(clear_button)
	return socket_box


## Der Knopf unter den Sockeln: Prägen (mit Kosten und XP) oder beim Umprägen das Ziel.
func _update_action_button() -> void:
	var config := _config()
	var game_content := GameState.game_content
	if _remint_index != NO_INDEX:
		var remint_check := GameState.check_remint_relic(
			_selected_item_id, _remint_index, _remint_target_id, _is_free()
		)
		var has_target := _holder_exists(_remint_target_id)
		_imprint_button.text = (
			config
			. remint_confirm_format
			. format(
				{
					"item": _holder_name(_remint_target_id) if has_target else "…",
					"cost": _cost_text(remint_check),
				}
			)
		)
		_imprint_button.disabled = not remint_check.is_ok
		_imprint_button.tooltip_text = "" if remint_check.is_ok else remint_check.message
		# Ohne Ziel sagt der Hinweis oben, was zu tun ist.
		_show_block_reason("" if not has_target else _imprint_button.tooltip_text)
		return
	var check := GameState.check_imprint_relic(
		_selected_item_id, _selected_relic_id, _overwrite_index, _is_free()
	)
	var xp := 0
	var relic_entry := GameState.save_data.holdings.find_entry(_selected_relic_id)
	if relic_entry != null:
		var relic := game_content.relics.get_relic(relic_entry.item_id)
		xp = config.get_imprint_xp(relic.tier) if relic != null else 0
	_imprint_button.text = config.imprint_button_format.format(
		{"cost": _cost_text(check), "xp": str(xp)}
	)
	_imprint_button.disabled = not check.is_ok
	_imprint_button.tooltip_text = "" if check.is_ok else check.message
	if relic_entry == null:
		_imprint_button.text = config.imprint_button_text
		_imprint_button.tooltip_text = config.choose_relic_text
	_show_block_reason(_imprint_button.tooltip_text)


## Der Grund, warum „Prägen“ gesperrt ist, direkt über dem Knopf (G6); leer = keiner.
func _show_block_reason(reason: String) -> void:
	_block_label.text = reason
	_block_label.visible = not reason.is_empty()


func _cost_text(check: Outcome) -> String:
	var plan := check as RelicImprintPlan
	if plan == null:
		return "…"
	return _config().format_cost(plan.cost, GameState.game_content)


func _on_imprint_pressed() -> void:
	if _remint_index != NO_INDEX:
		_report(
			GameState.remint_relic(_selected_item_id, _remint_index, _remint_target_id, _is_free())
		)
		_remint_index = NO_INDEX
		_remint_target_id = ""
		refresh()
		grab_start_focus()
		return
	if _overwrite_index == NO_INDEX:
		_imprint()
		return
	var sockets := _sockets_of(GameState.save_data.holdings.find_entry(_selected_item_id))
	_ask(sockets.minted[_overwrite_index], _imprint)


func _imprint() -> void:
	_report(
		GameState.imprint_relic(_selected_item_id, _selected_relic_id, _overwrite_index, _is_free())
	)
	_overwrite_index = NO_INDEX
	refresh()
	grab_start_focus()


func _on_overwrite_pressed(index: int) -> void:
	_overwrite_index = NO_INDEX if _overwrite_index == index else index
	_remint_index = NO_INDEX
	refresh()
	grab_start_focus()


func _on_remint_pressed(index: int) -> void:
	_remint_index = NO_INDEX if _remint_index == index else index
	_remint_target_id = ""
	_overwrite_index = NO_INDEX
	refresh()
	grab_start_focus()


func _on_clear_pressed(index: int) -> void:
	var sockets := _sockets_of_id(_selected_item_id)
	_ask(
		sockets.minted[index],
		func() -> void:
			_report(GameState.clear_relic_socket(_selected_item_id, index))
			refresh()
			grab_start_focus()
	)


func _on_dev_clear_pressed() -> void:
	while not GameState.get_relics().get_sockets(_selected_item_id).is_empty():
		if not GameState.clear_relic_socket(_selected_item_id, 0).is_ok:
			break
	refresh()


## Fragt nach, bevor dieses Relikt zerstört wird.
func _ask(minted: MintedRelic, action: Callable) -> void:
	var relic := GameState.game_content.relics.get_relic(minted.relic_id)
	var relic_text := minted.relic_id
	if relic != null:
		relic_text = relic.display_name
		if not relic.rolls.is_empty():
			relic_text += (
				" (%s)"
				% GameState.game_content.relics.visual.format_roll_quality(
					relic.roll_quality(minted.rolls_t)
				)
			)
	_confirm_label.text = _config().destroy_confirm_format.format({"relic": relic_text})
	_confirmed_action = action
	_confirm.visible = true
	_cancel_button.grab_focus()


func _on_confirm_pressed() -> void:
	var action := _confirmed_action
	_hide_confirm()
	if action.is_valid():
		action.call()


## Verwirft eine offene Rückfrage (beim Schließen des Fensters), ohne etwas zu zerstören.
func drop_question() -> void:
	_hide_confirm()


func _on_cancel_pressed() -> void:
	_hide_confirm()
	grab_start_focus()


## Esc schließt zuerst die Rückfrage; danach schließt es das Fenster (`UiModal`).
func _unhandled_input(event: InputEvent) -> void:
	if not _confirm.visible or not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	_on_cancel_pressed()


func _hide_confirm() -> void:
	_confirm.visible = false
	_confirmed_action = Callable()


func _report(outcome: Outcome) -> void:
	_feedback_label.text = "" if outcome.is_ok else outcome.message
	AudioService.play(SoundEvent.Id.CRAFT_DONE if outcome.is_ok else SoundEvent.Id.UI_DENY)


## Gibt es diesen Träger (ein Item oder eine Fassung des Passivbaums)?
func _holder_exists(holder_id: String) -> bool:
	return _sockets_of_id(holder_id) != null


## Die Sockel eines Trägers: eines Items oder einer Fassung des Passivbaums; `null` ohne Träger.
func _sockets_of_id(holder_id: String) -> ItemSockets:
	if TreeSockets.is_holder(holder_id):
		return TreeSockets.sockets_of(holder_id, GameState.get_relics(), GameState.game_content)
	return _sockets_of(GameState.save_data.holdings.find_entry(holder_id))


## Der Name eines Trägers für Listen und Knöpfe.
func _holder_name(holder_id: String) -> String:
	if not TreeSockets.is_holder(holder_id):
		return _item_name(GameState.save_data.holdings.find_entry(holder_id))
	var tree_config := GameState.game_content.passive_tree
	var socket_name := tree_config.describe_socket(holder_id.trim_prefix(TreeSockets.HOLDER_PREFIX))
	if TreeSockets.is_allocated(holder_id, GameState.get_allocated_passive_nodes()):
		return socket_name
	return socket_name + tree_config.socket_unallocated_suffix


func _sockets_of(grid_entry: GridItemEntry) -> ItemSockets:
	if grid_entry == null:
		return null
	var item := GameState.game_content.get_item(grid_entry.item_id)
	if not item is GridEquipmentItemDef:
		return null
	return ItemSockets.of(
		grid_entry.instance_id,
		item,
		ItemQuality.get_tier(GameState.save_data.item_qualities, grid_entry.instance_id),
		GameState.get_relics(),
		GameState.game_content,
		GameState.save_data.meta_progression.get_extra_sockets(grid_entry.instance_id),
		GameState.save_data.meta_progression.gear
	)


## Name des Items mit Qualität („Kupferring (Meisterwerk)“).
func _item_name(grid_entry: GridItemEntry) -> String:
	var item := GameState.game_content.get_item(grid_entry.item_id) as GridEquipmentItemDef
	var look := QualityLook.create(
		item,
		ItemQuality.get_tier(GameState.save_data.item_qualities, grid_entry.instance_id),
		"",
		GameState.game_content
	)
	return look.name_text if look != null else item.display_name


func _pip_text(sockets: ItemSockets) -> String:
	var visual := GameState.game_content.relics.visual
	var used := mini(sockets.get_used(), sockets.count)
	var free_mark := visual.socket_free_text.left(1)
	return visual.socket_filled_mark.repeat(used) + free_mark.repeat(sockets.count - used)


func _build_rules_text() -> String:
	var config := _config()
	var socket_config := GameState.game_content.socket_config
	var socket_rule := (
		config
		. socket_rule_format
		. format(
			{
				"normal": str(socket_config.get_for_quality(ItemQuality.Tier.NORMAL)),
				"masterwork": str(socket_config.get_for_quality(ItemQuality.Tier.MASTERWORK)),
			}
		)
	)
	return config.rules_format.format({"sockets": socket_rule})


func _dim_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = &"DimLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _texts_of(container: Container) -> Array[String]:
	var texts: Array[String] = []
	for child in container.get_children():
		if child is Button:
			texts.append((child as Button).text)
		elif child is Label:
			texts.append((child as Label).text)
	return texts
