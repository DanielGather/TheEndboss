class_name RunePanel
extends VBoxContainer
## Das Runen-Fenster eines Stabs (PRD Stäbe/Runen/Passivbaum 5.7): der Stab mit seiner Eigenschaft,
## der Platz der Fertigkeits-Rune, die Plätze der Unterstützungs-Runen, der Satz, was der Stab
## gerade tut, und die Runen im Lager. Ein Klick auf eine Rune setzt sie in den ersten freien Platz,
## ein Klick auf einen belegten Platz nimmt sie heraus; Ziehen geht auch, nichts geht nur mit
## Ziehen.
## Es liest den `GameState` und frischt bei jeder Änderung auf; die Regeln stehen in der Domain
## (`RuneSocketing`, `StaffLoadout`, `RuneTexts`).
##
## Im Verbessern-Fenster zeigt es den gewählten Stab (`show_staff`), im Charakter-Screen folgt es
## dem Stab im aktiven Raster (`follows_active_staff`).

## Welche Runen die Liste zeigt.
enum Filter { ALL, SKILL, SUPPORT }

## Kein Platz frei (`_find_free_slot`).
const NO_SLOT: int = -99

## Folgt das Fenster dem Stab im aktiven Raster (Charakter-Screen)? Sonst zeigt es den Stab aus
## `show_staff`.
@export var follows_active_staff: bool = false

var _staff_instance_id: String = ""
var _filter: Filter = Filter.ALL
var _support_slots: Array[RuneSlotButton] = []
var _rows: Array[RuneListRow] = []
## Die Knöpfe „Verschmelzen“ der Liste (Item-ID der Rune -> Knopf); nur wo genug Runen da sind.
var _merge_buttons: Dictionary[String, Button] = {}

@onready var _no_staff_label: Label = %NoStaffLabel
@onready var _content: VBoxContainer = %Content
@onready var _staff_name_label: Label = %StaffNameLabel
@onready var _trait_label: Label = %TraitLabel
@onready var _skill_caption: Label = %SkillCaption
@onready var _support_caption: Label = %SupportCaption
@onready var _skill_slot: RuneSlotButton = %SkillSlot
@onready var _support_slot_row: HBoxContainer = %SupportSlots
@onready var _summary_label: Label = %SummaryLabel
@onready var _dps_label: Label = %DpsLabel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _list_heading: Label = %ListHeading
@onready var _filter_all: Button = %FilterAll
@onready var _filter_skill: Button = %FilterSkill
@onready var _filter_support: Button = %FilterSupport
@onready var _empty_list_label: Label = %EmptyListLabel
@onready var _rune_list: VBoxContainer = %RuneList


func _ready() -> void:
	_skill_slot.slot_index = RuneSocketing.SKILL_SLOT
	_skill_slot.pressed.connect(_on_slot_pressed.bind(RuneSocketing.SKILL_SLOT))
	_skill_slot.rune_dropped.connect(_on_rune_dropped)
	_filter_all.pressed.connect(show_filter.bind(Filter.ALL))
	_filter_skill.pressed.connect(show_filter.bind(Filter.SKILL))
	_filter_support.pressed.connect(show_filter.bind(Filter.SUPPORT))
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.stats_changed.connect(refresh)
	GameState.inventory_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	refresh()


## Zeigt diesen Stab (Instanz-ID); leer = keinen.
func show_staff(instance_id: String) -> void:
	_staff_instance_id = instance_id
	if is_node_ready():
		_feedback_label.visible = false
		refresh()


## Zeigt in der Liste nur diese Art von Runen.
func show_filter(filter: Filter) -> void:
	_filter = filter
	refresh()


## Liest den `GameState` und zeigt Stab, Plätze und Liste.
func refresh() -> void:
	var staff_entry := _find_staff_entry()
	_no_staff_label.visible = staff_entry == null
	_content.visible = staff_entry != null
	if not GameState.has_game() or GameState.game_content.runes == null:
		_no_staff_label.text = ""
		return
	var ui := GameState.game_content.runes.ui
	_no_staff_label.text = ui.no_staff_text
	if staff_entry == null:
		return
	_show_texts(ui)
	_show_staff(staff_entry, ui)
	_show_list(ui)


func get_staff_name_text() -> String:
	return _staff_name_label.text


func get_trait_text() -> String:
	return _trait_label.text if _trait_label.visible else ""


func get_skill_slot() -> RuneSlotButton:
	return _skill_slot


## Die Plätze der Unterstützungs-Runen von links nach rechts.
func get_support_slots() -> Array[RuneSlotButton]:
	return _support_slots


func get_summary_text() -> String:
	return _summary_label.text


func get_dps_text() -> String:
	return _dps_label.text if _dps_label.visible else ""


func get_feedback_text() -> String:
	return _feedback_label.text if _feedback_label.visible else ""


## Die Zeilen der Runen-Liste von oben nach unten.
func get_list_rows() -> Array[RuneListRow]:
	return _rows


func get_list_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows:
		texts.append(row.text)
	return texts


## Der Knopf „Verschmelzen“ hinter dieser Rune (Item-ID), oder `null`, wenn es keinen gibt.
func get_merge_button(rune_item_id: String) -> Button:
	return _merge_buttons.get(rune_item_id)


func is_empty_hint_visible() -> bool:
	return _empty_list_label.visible


func is_no_staff_hint_visible() -> bool:
	return _no_staff_label.visible


func _show_texts(ui: RuneUiConfig) -> void:
	_skill_caption.text = ui.skill_caption
	_support_caption.text = ui.support_caption
	_list_heading.text = ui.list_heading
	_filter_all.text = ui.filter_all_text
	_filter_skill.text = ui.filter_skill_text
	_filter_support.text = ui.filter_support_text
	_filter_all.button_pressed = _filter == Filter.ALL
	_filter_skill.button_pressed = _filter == Filter.SKILL
	_filter_support.button_pressed = _filter == Filter.SUPPORT
	_empty_list_label.text = ui.empty_list_text
	_skill_slot.custom_minimum_size = Vector2(ui.skill_slot_size_px, ui.skill_slot_size_px)


func _show_staff(staff_entry: GridItemEntry, ui: RuneUiConfig) -> void:
	var game_content := GameState.game_content
	var staff := game_content.get_item(staff_entry.item_id) as StaffItemDef
	var quality := ItemQuality.get_tier(GameState.save_data.item_qualities, staff_entry.instance_id)
	var rune_set := GameState.get_staff_runes().get_set(staff_entry.instance_id)
	_staff_name_label.text = staff.display_name
	_staff_name_label.add_theme_color_override(&"font_color", ui.accent_color)
	var trait_text := StaffTexts.describe_trait(staff, game_content.staff_config)
	_trait_label.visible = not trait_text.is_empty()
	_trait_label.text = trait_text
	_trait_label.add_theme_color_override(&"font_color", staff.accent_color)

	var loadout := (
		StaffLoadout.build(staff, quality, rune_set, game_content, staff_entry.instance_id)
		as StaffLoadout
	)
	var skill_item := game_content.runes.get_item(RuneItemDef.skill_item_id(rune_set.skill_rune_id))
	_skill_slot.show_rune(skill_item, true, ui.inactive_alpha)
	_skill_slot.tooltip_text = (
		ui.empty_slot_tooltip
		if skill_item == null
		else "%s\n%s" % [skill_item.display_name, ui.remove_hint]
	)
	var slot_count := StaffRules.support_slot_count_for(
		staff, quality, game_content.staff_config, staff_entry.instance_id
	)
	_rebuild_support_slots(staff, slot_count, rune_set, loadout, ui)
	_dps_label.visible = false
	if loadout == null:
		_summary_label.text = ui.no_skill_hint_text
		return
	_summary_label.text = RuneTexts.describe_summary(loadout, _compute_stats(loadout), ui)
	var dps_text := RuneTexts.describe_dps_change(loadout, ui)
	_dps_label.visible = not dps_text.is_empty()
	_dps_label.text = dps_text


func _rebuild_support_slots(
	staff: StaffItemDef,
	slot_count: int,
	rune_set: StaffRuneSet,
	loadout: StaffLoadout,
	ui: RuneUiConfig
) -> void:
	var game_content := GameState.game_content
	for old_slot in _support_slots:
		_support_slot_row.remove_child(old_slot)
		old_slot.queue_free()
	_support_slots.clear()
	var inactive_slots: Dictionary[int, bool] = {}
	if loadout != null:
		for loadout_rune in loadout.runes:
			inactive_slots[loadout_rune.slot_index] = not loadout_rune.is_active
	for slot_index in slot_count:
		var slot := RuneSlotButton.new()
		slot.slot_index = slot_index
		slot.theme_type_variation = &"InventoryButton"
		slot.custom_minimum_size = Vector2(ui.support_slot_size_px, ui.support_slot_size_px)
		_support_slot_row.add_child(slot)
		_support_slots.append(slot)
		slot.pressed.connect(_on_slot_pressed.bind(slot_index))
		slot.rune_dropped.connect(_on_rune_dropped)
		var socketed := rune_set.get_support(slot_index)
		if socketed == null:
			slot.show_rune(null, true, ui.inactive_alpha)
			slot.tooltip_text = ui.empty_slot_tooltip
			continue
		var item := game_content.runes.get_item(
			RuneItemDef.support_item_id(socketed.rune_id, socketed.level)
		)
		var is_inactive: bool = inactive_slots.get(slot_index, false)
		slot.show_rune(item, not is_inactive, ui.inactive_alpha)
		var effective := StaffLoadout.get_effective_level(
			staff, socketed.level, game_content.runes.config
		)
		slot.tooltip_text = _build_slot_tooltip(item, is_inactive, loadout, ui, effective)


## `effective` ist die Stufe, auf der die Rune in diesem Stab wirkt: Der Tooltip nennt die Wirkung
## dieser Stufe und, wenn sie höher ist als die der Rune, beide Stufen.
func _build_slot_tooltip(
	item: RuneItemDef, is_inactive: bool, loadout: StaffLoadout, ui: RuneUiConfig, effective: int
) -> String:
	if item == null:
		return ui.empty_slot_tooltip
	var lines: PackedStringArray = [item.display_name]
	if is_inactive and loadout != null:
		lines.append(ui.inactive_format.format({"skill": loadout.skill_rune.display_name}))
	else:
		if effective != item.level:
			lines.append(
				ui.boosted_level_format.format(
					{"level": str(item.level), "effective": str(effective)}
				)
			)
		lines.append(RuneTexts.describe_level(item.support_rune, effective, ui))
	lines.append(ui.remove_hint)
	return "\n".join(lines)


func _show_list(ui: RuneUiConfig) -> void:
	for old_line in _rune_list.get_children():
		_rune_list.remove_child(old_line)
		old_line.queue_free()
	_rows.clear()
	_merge_buttons.clear()
	var game_content := GameState.game_content
	var quantities := GameState.save_data.holdings.get_quantities()
	for rune_item_id in game_content.runes.get_item_ids():
		var count: int = quantities.get(rune_item_id, 0)
		var item := game_content.runes.get_item(rune_item_id)
		if count <= 0 or not _passes_filter(item):
			continue
		var line := HBoxContainer.new()
		_rune_list.add_child(line)
		var row := RuneListRow.new()
		row.theme_type_variation = &"InventoryButton"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(row)
		row.show_rune(
			item,
			ui.list_row_format.format({"name": item.display_name, "count": str(count)}),
			ui.list_row_height_px
		)
		row.tooltip_text = "\n".join(RuneTexts.build_item_lines(item, game_content, ui))
		row.pressed.connect(_on_row_pressed.bind(rune_item_id))
		_rows.append(row)
		_add_merge_button(line, item, count, ui)
	_empty_list_label.visible = _rows.is_empty()


## Hinter einer Unterstützungs-Rune, von der genug zum Verschmelzen da sind, steht der Knopf dazu
## (gesperrt mit Grund, solange etwas fehlt).
func _add_merge_button(
	line: HBoxContainer, item: RuneItemDef, count: int, ui: RuneUiConfig
) -> void:
	var config := GameState.game_content.runes.config
	if item.is_skill_rune() or item.level >= config.max_level or count < config.runes_per_merge:
		return
	var button := Button.new()
	button.text = ui.merge_button_text
	button.theme_type_variation = &"SecondaryButton"
	button.custom_minimum_size.y = ui.list_row_height_px
	var check := GameState.check_rune_merge(item.id)
	button.disabled = not check.is_ok
	button.tooltip_text = (
		RuneTexts.describe_merge(item, GameState.game_content, ui) if check.is_ok else check.message
	)
	button.pressed.connect(_on_merge_pressed.bind(item.id))
	line.add_child(button)
	_merge_buttons[item.id] = button


func _passes_filter(item: RuneItemDef) -> bool:
	match _filter:
		Filter.SKILL:
			return item.is_skill_rune()
		Filter.SUPPORT:
			return not item.is_skill_rune()
	return true


## Die effektiven Werte der Fertigkeit mit den Endwerten des Spielers und den Effekten des Aufbaus.
func _compute_stats(loadout: StaffLoadout) -> EffectiveAbilityStats:
	var game_content := GameState.game_content
	return AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		AbilityCharacterStats.from_final_stats(
			GameState.get_final_stats(), game_content.character_config
		),
		[] as Array[AbilityUpgradeEffect],
		GameState.get_upgrade_limits(),
		loadout.effects
	)


## Der Eintrag des gezeigten Stabs: der im aktiven Raster oder der gewählte; `null`, wenn es
## keinen gibt.
func _find_staff_entry() -> GridItemEntry:
	if not GameState.has_game():
		return null
	var holdings := GameState.save_data.holdings
	if follows_active_staff:
		return StaffRules.find_active_staff_entry(holdings, GameState.game_content)
	var staff_entry := holdings.find_entry(_staff_instance_id)
	if staff_entry == null:
		return null
	return (
		staff_entry
		if GameState.game_content.get_item(staff_entry.item_id) is StaffItemDef
		else null
	)


## Der erste freie Platz für diese Rune; `NO_SLOT`, wenn keiner frei ist.
func _find_free_slot(item: RuneItemDef) -> int:
	if item.is_skill_rune():
		return RuneSocketing.SKILL_SLOT if _skill_slot.get_rune_item_id().is_empty() else NO_SLOT
	for slot in _support_slots:
		if slot.get_rune_item_id().is_empty():
			return slot.slot_index
	return NO_SLOT


func _show_outcome(outcome: Outcome) -> void:
	_feedback_label.visible = not outcome.is_ok
	_feedback_label.text = outcome.message


func _on_row_pressed(rune_item_id: String) -> void:
	var staff_entry := _find_staff_entry()
	var item := GameState.game_content.runes.get_item(rune_item_id)
	if staff_entry == null or item == null:
		return
	var slot_index := _find_free_slot(item)
	if slot_index == NO_SLOT:
		_feedback_label.visible = true
		_feedback_label.text = GameState.game_content.runes.ui.no_free_slot_text
		return
	_show_outcome(GameState.insert_rune(staff_entry.instance_id, rune_item_id, slot_index))


func _on_merge_pressed(rune_item_id: String) -> void:
	_show_outcome(GameState.merge_runes(rune_item_id))


func _on_rune_dropped(slot_index: int, rune_item_id: String) -> void:
	var staff_entry := _find_staff_entry()
	if staff_entry != null:
		_show_outcome(GameState.insert_rune(staff_entry.instance_id, rune_item_id, slot_index))


func _on_slot_pressed(slot_index: int) -> void:
	var staff_entry := _find_staff_entry()
	if staff_entry == null:
		return
	var slot := _skill_slot
	if slot_index != RuneSocketing.SKILL_SLOT:
		slot = _support_slots[slot_index]
	if slot.get_rune_item_id().is_empty():
		return
	_show_outcome(GameState.remove_rune(staff_entry.instance_id, slot_index))


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
