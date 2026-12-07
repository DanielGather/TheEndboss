class_name RunePanel
extends VBoxContainer
## Das Runen-Fenster eines Stabs (PRD Stäbe/Runen/Passivbaum 5.7): der Stab mit seiner Eigenschaft,
## der Platz der Fertigkeits-Rune, die Plätze der Unterstützungs-Runen (alle gleich groß und
## beschriftet) und der Satz, was der Stab gerade tut. Ein Klick auf einen Platz öffnet das Fenster
## „Rune wählen“ (`RunePicker`, PRD GUI-Untermenüs P1); dort stehen die Runen im Lager.
## Es liest den `GameState` und frischt bei jeder Änderung auf; die Regeln stehen in der Domain
## (`RuneSocketing`, `StaffLoadout`, `RuneTexts`).
##
## Im Detail-Fenster zeigt es den gewählten Stab (`show_staff`), im Charakter-Screen folgt es
## dem Stab im aktiven Raster (`follows_active_staff`). Oben steht eine Kopfzeile mit dem Namen des
## Stabs und rechts dem Enzyklopädie-Knopf (PRD GUI-Untermenüs P12, G11), auch ohne Stab.

## Folgt das Fenster dem Stab im aktiven Raster (Charakter-Screen)? Sonst zeigt es den Stab aus
## `show_staff`.
@export var follows_active_staff: bool = false
## Steckt das Fenster im Detail-Fenster? Dann stehen dort schon der Name des Stabs und ein
## Knopf zur Enzyklopädie; die Seite der Runen öffnet weiter „Rune wählen“.
@export var is_embedded: bool = false

var _staff_instance_id: String = ""
var _support_slots: Array[RuneSlotButton] = []
var _support_captions: Array[Label] = []
## Bindungs- und Auslöser-Platz (nur bei Boss-Stäben sichtbar; PRD Zauber, Auslöser, Runenwörter).
var _bound_row: BoundSpellRow = null
## Die Runenwörter des Stabs mit Linie und Entdeckungs-Effekt, der Hinweis und der Knopf zum Lesen
## einer Runentafel (PRD Zauber, Auslöser, Runenwörter 6.2 und 6.4); steht unter dem Stab und ist
## auch ohne Stab da (Knopf der Tafel).
var _word_box: RuneWordBox = null

@onready var _head_row: HBoxContainer = %HeadRow
@onready var _no_staff_label: Label = %NoStaffLabel
@onready var _content: VBoxContainer = %Content
@onready var _staff_name_label: Label = %StaffNameLabel
@onready var _trait_label: Label = %TraitLabel
@onready var _skill_caption: Label = %SkillCaption
@onready var _skill_slot: RuneSlotButton = %SkillSlot
@onready var _slots_row: HFlowContainer = %SlotsRow
@onready var _summary_label: Label = %SummaryLabel
@onready var _dps_label: Label = %DpsLabel
@onready var _picker: RunePicker = %RunePicker
@onready var _encyclopedia_button: Button = %EncyclopediaButton


func _ready() -> void:
	_skill_slot.slot_index = RuneSocketing.SKILL_SLOT
	_skill_slot.pressed.connect(_on_slot_pressed.bind(RuneSocketing.SKILL_SLOT))
	_picker.closed.connect(_on_picker_closed)
	_bound_row = BoundSpellRow.new()
	_bound_row.visible = false
	_content.add_child(_bound_row)
	_content.move_child(_bound_row, _slots_row.get_index() + 1)
	_bound_row.slot_pressed.connect(_on_slot_pressed)
	_word_box = RuneWordBox.new()
	add_child(_word_box)
	move_child(_word_box, _content.get_index() + 1)
	GameState.rune_words_discovered.connect(_word_box.announce)
	_head_row.visible = not is_embedded
	_encyclopedia_button.visible = not is_embedded
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.stats_changed.connect(refresh)
	GameState.inventory_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	refresh()


## Zeigt diesen Stab (Instanz-ID); leer = keinen.
func show_staff(instance_id: String) -> void:
	_staff_instance_id = instance_id
	if is_node_ready():
		refresh()


## Liest den `GameState` und zeigt Stab, Plätze und Liste.
func refresh() -> void:
	var staff_entry := _find_staff_entry()
	_no_staff_label.visible = staff_entry == null
	_content.visible = staff_entry != null
	_staff_name_label.visible = staff_entry != null and not is_embedded
	if not GameState.has_game() or GameState.game_content.runes == null:
		_no_staff_label.text = ""
		_word_box.visible = false
		return
	_word_box.visible = true
	var ui := GameState.game_content.runes.ui
	_no_staff_label.text = ui.no_staff_text
	_word_box.show_tablet_button()
	if staff_entry == null:
		_word_box.show_words(null, [] as Array[RuneSlotButton], _slots_row)
		return
	_show_texts(ui)
	_show_staff(staff_entry, ui)


## Setzt die Tastatur beim Öffnen auf den Platz der Fertigkeits-Rune, ohne Stab auf den
## Enzyklopädie-Knopf (PRD GUI-Untermenüs P12, G5).
func grab_start_focus() -> void:
	if _content.visible:
		_skill_slot.grab_focus()
	else:
		_encyclopedia_button.grab_focus()


func get_staff_name_text() -> String:
	return _staff_name_label.text


func get_trait_text() -> String:
	return _trait_label.text if _trait_label.visible else ""


func get_skill_slot() -> RuneSlotButton:
	return _skill_slot


## Die Plätze der Unterstützungs-Runen von links nach rechts.
func get_support_slots() -> Array[RuneSlotButton]:
	return _support_slots


## Sind Bindungs- und Auslöser-Platz zu sehen (nur bei einem Boss-Stab)?
func is_bound_row_visible() -> bool:
	return _bound_row.visible


func get_bound_slot() -> RuneSlotButton:
	return _bound_row.get_bound_slot()


func get_trigger_slot() -> RuneSlotButton:
	return _bound_row.get_trigger_slot()


## Die Beschriftungen unter Bindungs- und Auslöser-Platz.
func get_bound_captions() -> Array[String]:
	return _bound_row.get_captions()


## Der Satz unter Bindungs- und Auslöser-Platz.
func get_bound_hint_text() -> String:
	return _bound_row.get_hint_text()


func get_summary_text() -> String:
	return _summary_label.text


func get_dps_text() -> String:
	return _dps_label.text if _dps_label.visible else ""


## Die Beschriftungen unter den Plätzen von links nach rechts.
func get_slot_captions() -> Array[String]:
	var captions: Array[String] = [_skill_caption.text]
	for caption in _support_captions:
		captions.append(caption.text)
	return captions


## Runenwörter, Hinweis und Knopf der Runentafel.
func get_word_box() -> RuneWordBox:
	return _word_box


## Das Fenster „Rune wählen“.
func get_picker() -> RunePicker:
	return _picker


func is_no_staff_hint_visible() -> bool:
	return _no_staff_label.visible


func _show_texts(ui: RuneUiConfig) -> void:
	_skill_caption.text = ui.skill_caption
	_skill_slot.custom_minimum_size = Vector2(ui.slot_size_px, ui.slot_size_px)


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

	var staff_rules := GameState.get_staff_rune_rules()
	var loadout := (
		StaffLoadout.build(
			staff,
			quality,
			rune_set,
			game_content,
			staff_entry.instance_id,
			GameState.get_corrupted_runes(),
			staff_rules
		)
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
		staff,
		quality,
		game_content.staff_config,
		staff_entry.instance_id,
		StaffRuneRules.get_extra_slots(staff_rules)
	)
	_rebuild_support_slots(staff, slot_count, rune_set, loadout, ui)
	_bound_row.visible = staff.has_bound_spell_slots
	if staff.has_bound_spell_slots:
		_bound_row.show_pair(rune_set, game_content.runes, ui)
	_keep_slots_in_one_row()
	_word_box.show_words(loadout, _support_slots, _slots_row)
	_dps_label.visible = false
	if loadout == null:
		_summary_label.text = ui.no_skill_hint_text
		return
	var trait_fit := SpellFit.describe_for_loadout(
		StaffLoadout.build_trait_effects(staff), loadout, game_content
	)
	if not trait_fit.is_empty():
		_trait_label.text += "\n" + trait_fit
	var skill_tags: int = game_content.dungeon.abilities.get_ability_tags().get(
		loadout.get_start_ability_id(), 0
	)
	_summary_label.text = RuneTexts.describe_summary(
		loadout,
		_compute_stats(loadout),
		ui,
		AbilityTag.matches_any(skill_tags, AbilityTag.Tag.PROJECTILE)
	)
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
		var old_column := old_slot.get_parent()
		_slots_row.remove_child(old_column)
		old_column.queue_free()
	_support_slots.clear()
	_support_captions.clear()
	var inactive_slots: Dictionary[int, bool] = {}
	var overridden_slots: Dictionary[int, bool] = {}
	var guide_slots: Dictionary[int, bool] = {}
	if loadout != null:
		for loadout_rune in loadout.runes:
			inactive_slots[loadout_rune.slot_index] = not loadout_rune.is_active
			overridden_slots[loadout_rune.slot_index] = loadout_rune.is_overridden
			guide_slots[loadout_rune.slot_index] = loadout_rune.is_guide
	var corrupted_runes := GameState.get_corrupted_runes()
	var staff_rules := GameState.get_staff_rune_rules()
	var levels := StaffLoadout.derive_slot_levels(
		staff, slot_count, rune_set, game_content.runes, corrupted_runes, staff_rules
	)
	var blocked := VoraciousSlots.get_blocked_slots(
		rune_set, corrupted_runes, game_content.runes, staff_rules
	)
	for slot_index in slot_count:
		var column := VBoxContainer.new()
		column.theme_type_variation = &"TightVBox"
		_slots_row.add_child(column)
		var slot := RuneSlotButton.new()
		slot.slot_index = slot_index
		slot.theme_type_variation = &"InventoryButton"
		slot.custom_minimum_size = Vector2(ui.slot_size_px, ui.slot_size_px)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(slot)
		var caption := Label.new()
		caption.theme_type_variation = &"DimLabel"
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.text = ui.support_caption_format.format({"number": str(slot_index + 1)})
		column.add_child(caption)
		_support_slots.append(slot)
		_support_captions.append(caption)
		# Ein Platz, den eine gefräßige Rune mitbelegt, öffnet ihren Platz.
		slot.pressed.connect(_on_slot_pressed.bind(blocked.get(slot_index, slot_index)))
		if blocked.has(slot_index):
			_show_blocked_slot(slot, rune_set.get_support(blocked[slot_index]), ui)
			continue
		var socketed := rune_set.get_support(slot_index)
		if socketed == null:
			slot.show_rune(null, true, ui.inactive_alpha)
			slot.tooltip_text = ui.empty_slot_tooltip
			continue
		var item := game_content.runes.find_item(socketed.get_item_id())
		var is_inactive: bool = inactive_slots.get(slot_index, false)
		slot.show_rune(item, not is_inactive, ui.inactive_alpha, _find_bonus(socketed))
		slot.tooltip_text = _build_slot_tooltip(
			item,
			socketed,
			is_inactive,
			loadout,
			ui,
			levels.get(slot_index),
			overridden_slots.get(slot_index, false),
			guide_slots.get(slot_index, false)
		)


## Der Zusatzbonus der Rune in einem Platz (`null` = keine verderbte Rune oder ohne Bonus).
func _find_bonus(socketed: SocketedRune) -> CorruptionBonusDef:
	return RuneTexts.find_bonus(
		GameState.get_corrupted_runes().get_rune(socketed.instance_id), GameState.game_content
	)


## Im eigenen Fenster stehen alle Plätze in einer Reihe; im Detail-Fenster brechen sie um, damit
## ein Stab mit vielen Plätzen die Charakter-Seite nicht über den Rand schiebt (Fehler 03.12.).
func _keep_slots_in_one_row() -> void:
	var width := 0.0
	if not is_embedded:
		var columns := _slots_row.get_children()
		width = _slots_row.get_theme_constant(&"h_separation") * (columns.size() - 1)
		for column: Control in columns:
			width += column.get_combined_minimum_size().x
	_slots_row.custom_minimum_size.x = width


## Ein Platz, den die gefräßige Rune `voracious_rune` links daneben mitbelegt: ihr Bild, blass,
## und wem er gehört.
func _show_blocked_slot(
	slot: RuneSlotButton, voracious_rune: SocketedRune, ui: RuneUiConfig
) -> void:
	var item := GameState.game_content.runes.find_item(voracious_rune.get_item_id())
	slot.show_rune(item, false, ui.inactive_alpha, _find_bonus(voracious_rune))
	var rune_name := item.display_name if item != null else ""
	slot.tooltip_text = ui.blocked_slot_tooltip_format.format({"name": rune_name})


## `derivation` ist die Stufe, auf der die Rune in diesem Stab wirkt, mit ihrer Herleitung:
## Der Tooltip nennt die Wirkung dieser Stufe und, wenn sie anders ist als die der Rune, beide
## Stufen und woher der Unterschied kommt (Lehrmeister, Zusatzboni, Leitrune). `is_overridden`:
## Eine Wechsel-Rune davor wechselt das Element schon. `is_guide`: eine Leitrune, die selbst
## nicht wirkt. `socketed` ist die Rune im Platz (bei einer verderbten Rune steht ihr Zusatzbonus
## im Namen).
func _build_slot_tooltip(
	item: ItemDef,
	socketed: SocketedRune,
	is_inactive: bool,
	loadout: StaffLoadout,
	ui: RuneUiConfig,
	derivation: RuneLevel,
	is_overridden: bool = false,
	is_guide: bool = false
) -> String:
	if item == null:
		return ui.empty_slot_tooltip
	var effective := derivation.effective_level if derivation != null else socketed.level
	var game_content := GameState.game_content
	var rune := game_content.runes.get_support_rune(socketed.rune_id)
	var lines: PackedStringArray = [item.display_name]
	if item is CorruptedRuneItemDef:
		lines[0] = RuneTexts.describe_corrupted_name(
			item as CorruptedRuneItemDef,
			GameState.get_corrupted_runes().get_rune(socketed.instance_id),
			game_content
		)
		var tamed_hint := RuneTexts.describe_tamed_hint(
			_find_bonus(socketed), GameState.get_staff_rune_rules(), ui
		)
		if not tamed_hint.is_empty():
			lines.append(tamed_hint)
	var bonus := _find_bonus(socketed)
	if is_guide:
		lines.append(ui.guide_text)
	elif is_overridden:
		lines.append(ui.overridden_text)
	elif is_inactive and loadout != null:
		lines.append(RuneTexts.describe_not_fitting(rune, loadout.skill_rune, ui))
	else:
		if effective != socketed.level:
			lines.append(
				ui.boosted_level_format.format(
					{"level": str(socketed.level), "effective": str(effective)}
				)
			)
		var derivation_text := RuneTexts.describe_level_derivation(derivation, ui)
		if not derivation_text.is_empty():
			lines.append(derivation_text)
		lines.append(RuneTexts.describe_level(rune, effective, ui, bonus))
		var gear_affixes := game_content.gear_affixes
		var block_line := UniqueTexts.describe_rune_crit_block(
			rune,
			GameState.get_active_unique_items(),
			gear_affixes.unique if gear_affixes != null else null,
			ui
		)
		if not block_line.is_empty():
			lines.append(block_line)
	# Der Bonus einer verderbten Rune steht immer da, auch als Leitrune, überdeckt oder unpassend.
	lines.append_array(RuneTexts.build_corrupted_detail_lines(rune, effective, bonus, game_content))
	lines.append(ui.remove_hint)
	return "\n".join(lines)


## Die effektiven Werte der Fertigkeit mit den Endwerten des Spielers und den Effekten des Aufbaus.
func _compute_stats(loadout: StaffLoadout) -> EffectiveAbilityStats:
	var game_content := GameState.game_content
	return AbilityStats.compute(
		game_content.dungeon.abilities.get_start_spell_def(loadout.get_start_ability_id()),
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


func _on_slot_pressed(slot_index: int) -> void:
	var staff_entry := _find_staff_entry()
	if staff_entry != null:
		_picker.open_for(staff_entry.instance_id, slot_index)


## Nach dem Schließen steht die Tastatur wieder auf dem Platz (die Plätze sind dann neu gebaut).
func _on_picker_closed() -> void:
	var slot_index := _picker.get_slot_index()
	if slot_index == RuneSocketing.SKILL_SLOT:
		_skill_slot.grab_focus()
	elif slot_index == RuneSocketing.BOUND_SLOT:
		get_bound_slot().grab_focus()
	elif slot_index == RuneSocketing.TRIGGER_SLOT:
		get_trigger_slot().grab_focus()
	elif slot_index >= 0 and slot_index < _support_slots.size():
		_support_slots[slot_index].grab_focus()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
