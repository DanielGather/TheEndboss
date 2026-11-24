class_name BulkSalvageContent
extends VBoxContainer
## Der Inhalt des Fensters "Einschmelzen" (PRD Einschmelzen 3.4): bis zu welcher Qualität, ob
## verbesserte Stücke mitgehen, die Vorschau (Zahl der Stücke und Ertrag) und "Einschmelzen" mit
## Rückfrage. Welche Stücke es sind, entscheidet `ItemSalvage.find_bulk_candidates` über
## `GameState`; das Fenster hält nur die Wahl der Oberfläche. Texte: `SalvageUiConfig`.

## Texte des Einschmelzens.
@export var ui_config: SalvageUiConfig

@onready var _tier_label: Label = %TierLabel
@onready var _tier_option: OptionButton = %TierOption
@onready var _include_upgraded_check: CheckBox = %IncludeUpgradedCheck
@onready var _never_label: Label = %NeverLabel
@onready var _preview_label: Label = %PreviewLabel
@onready var _salvage_button: Button = %SalvageButton
@onready var _confirm_box: VBoxContainer = %ConfirmBox
@onready var _confirm_label: Label = %ConfirmLabel
@onready var _confirm_button: Button = %ConfirmButton
@onready var _cancel_button: Button = %CancelButton
@onready var _result_label: Label = %ResultLabel


func _ready() -> void:
	_tier_label.text = ui_config.bulk_max_tier_label
	_include_upgraded_check.text = ui_config.bulk_include_upgraded
	_never_label.text = ui_config.bulk_never_note
	_salvage_button.text = ui_config.bulk_salvage_button
	_confirm_button.text = ui_config.confirm_button
	_cancel_button.text = ui_config.cancel_button
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		_tier_option.add_item(_get_tier_name(tier), tier)
	_tier_option.select(_tier_option.get_item_index(ui_config.bulk_default_max_tier))
	_tier_option.item_selected.connect(_on_choice_changed.unbind(1))
	_include_upgraded_check.toggled.connect(_on_choice_changed.unbind(1))
	_salvage_button.pressed.connect(_on_salvage_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_cancel_button.pressed.connect(refresh)
	_result_label.visible = false
	GameState.grid_changed.connect(refresh)
	GameState.load_state_changed.connect(refresh.unbind(1))
	refresh()


## Die Stücke, die mit der aktuellen Wahl eingeschmolzen würden.
func get_candidate_ids() -> Array[String]:
	return GameState.find_bulk_salvage_candidates(
		_tier_option.get_selected_id() as ItemQuality.Tier, _include_upgraded_check.button_pressed
	)


## Liest den `GameState` neu: Vorschau und Knopf; eine offene Rückfrage geht zu.
func refresh() -> void:
	_confirm_box.visible = false
	_salvage_button.visible = true
	var candidate_ids := get_candidate_ids()
	if candidate_ids.is_empty():
		_preview_label.text = ui_config.bulk_nothing
		_salvage_button.disabled = true
		_fit_window.call_deferred()
		return

	var preview_lines: Array[String] = [
		ui_config.bulk_count_format.format({"count": candidate_ids.size()})
	]
	var check := GameState.check_salvage(candidate_ids)
	if check.is_ok:
		preview_lines.append_array(
			SalvageYieldText.build_lines(
				(check as SalvagePlan).total_yield, GameState.game_content, ui_config
			)
		)
	else:
		preview_lines.append(check.message)
	_preview_label.text = "\n".join(preview_lines)
	_salvage_button.disabled = not check.is_ok
	_fit_window.call_deferred()


## Ein Fenster wächst mit seinem Inhalt, schrumpft aber nicht von selbst: Beim Öffnen sind die
## umbrechenden Zeilen noch ohne Breite und damit sehr hoch. Danach passt es sich der Höhe an.
func _fit_window() -> void:
	var window := get_parent()
	while window != null and not window is InventoryWindow:
		window = window.get_parent()
	if window != null:
		(window as InventoryWindow).reset_size()


func _get_tier_name(tier: ItemQuality.Tier) -> String:
	var tier_def := GameState.game_content.quality_config.get_tier_def(tier)
	return ItemQuality.get_key_name(tier) if tier_def == null else tier_def.display_name


func _on_choice_changed() -> void:
	_result_label.visible = false
	refresh()


func _on_salvage_pressed() -> void:
	var candidate_ids := get_candidate_ids()
	var question_lines: Array[String] = [
		ui_config.bulk_confirm_format.format({"count": candidate_ids.size()})
	]
	var valuable_count := _count_valuable(candidate_ids)
	if valuable_count > 0:
		question_lines.append(ui_config.bulk_valuable_format.format({"count": valuable_count}))
	_confirm_label.text = "\n".join(question_lines)
	_salvage_button.visible = false
	_confirm_box.visible = true
	_fit_window.call_deferred()


## Wie viele dieser Stücke Meisterwerke oder Kunstwerke sind.
func _count_valuable(instance_ids: Array[String]) -> int:
	var valuable_count := 0
	for instance_id in instance_ids:
		var tier := ItemQuality.get_tier(GameState.save_data.item_qualities, instance_id)
		if tier >= ItemQuality.Tier.MASTERWORK:
			valuable_count += 1
	return valuable_count


func _on_confirm_pressed() -> void:
	var outcome := GameState.salvage_items(get_candidate_ids())
	AudioService.play(SoundEvent.Id.UI_ITEM_DESTROYED if outcome.is_ok else SoundEvent.Id.UI_DENY)
	refresh()
	_result_label.visible = true
	if not outcome.is_ok:
		_result_label.text = outcome.message
		return
	_fit_window.call_deferred()
	_result_label.text = ui_config.done_format.format(
		{
			"yield":
			SalvageYieldText.build_line(
				(outcome as SalvagePlan).total_yield, GameState.game_content, ui_config
			)
		}
	)
