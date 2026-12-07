class_name WorkbenchHoldStep
extends WorkbenchRerollStep
## „Festhalten“ (PRD Boss-Ressourcen und Unikate 4.1): wie „Neu würfeln“ mit Wahl der Essenz, dazu
## die Wahl des Affixes, der bleibt (samt Tier und Wurf). Kostet zusätzlich 1 Frostsiegel. Im
## Schauspiel bleibt die gehaltene Zeile stehen und glüht eisblau, die übrigen brennen eisblau ab.

var _held_index: int = 0
var _place_list: VBoxContainer = null


func build_options(box: Container) -> void:
	super.build_options(box)
	WorkbenchStepWidgets.add_heading(box, ui_config.hold_heading)
	_place_list = VBoxContainer.new()
	box.add_child(_place_list)


func refresh_options(piece_id: String) -> void:
	super.refresh_options(piece_id)
	var texts := WorkbenchStepWidgets.describe_places(piece_id, _piece_of(piece_id))
	if _held_index >= texts.size():
		_held_index = 0
	WorkbenchStepWidgets.fill_choice_buttons(_place_list, texts, _held_index, select_held)


## Hält den Affix an diesem Platz fest (wie ein Klick).
func select_held(place_index: int) -> void:
	_held_index = place_index
	options_changed.emit()


func get_held_index() -> int:
	return _held_index


## Die Texte der Plätze zum Festhalten (für Tests).
func get_place_texts() -> Array[String]:
	return WorkbenchStepWidgets.get_button_texts(_place_list)


func describe(piece_id: String) -> Array[String]:
	var lines := super.describe(piece_id)
	var places := WorkbenchStepWidgets.describe_places(piece_id, _piece_of(piece_id))
	if _held_index < places.size():
		lines.push_front(ui_config.hold_line_format.format({"affix": places[_held_index]}))
	return lines


func get_cost(piece_id: String) -> Dictionary[String, int]:
	return GameState.get_hold_cost(piece_id, get_selected_essence_id())


func check(piece_id: String) -> Outcome:
	return GameState.check_hold(piece_id, get_selected_essence_id(), _held_index)


func run(piece_id: String) -> Outcome:
	return GameState.hold_and_reroll(piece_id, get_selected_essence_id(), _held_index)


func describe_result(plan: ReforgePlan) -> String:
	var held := plan.affixes_after.affixes[_held_index]
	return ui_config.result_hold_format.format(
		{"affix": WorkbenchStepWidgets.describe_rolled(plan.instance_id, held)}
	)


func get_show_style(plan: ReforgePlan) -> WorkbenchShowStyle:
	var changing: Array[int] = []
	for place_index in plan.affixes_after.affixes.size():
		if place_index != _held_index:
			changing.append(place_index + 1)
	return WorkbenchShowStyle.create(
		action.accent_color, SoundEvent.Id.REFORGE_HOLD, changing, [_held_index + 1] as Array[int]
	)


func _piece_of(piece_id: String) -> ItemAffixes:
	if piece_id.is_empty():
		return null
	return GameState.save_data.meta_progression.gear.get_affixes(piece_id)
