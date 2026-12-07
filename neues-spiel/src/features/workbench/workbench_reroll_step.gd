class_name WorkbenchRerollStep
extends WorkbenchStep
## „Neu würfeln“ (PRD Item-Umschmieden 4): Die Werkbank zeigt die sechs Essenzen mit Vorrat und dem
## Fenster, das sie auf diesem Stück hätten (nach der Herkunfts-Grenze), dazu die Chancen je Tier.
## Gewählt ist anfangs die kleinste Essenz im Besitz; danach bleibt die Wahl, auch wenn der Vorrat
## leer wird (der Knopf nennt dann den Grund).

var _selected_essence_id: String = ""
var _options: Array[ReforgeEssenceOption] = []
var _buttons: Array[Button] = []
var _button_group: ButtonGroup = ButtonGroup.new()
var _grid: GridContainer = null


func build_options(box: Container) -> void:
	var heading := Label.new()
	heading.text = ui_config.essence_heading.to_upper()
	heading.theme_type_variation = &"SectionHeadingLabel"
	box.add_child(heading)
	_grid = GridContainer.new()
	_grid.columns = ui_config.essence_columns
	box.add_child(_grid)
	_buttons.clear()
	for essence in GameState.game_content.essence_config.essences:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = _button_group
		button.theme_type_variation = &"SecondaryButton"
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(select_essence.bind(essence.item_id))
		_grid.add_child(button)
		_buttons.append(button)


func refresh_options(piece_id: String) -> void:
	_options = (
		GameState.get_reroll_options(piece_id) if not piece_id.is_empty() else _options_none()
	)
	if _find_option(_selected_essence_id) == null:
		_selected_essence_id = _first_owned_essence()
	var essences := GameState.game_content.essence_config.essences
	for index in _buttons.size():
		var button := _buttons[index]
		var option := _find_option(essences[index].item_id)
		button.disabled = option == null
		button.text = _describe_option(essences[index].item_id, option)
		button.set_pressed_no_signal(essences[index].item_id == _selected_essence_id)
		button.tooltip_text = GameState.game_content.get_item(essences[index].item_id).display_name


## Wählt diese Essenz (wie ein Klick).
func select_essence(essence_item_id: String) -> void:
	_selected_essence_id = essence_item_id
	for index in _buttons.size():
		var item_id := GameState.game_content.essence_config.essences[index].item_id
		_buttons[index].set_pressed_no_signal(item_id == essence_item_id)
	options_changed.emit()


func get_selected_essence_id() -> String:
	return _selected_essence_id


## Die Texte der Essenz-Knöpfe von klein nach groß (für Tests).
func get_option_texts() -> Array[String]:
	var texts: Array[String] = []
	for button in _buttons:
		texts.append(button.text)
	return texts


func describe(_piece_id: String) -> Array[String]:
	var option := _find_option(_selected_essence_id)
	if option == null:
		return [] as Array[String]
	var lines: Array[String] = [
		ui_config.window_format.format({"window": describe_window(option.effective_window)})
	]
	if option.is_capped():
		lines.append(
			ui_config.capped_format.format({"essence": describe_window(option.essence_window)})
		)
	var parts := PackedStringArray()
	var chances := option.get_tier_chances(
		GameState.game_content.reforge_config.better_tier_weight_factor
	)
	for tier in chances:
		parts.append(
			ui_config.tier_chance_part_format.format(
				{"tier": str(tier), "percent": format_percent(chances[tier])}
			)
		)
	lines.append(
		ui_config.tier_chances_format.format({"chances": ui_config.chance_separator.join(parts)})
	)
	return lines


func get_cost(piece_id: String) -> Dictionary[String, int]:
	return GameState.get_reroll_cost(piece_id, _selected_essence_id)


func check(piece_id: String) -> Outcome:
	return GameState.check_reroll(piece_id, _selected_essence_id)


func run(piece_id: String) -> Outcome:
	return GameState.reroll_affixes(piece_id, _selected_essence_id)


func describe_result(_plan: ReforgePlan) -> String:
	return ui_config.result_reroll_text


## Das wirksame Fenster der gewählten Essenz (für die Markierung eines hohen Tiers), oder `null`.
func get_effective_window() -> GearTierWindowDef:
	var option := _find_option(_selected_essence_id)
	return option.effective_window if option != null else null


func _describe_option(essence_item_id: String, option: ReforgeEssenceOption) -> String:
	var essence := GameState.game_content.get_item(essence_item_id)
	var window_text := describe_window(_essence_def(essence_item_id).get_tier_window())
	var owned := GameState.save_data.holdings.count_of(essence_item_id)
	if option != null:
		window_text = describe_window(option.effective_window)
		owned = option.owned_count
	return ui_config.essence_option_format.format(
		{"name": essence.short_name, "window": window_text, "owned": str(owned)}
	)


func _essence_def(essence_item_id: String) -> EssenceDef:
	for essence in GameState.game_content.essence_config.essences:
		if essence.item_id == essence_item_id:
			return essence
	return null


func _find_option(essence_item_id: String) -> ReforgeEssenceOption:
	for option in _options:
		if option.essence_item_id == essence_item_id:
			return option
	return null


## Die kleinste Essenz im Besitz, sonst die kleinste überhaupt (oder "" ohne Stück).
func _first_owned_essence() -> String:
	for option in _options:
		if option.owned_count > 0:
			return option.essence_item_id
	return _options[0].essence_item_id if not _options.is_empty() else ""


func _options_none() -> Array[ReforgeEssenceOption]:
	return [] as Array[ReforgeEssenceOption]
