class_name ForgeWindowContent
extends StationWindowContent
## Der Inhalt des Fensters einer Schmiede (PRD Inventar 5.3): links die Rezeptliste als Knopf-Spalte
## ("Kupferhut · 3 Barren", gesperrte grau mit "ab Lvl X"), rechts die Fächer (Barren, Zusatz,
## Fertig), darüber die Infozeile und die Chancen in den Farben der Stufen (live nach gewähltem
## Zusatz), darunter die Zusatz-Wahl und die Knöpfe "Barren einfüllen", "Schmieden" und "Fertiges →
## Lager". Gewähltes Rezept und Zusatz sind Zustand der Oberfläche. Die Knöpfe rufen die Aktionen
## des `GameState`; Fehler und Ergebnisse kommen als Kurzmeldung.

## Texte der Knöpfe, Zeilen und Meldungen.
@export var ui_config: ForgeUiConfig

var _selected_recipe_id: String = ""
var _selected_additive_id: String = ""
var _recipe_buttons: Dictionary[String, Button] = {}
var _additive_buttons: Dictionary[String, Button] = {}

@onready var _info_label: Label = %InfoLabel
@onready var _chance_label: RichTextLabel = %ChanceLabel
@onready var _recipes_column: VBoxContainer = %RecipesColumn
@onready var _additive_row: HBoxContainer = %AdditiveRow
@onready var _fill_button: Button = %FillButton
@onready var _forge_button: Button = %ForgeButton
@onready var _empty_button: Button = %EmptyButton


func _ready() -> void:
	_fill_button.text = ui_config.fill_button_text
	_forge_button.text = ui_config.forge_button_text
	_empty_button.text = ui_config.empty_button_text
	_fill_button.pressed.connect(_on_fill_pressed)
	_forge_button.pressed.connect(_on_forge_pressed)
	_empty_button.pressed.connect(_on_empty_pressed)
	_build_recipe_buttons()
	_build_additive_buttons()
	_connect_refresh()
	_refresh()


func _build_recipe_buttons() -> void:
	if not GameState.has_game():
		return
	var recipes: Array[SmithingRecipeDef] = SmithingPanel.sort_recipes_by_level(
		GameState.game_content.smithing_recipes
	)
	var button_group := ButtonGroup.new()
	for recipe in recipes:
		var recipe_button := Button.new()
		recipe_button.toggle_mode = true
		recipe_button.button_group = button_group
		recipe_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		recipe_button.pressed.connect(_on_recipe_pressed.bind(recipe.id))
		_recipes_column.add_child(recipe_button)
		_recipe_buttons[recipe.id] = recipe_button


func _build_additive_buttons() -> void:
	if not GameState.has_game():
		return
	var additive_ids: Array[String] = [""]
	additive_ids.append_array(GameState.game_content.forge_config.get_additive_item_ids())
	var button_group := ButtonGroup.new()
	var label := Label.new()
	label.text = ui_config.additive_label_text
	_additive_row.add_child(label)
	for additive_id in additive_ids:
		var additive_button := Button.new()
		additive_button.toggle_mode = true
		additive_button.button_group = button_group
		additive_button.button_pressed = additive_id == _selected_additive_id
		additive_button.pressed.connect(_on_additive_pressed.bind(additive_id))
		_additive_row.add_child(additive_button)
		_additive_buttons[additive_id] = additive_button


func _refresh() -> void:
	if not GameState.has_game():
		return
	var station_def := _find_station_def()
	if station_def == null:
		station_gone.emit(station_instance_id)
		return

	var game_content := GameState.game_content
	var holdings := GameState.save_data.holdings
	var level := GameState.save_data.skills.smithing.level
	var additive_container_id := _get_container_id(station_def, StationCompartmentDef.Role.ADDITIVE)
	var input_container_id := _get_container_id(station_def, StationCompartmentDef.Role.INPUT)
	var output_container_id := _get_container_id(station_def, StationCompartmentDef.Role.OUTPUT)

	for recipe_id in _recipe_buttons:
		_update_recipe_button(game_content.get_smithing_recipe(recipe_id), level)
	_update_additive_buttons(game_content, holdings.get_container_entries(additive_container_id))
	_info_label.text = _build_info_text(holdings.get_container_entries(input_container_id))
	_chance_label.text = _build_chance_text()
	_update_forge_button()
	_empty_button.disabled = holdings.get_container_entries(output_container_id).is_empty()


func _update_recipe_button(recipe: SmithingRecipeDef, smithing_level: int) -> void:
	var recipe_button := _recipe_buttons[recipe.id]
	var item_name := GameState.game_content.get_item(recipe.output_item_id).display_name
	var is_locked := not Eligibility.meets_level_requirement(smithing_level, recipe.required_level)
	if is_locked:
		recipe_button.text = ui_config.locked_recipe_format.format(
			{"name": item_name, "level": recipe.required_level}
		)
	else:
		recipe_button.text = ui_config.recipe_format.format(
			{"name": item_name, "cost": _build_cost_text(recipe)}
		)
	recipe_button.disabled = is_locked
	recipe_button.set_pressed_no_signal(recipe.id == _selected_recipe_id and not is_locked)


func _update_additive_buttons(
	game_content: GameContent, additive_entries: Array[GridItemEntry]
) -> void:
	for additive_id in _additive_buttons:
		var additive_button := _additive_buttons[additive_id]
		if additive_id.is_empty():
			additive_button.text = ui_config.additive_none_text
			additive_button.set_pressed_no_signal(_selected_additive_id.is_empty())
			continue
		var available := 0
		for additive_entry in additive_entries:
			if additive_entry.item_id == additive_id:
				available += additive_entry.count
		additive_button.text = ui_config.additive_format.format(
			{"name": game_content.get_item(additive_id).display_name, "count": available}
		)
		additive_button.disabled = available == 0
		if available == 0 and _selected_additive_id == additive_id:
			_selected_additive_id = ""
		additive_button.set_pressed_no_signal(_selected_additive_id == additive_id)
	_additive_buttons[""].set_pressed_no_signal(_selected_additive_id.is_empty())


func _build_info_text(input_entries: Array[GridItemEntry]) -> String:
	var recipe := GameState.game_content.get_smithing_recipe(_selected_recipe_id)
	if recipe == null:
		return ui_config.nothing_selected_text
	var item_name := GameState.game_content.get_item(recipe.output_item_id).display_name
	var recipe_text := ui_config.recipe_format.format(
		{"name": item_name, "cost": _build_cost_text(recipe)}
	)
	return ui_config.info_format.format(
		{"recipe": recipe_text, "ingots": _count_items(input_entries)}
	)


func _build_cost_text(recipe: SmithingRecipeDef) -> String:
	var ingot_count := 0
	for recipe_input in recipe.inputs:
		ingot_count += recipe_input.quantity
	return ui_config.cost_format.format({"count": ingot_count})


## Die Chancen aller Stufen beim gewählten Zusatz, jede in der Farbe ihrer Stufe (BBCode); Normal
## ist der Rest, Stufen ohne Chance fehlen.
func _build_chance_text() -> String:
	var game_content := GameState.game_content
	var chances := ForgeCraft.get_chances(game_content.forge_config, _selected_additive_id)
	var rest := 1.0
	for tier in chances:
		rest -= chances[tier]
	var parts: Array[String] = [_build_chance_part(ItemQuality.Tier.NORMAL, maxf(rest, 0.0))]
	for tier in chances:
		if chances[tier] > 0.0:
			parts.append(_build_chance_part(tier, chances[tier]))
	return ui_config.chance_separator.join(parts)


func _build_chance_part(tier: ItemQuality.Tier, chance: float) -> String:
	var tier_def := GameState.game_content.quality_config.get_tier_def(tier)
	var percent := String.num(chance * 100.0, 1).trim_suffix(".0") + " %"
	var text := ui_config.chance_format.format(
		{"quality": tier_def.display_name, "percent": percent}
	)
	return "[color=#%s]%s[/color]" % [tier_def.color.to_html(false), text]


func _update_forge_button() -> void:
	if _selected_recipe_id.is_empty():
		_forge_button.disabled = true
		return
	_forge_button.disabled = not (
		GameState.check_forge(station_instance_id, _selected_recipe_id, _selected_additive_id).is_ok
	)


func _on_recipe_pressed(recipe_id: String) -> void:
	_selected_recipe_id = recipe_id
	_refresh()


func _on_additive_pressed(additive_id: String) -> void:
	_selected_additive_id = additive_id
	_refresh()


func _on_fill_pressed() -> void:
	var outcome := GameState.fill_forge_with_ingots(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.filled_format % (outcome as BulkTransferPlan).moved_count)


func _on_forge_pressed() -> void:
	var level_before := CraftingSounds.read_skill_level(Skills.SkillType.SMITHING)
	var outcome := GameState.forge_in_forge(
		station_instance_id, _selected_recipe_id, _selected_additive_id
	)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	var forge_result := outcome as ForgeResult
	CraftingSounds.play_success(
		forge_result.tier,
		GameState.game_content.quality_config.craft_flash_min_tier,
		level_before,
		CraftingSounds.read_skill_level(Skills.SkillType.SMITHING)
	)
	var recipe := GameState.game_content.get_smithing_recipe(_selected_recipe_id)
	var item_name := GameState.game_content.get_item(recipe.output_item_id).display_name
	if forge_result.tier == ItemQuality.Tier.NORMAL:
		toast_requested.emit(ui_config.forged_normal_format.format({"item": item_name}))
		return
	var tier_name := (
		GameState.game_content.quality_config.get_tier_def(forge_result.tier).display_name
	)
	toast_requested.emit(ui_config.forged_format.format({"item": item_name, "quality": tier_name}))


func _on_empty_pressed() -> void:
	var outcome := GameState.empty_forge_output(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.emptied_format % (outcome as BulkTransferPlan).moved_count)


func _report_failure(outcome: Outcome) -> void:
	CraftingSounds.play_failure()
	if outcome.code == ErrorCodes.FORGE_OUTPUT_FULL:
		toast_requested.emit(ui_config.output_full_text)
		return
	toast_requested.emit(outcome.message)
