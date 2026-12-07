class_name WorkbenchChoiceStep
extends WorkbenchStep
## „Auswählen“ (PRD Boss-Ressourcen und Unikate 4.1): Für den gewählten Affix-Platz schlägt
## 1 Verbotene Seite drei andere Affixe im alten Tier auf. Die Seite ist verbraucht, sobald die
## Optionen dastehen (der `GameState` hält sie nur im Speicher); dann übernimmt die Hauptaktion die
## gewählte Option, oder „Alten Affix behalten“ verwirft sie. Die Optionen erscheinen mit einem
## goldenen Aufleuchten, die übernommene Zeile setzt sich in Gold neu zusammen.

var _place_index: int = 0
var _picked_option: int = -1
var _place_list: VBoxContainer = null
var _options_heading: Label = null
var _option_list: VBoxContainer = null
var _keep_button: Button = null


func build_options(box: Container) -> void:
	WorkbenchStepWidgets.add_heading(box, ui_config.choice_place_heading)
	_place_list = VBoxContainer.new()
	box.add_child(_place_list)
	WorkbenchStepWidgets.add_heading(box, ui_config.choice_options_heading)
	_options_heading = box.get_child(box.get_child_count() - 1) as Label
	_option_list = VBoxContainer.new()
	box.add_child(_option_list)
	_keep_button = Button.new()
	_keep_button.text = ui_config.choice_keep_text
	_keep_button.theme_type_variation = &"SecondaryButton"
	_keep_button.custom_minimum_size = Vector2(0.0, 44.0)
	_keep_button.pressed.connect(keep_old_affix)
	box.add_child(_keep_button)


func refresh_options(piece_id: String) -> void:
	var offer := GameState.get_pending_affix_choice() if GameState.has_game() else null
	var piece: ItemAffixes = null
	if not piece_id.is_empty():
		piece = GameState.save_data.meta_progression.gear.get_affixes(piece_id)
	var place_texts := WorkbenchStepWidgets.describe_places(piece_id, piece)
	if offer != null and offer.instance_id == piece_id:
		_place_index = offer.place_index
	_place_index = _place_index if _place_index < place_texts.size() else 0
	WorkbenchStepWidgets.fill_choice_buttons(_place_list, place_texts, _place_index, select_place)
	for button in _place_list.get_children():
		(button as Button).disabled = offer != null
	var option_texts: Array[String] = []
	if offer == null:
		_picked_option = -1
	elif offer.instance_id == piece_id:
		for option in offer.options:
			option_texts.append(WorkbenchStepWidgets.describe_rolled(offer.instance_id, option))
	WorkbenchStepWidgets.fill_choice_buttons(
		_option_list, option_texts, _picked_option, pick_option
	)
	_options_heading.visible = not option_texts.is_empty()
	# Wartet eine Auswahl an einem anderen Stück, lässt sie sich hier trotzdem verwerfen.
	_keep_button.visible = offer != null


## Wählt den Affix-Platz, für den die Seite aufgeschlagen wird (wie ein Klick).
func select_place(place_index: int) -> void:
	_place_index = place_index
	options_changed.emit()


## Wählt eine der gezeigten Optionen (wie ein Klick); übernommen wird sie mit der Hauptaktion.
func pick_option(option_index: int) -> void:
	_picked_option = option_index
	options_changed.emit()


## Verwirft die gezeigten Optionen; der alte Affix bleibt, die Seite ist verbraucht.
func keep_old_affix() -> void:
	_picked_option = -1
	GameState.keep_old_affix()


## Die Texte der gezeigten Optionen (für Tests).
func get_option_texts() -> Array[String]:
	return WorkbenchStepWidgets.get_button_texts(_option_list)


func describe(piece_id: String) -> Array[String]:
	if _offer_for(piece_id) != null:
		return [ui_config.choice_pending_text] as Array[String]
	var piece := GameState.save_data.meta_progression.gear.get_affixes(piece_id)
	if piece == null or _place_index >= piece.affixes.size():
		return [ui_config.choice_page_text] as Array[String]
	var window := GearTierWindowDef.new()
	var old_tier := piece.affixes[_place_index].tier
	window.best_tier = old_tier
	window.worst_tier = old_tier
	if old_tier == RolledAffix.NO_TIER:
		window = ItemCorruption.get_third_affix_window(piece, GameState.game_content)
	return (
		[
			ui_config.choice_window_format.format({"window": describe_window(window)}),
			ui_config.choice_page_text,
		]
		as Array[String]
	)


func get_cost(piece_id: String) -> Dictionary[String, int]:
	if _offer_for(piece_id) != null:
		return {} as Dictionary[String, int]
	return BossReforge.get_resource_cost(
		GameState.game_content.reforge_config.choice_item_id, GameState.game_content
	)


func check(piece_id: String) -> Outcome:
	if _offer_for(piece_id) == null:
		return GameState.check_affix_choice(piece_id, _place_index)
	if _picked_option < 0:
		return Outcome.failure(
			ErrorCodes.WORKBENCH_SELECTION_MISSING, ui_config.choice_no_pick_reason
		)
	return Outcome.success()


func run(piece_id: String) -> Outcome:
	if _offer_for(piece_id) == null:
		return GameState.reveal_affix_choice(piece_id, _place_index)
	return GameState.pick_affix_choice(_picked_option)


func get_action_text(piece_id: String) -> String:
	if _offer_for(piece_id) != null:
		return ui_config.choice_pick_button_text
	return action.display_name


func describe_result(plan: ReforgePlan) -> String:
	var picked := plan.affixes_after.affixes[_place_index]
	return ui_config.result_choice_format.format(
		{"affix": WorkbenchStepWidgets.describe_rolled(plan.instance_id, picked)}
	)


func get_show_style(plan: ReforgePlan) -> WorkbenchShowStyle:
	if plan == null:
		return WorkbenchShowStyle.create(
			action.accent_color, SoundEvent.Id.REFORGE_CHOICE_REVEAL, [] as Array[int]
		)
	return WorkbenchShowStyle.create(
		action.accent_color, SoundEvent.Id.REFORGE_CHOICE_PICK, [_place_index + 1] as Array[int]
	)


## Die gezeigte Auswahl, wenn sie zu diesem Stück gehört, sonst `null`.
func _offer_for(piece_id: String) -> AffixChoiceOffer:
	var offer := GameState.get_pending_affix_choice()
	if offer == null or offer.instance_id != piece_id:
		return null
	return offer
