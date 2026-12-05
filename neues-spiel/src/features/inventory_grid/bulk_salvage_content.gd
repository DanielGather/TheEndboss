class_name BulkSalvageContent
extends VBoxContainer
## Der Inhalt des Fensters "Einschmelzen und Verkaufen" (PRD Einschmelzen 3.4, PRD Gold 4): bis zu
## welcher Qualität, welche Arten (Ausrüstung, Schmuck, Rahmen),
## ob verbesserte Stücke mitgehen, die Vorschau (Zahl der Stücke und Ertrag) und
## "Einschmelzen" und "Verkaufen" mit Rückfrage. Der Shop zeigt ihn nur zum Verkaufen
## (`shows_salvage` aus). Welche Stücke es sind, entscheidet `ItemSalvage.find_bulk_candidates` über
## `GameState`; das Fenster hält nur die Wahl der Oberfläche. Texte: `SalvageUiConfig`.

## Texte des Einschmelzens.
@export var ui_config: SalvageUiConfig
## Texte von Gold und Verkaufen.
@export var sale_ui_config: SaleUiConfig
## Namen der Arten.
@export var grid_ui_config: InventoryGridUiConfig
## Kann man hier auch einschmelzen? Aus = nur verkaufen (Shop).
@export var shows_salvage: bool = true

## Fragt die offene Rückfrage nach dem Verkaufen (sonst nach dem Einschmelzen)?
var _asks_for_sale: bool = false

@onready var _tier_label: Label = %TierLabel
@onready var _tier_option: OptionButton = %TierOption
@onready var _kind_checks: Dictionary[ItemCategory.Kind, CheckBox] = {
	ItemCategory.Kind.GEAR: %GearCheck as CheckBox,
	ItemCategory.Kind.JEWEL: %JewelCheck as CheckBox,
	ItemCategory.Kind.FRAME: %FrameCheck as CheckBox,
}
@onready var _include_upgraded_check: CheckBox = %IncludeUpgradedCheck
@onready var _never_label: Label = %NeverLabel
@onready var _preview_label: Label = %PreviewLabel
@onready var _action_row: HBoxContainer = %ActionRow
@onready var _salvage_button: Button = %SalvageButton
@onready var _sell_button: Button = %SellButton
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
	_salvage_button.visible = shows_salvage
	if not shows_salvage:
		# Im Shop ist Verkaufen die Hauptaktion (PRD GUI-Untermenüs P2).
		_sell_button.theme_type_variation = &"PrimaryButton"
	_cancel_button.text = ui_config.cancel_button
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		_tier_option.add_item(_get_tier_name(tier), tier)
	_tier_option.select(_tier_option.get_item_index(ui_config.bulk_default_max_tier))
	_tier_option.item_selected.connect(_on_choice_changed.unbind(1))
	for kind in _kind_checks:
		var kind_check := _kind_checks[kind]
		kind_check.text = grid_ui_config.get_kind_text(kind)
		kind_check.button_pressed = ui_config.bulk_default_kinds.has(kind)
		kind_check.toggled.connect(_on_choice_changed.unbind(1))
	_include_upgraded_check.toggled.connect(_on_choice_changed.unbind(1))
	_salvage_button.pressed.connect(_on_salvage_pressed)
	_sell_button.pressed.connect(_on_sell_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_cancel_button.pressed.connect(refresh)
	_result_label.visible = false
	GameState.grid_changed.connect(refresh)
	GameState.load_state_changed.connect(refresh.unbind(1))
	refresh()


## Die Stücke, die mit der aktuellen Wahl eingeschmolzen oder verkauft würden.
func get_candidate_ids() -> Array[String]:
	var kinds: Array[ItemCategory.Kind] = []
	for kind in _kind_checks:
		if _kind_checks[kind].button_pressed:
			kinds.append(kind)
	return GameState.find_bulk_salvage_candidates(
		_tier_option.get_selected_id() as ItemQuality.Tier,
		_include_upgraded_check.button_pressed,
		kinds
	)


## Liest den `GameState` neu: Vorschau und Knopf; eine offene Rückfrage geht zu.
func refresh() -> void:
	_confirm_box.visible = false
	_action_row.visible = true
	var candidate_ids := get_candidate_ids()
	if candidate_ids.is_empty():
		_preview_label.text = (
			ui_config.bulk_nothing if shows_salvage else sale_ui_config.bulk_nothing
		)
		_salvage_button.disabled = true
		_show_sale(0)
		_fit_window.call_deferred()
		return

	var sale := GameState.check_sale(candidate_ids)
	_show_sale((sale as SalePlan).gold_amount if sale.is_ok else 0)
	if not shows_salvage:
		_preview_label.text = _format_sale(
			sale_ui_config.bulk_preview_format, candidate_ids.size(), sale
		)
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


## Der Knopf "Verkaufen (12 Gold)"; ohne etwas zu verkaufen gesperrt.
func _show_sale(gold_amount: int) -> void:
	_sell_button.disabled = gold_amount == 0
	_sell_button.text = sale_ui_config.bulk_button_format.format(
		{"gold": sale_ui_config.format_gold(gold_amount)}
	)


## Eine Vorlage mit Zahl der Stücke und Gold; geht der Verkauf nicht, der Grund.
func _format_sale(template: String, piece_count: int, sale: Outcome) -> String:
	if not sale.is_ok:
		return sale.message
	var gold_text := sale_ui_config.format_gold((sale as SalePlan).gold_amount)
	return template.format({"count": piece_count, "gold": gold_text})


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
	_ask(
		ui_config.bulk_confirm_format.format({"count": candidate_ids.size()}), candidate_ids, false
	)


func _on_sell_pressed() -> void:
	var candidate_ids := get_candidate_ids()
	var question := _format_sale(
		sale_ui_config.bulk_confirm_format,
		candidate_ids.size(),
		GameState.check_sale(candidate_ids)
	)
	_ask(question, candidate_ids, true)


## Öffnet die Rückfrage; Meisterwerke und Kunstwerke nennt sie extra.
func _ask(question: String, candidate_ids: Array[String], asks_for_sale: bool) -> void:
	_asks_for_sale = asks_for_sale
	var question_lines: Array[String] = [question]
	var valuable_count := _count_valuable(candidate_ids)
	if valuable_count > 0:
		var valuable_format := CountText.pick(
			valuable_count, ui_config.bulk_valuable_one_format, ui_config.bulk_valuable_format
		)
		question_lines.append(valuable_format.format({"count": valuable_count}))
	_confirm_label.text = "\n".join(question_lines)
	_confirm_button.text = (
		sale_ui_config.confirm_button if asks_for_sale else ui_config.confirm_button
	)
	_action_row.visible = false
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
	if _asks_for_sale:
		_sell()
		return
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


func _sell() -> void:
	var outcome := GameState.sell_items(get_candidate_ids())
	AudioService.play(SoundEvent.Id.GOLD_EARNED if outcome.is_ok else SoundEvent.Id.UI_DENY)
	refresh()
	_result_label.visible = true
	if not outcome.is_ok:
		_result_label.text = outcome.message
		return
	_result_label.text = sale_ui_config.done_format.format(
		{"gold": sale_ui_config.format_gold((outcome as SalePlan).gold_amount)}
	)
