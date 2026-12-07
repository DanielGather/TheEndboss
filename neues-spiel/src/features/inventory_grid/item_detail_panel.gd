class_name ItemDetailPanel
extends VBoxContainer
## Das Detail-Fenster eines Items (früher das Detail-Fenster, `UpgradePanel.tsx` in TheIdle; das
## Verbessern ist mit dem Item-Umbau entfallen, PRD Item-Affixe 5): Für das per Rechtsklick gewählte
## Item (Beschluss 39) zeigt es Name, Qualität und Werte, bei einem Stab seine Runen, bei einem
## Relikt seinen Wurf, und die Aktionen Einschmelzen, Verkaufen und Zerstören.
##
## Das Panel liest nur den `GameState` und ruft dessen Aktionen auf. Ein gewürfeltes Stück zeigt
## seine Plätze wie der Infokasten (`GearAffixLines`: Wert mit Qualität, Tier, Bereich des
## Wurfs); die Qualität hat zusätzlich ihre eigene Zeile. Werte ohne Würfe rechnet
## `CharacterStats.compute_item_stats`. Es hält keinen
## Spielzustand (Beschluss 35): `refresh()` liest den Stand neu, einmal in `_ready()` und bei jedem
## Signal, das die Anzeige ändert; nur die gewählte Instanz und die Meldung sind Zustand der
## Oberfläche. Ist die gewählte Instanz nicht mehr in einem Raster (oder das Spiel nicht geladen),
## ist nichts gewählt. Die Texte stehen in der `ItemDetailUiConfig`.
##
## Gliederung (PRD GUI-Untermenüs P1): Kopf mit Name und „Art · Größe“, die Zeilen der Qualität,
## die Werte, bei einem Stab die Runen, dann „Weitere Aktionen“ (Einschmelzen, Verkaufen) und ganz
## unten Zerstören.

## Texte und Breite des Fensters.
@export var ui_config: ItemDetailUiConfig
## Texte des Einschmelzens (Knopf, Rückfrage, Ertrag).
@export var salvage_ui_config: SalvageUiConfig
## Texte von Gold und Verkaufen.
@export var sale_ui_config: SaleUiConfig
## „Art · Größe“ unter dem Namen (dieselbe Zeile wie im Infokasten).
@export var grid_ui_config: InventoryGridUiConfig

var _selected_instance_id: String = ""
## Zeilen zur Qualität des gewählten Items (Stufe, bei einem Kunstwerk der Effekt) unter dem Kopf.
var _quality_labels: Array[Label] = []

@onready var _titled_panel: TitledPanel = %TitledPanel
@onready var _no_selection_label: Label = %NoSelectionLabel
@onready var _content: VBoxContainer = %Content
@onready var _icon: ItemIcon = %Icon
@onready var _header: HBoxContainer = %Header
@onready var _name_label: Label = %NameLabel
@onready var _sub_label: Label = %SubLabel
@onready var _corrupted_label: Label = %CorruptedLabel
@onready var _stats_heading: Label = %StatsHeading
@onready var _stat_list: ItemStatList = %StatList
@onready var _affix_block: GearAffixBlock = %AffixBlock
@onready var _destroy_button: Button = %DestroyButton
@onready var _confirm_destroy: VBoxContainer = %ConfirmDestroy
@onready var _confirm_destroy_label: Label = %ConfirmDestroyLabel
@onready var _confirm_destroy_button: Button = %ConfirmDestroyButton
@onready var _cancel_destroy_button: Button = %CancelDestroyButton
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _salvage_button: Button = %SalvageButton
@onready var _confirm_salvage: VBoxContainer = %ConfirmSalvage
@onready var _confirm_salvage_label: Label = %ConfirmSalvageLabel
@onready var _confirm_salvage_button: Button = %ConfirmSalvageButton
@onready var _cancel_salvage_button: Button = %CancelSalvageButton
@onready var _sell_button: Button = %SellButton
@onready var _confirm_sale: VBoxContainer = %ConfirmSale
@onready var _confirm_sale_label: Label = %ConfirmSaleLabel
@onready var _confirm_sale_button: Button = %ConfirmSaleButton
@onready var _cancel_sale_button: Button = %CancelSaleButton
@onready var _salvage_done_label: Label = %SalvageDoneLabel
@onready var _rune_heading: Label = %RuneHeading
@onready var _rune_panel: RunePanel = %RunePanel
@onready var _more_heading: Label = %MoreHeading


func _ready() -> void:
	custom_minimum_size.x = ui_config.panel_width_px
	_titled_panel.title = ui_config.panel_title
	_no_selection_label.text = ui_config.no_selection
	_stats_heading.text = ui_config.stats_heading.to_upper()
	_rune_heading.text = ui_config.rune_heading.to_upper()
	_more_heading.text = ui_config.more_actions_heading.to_upper()
	_destroy_button.text = ui_config.destroy_button
	_confirm_destroy_button.text = ui_config.destroy_confirm_button
	_cancel_destroy_button.text = ui_config.destroy_cancel_button
	_destroy_button.pressed.connect(_on_destroy_button_pressed)
	_confirm_destroy_button.pressed.connect(_on_confirm_destroy_pressed)
	_cancel_destroy_button.pressed.connect(_hide_destroy_confirmation)
	_salvage_button.text = salvage_ui_config.salvage_button
	_confirm_salvage_button.text = salvage_ui_config.confirm_button
	_cancel_salvage_button.text = salvage_ui_config.cancel_button
	_salvage_button.pressed.connect(_on_salvage_button_pressed)
	_confirm_salvage_button.pressed.connect(_on_confirm_salvage_pressed)
	_cancel_salvage_button.pressed.connect(_hide_salvage_confirmation)
	_confirm_sale_button.text = sale_ui_config.confirm_button
	_cancel_sale_button.text = sale_ui_config.cancel_button
	_sell_button.pressed.connect(_on_sell_button_pressed)
	_confirm_sale_button.pressed.connect(_on_confirm_sale_pressed)
	_cancel_sale_button.pressed.connect(_hide_sale_confirmation)
	_salvage_done_label.visible = false
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.inventory_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	refresh()


## Wählt das Item mit dieser Instanz-ID (leer = nichts gewählt) und nimmt die Meldung der letzten
## Aktion weg.
func show_selection(instance_id: String) -> void:
	_selected_instance_id = instance_id
	_feedback_label.visible = false
	# Nach dem Einschmelzen ist nichts mehr gewählt; die Meldung bleibt, bis man etwas anderes wählt.
	if not instance_id.is_empty():
		_salvage_done_label.visible = false
	_hide_destroy_confirmation()
	_hide_salvage_confirmation()
	_hide_sale_confirmation()
	refresh()


## Liest den `GameState` und zeigt das gewählte Item.
func refresh() -> void:
	var selected_entry := _find_selected_entry()
	_no_selection_label.visible = selected_entry == null
	_content.visible = selected_entry != null
	if selected_entry == null:
		return

	var game_content := GameState.game_content
	_rune_heading.visible = false
	_rune_panel.visible = false
	_affix_block.show_lines([] as Array[GearAffixLine])
	_corrupted_label.visible = false
	_show_sub_line(game_content.get_item(selected_entry.item_id))
	var is_relic := game_content.get_item(selected_entry.item_id) is RelicItemDef
	_salvage_button.visible = not is_relic and not _confirm_salvage.visible
	_sell_button.visible = not is_relic and not _confirm_sale.visible
	if is_relic:
		_show_relic(selected_entry)
		return
	var item := game_content.get_item(selected_entry.item_id) as GridEquipmentItemDef

	_show_sell_button(selected_entry)
	_icon.show_item(item)
	_show_name_and_quality(selected_entry, item)
	if item is StaffItemDef:
		_show_staff(selected_entry)
		return
	var item_affixes := _get_item_affixes(selected_entry)
	if item_affixes != null and game_content.gear_affixes != null:
		# Dieselben Zeilen wie im Infokasten: Wert mit Qualität und Rahmen, Tier und Bereich.
		_stats_heading.visible = true
		_stat_list.visible = false
		_show_corrupted_line(item_affixes)
		_affix_block.show_lines(
			GearAffixLines.build(
				item_affixes,
				game_content.gear_affixes,
				_get_quality_factor(selected_entry),
				GameState.get_frame_bonus_of(selected_entry.instance_id)
			)
		)
		return
	var item_stats := CharacterStats.compute_item_stats(
		selected_entry.item_id, game_content, null, _get_quality_factor(selected_entry), null
	)
	# Ein Rahmen hat keine Werte: keine Überschrift über einer leeren Liste.
	var has_stats := ItemStatList.has_any_stat(item_stats)
	_stats_heading.visible = has_stats
	_stat_list.visible = has_stats
	_stat_list.show_stats(item_stats)


## Ein Stab hat keine Werte: Statt ihrer zeigt das Fenster seine Runen (PRD
## Stäbe/Runen/Passivbaum 5.7).
func _show_staff(selected_entry: GridItemEntry) -> void:
	_stats_heading.visible = false
	_stat_list.visible = false
	_rune_heading.visible = true
	_rune_panel.visible = true
	_rune_panel.show_staff(selected_entry.instance_id)


## Verderbte Ausrüstung (PRD Item-Umschmieden 6): dieselbe Zeile wie oben im Infokasten, in ihrer
## Farbe aus der `ItemCorruptionConfig`.
func _show_corrupted_line(item_affixes: ItemAffixes) -> void:
	var reforge := GameState.game_content.reforge_config
	if not item_affixes.is_corrupted or reforge == null or reforge.corruption == null:
		return
	_corrupted_label.text = reforge.corruption.corrupted_note
	_corrupted_label.add_theme_color_override(
		&"font_color", reforge.corruption.corrupted_text_color
	)
	_corrupted_label.visible = true


## Die gewürfelten Werte dieses Stücks (PRD Item-Affixe 4.1), oder `null` (Stab, Rahmen).
func _get_item_affixes(selected_entry: GridItemEntry) -> ItemAffixes:
	return GameState.save_data.meta_progression.gear.get_affixes(selected_entry.instance_id)


## „Ausrüstung · 2×2“ unter dem Namen, wie im Infokasten.
func _show_sub_line(item: ItemDef) -> void:
	var bounds := GridGeometry.get_shape_bounds(item.get_shape().get_cells())
	_sub_label.text = grid_ui_config.tooltip_category_format.format(
		{"category": grid_ui_config.get_category_text(item), "size": "%d×%d" % [bounds.x, bounds.y]}
	)


## Der Eintrag der gewählten Instanz (aus irgendeinem Container); null, wenn nichts gewählt ist, das
## Spiel nicht läuft oder die Instanz in keinem Container liegt.
func _find_selected_entry() -> GridItemEntry:
	if _selected_instance_id.is_empty() or not GameState.has_game():
		return null
	var selected_entry := GameState.save_data.holdings.find_entry(_selected_instance_id)
	# Nur Ausrüstung und Relikte: Material, Taschen und Stationen zeigt das Fenster nie.
	if selected_entry == null:
		return null
	var item := GameState.game_content.get_item(selected_entry.item_id)
	if not (item is GridEquipmentItemDef or item is RelicItemDef):
		return null
	return selected_entry


## Ein Relikt lässt sich nur zerstören (PRD_Sockel_Praegen 4.5): Name, Stufe und Wurf wie im
## Infokasten, ohne Werte.
func _show_relic(selected_entry: GridItemEntry) -> void:
	var relic_item := GameState.game_content.get_item(selected_entry.item_id) as RelicItemDef
	_icon.show_item(relic_item)
	var look := RelicLook.create(
		relic_item.relic,
		GameState.get_relics().relic_rolls.get(selected_entry.instance_id, PackedFloat32Array()),
		GameState.game_content
	)
	look.lines.append_array(look.detail_lines)
	_show_look(relic_item.display_name, look)
	_stats_heading.visible = false
	_stat_list.visible = false


## Zerstören fragt erst nach: Der Knopf zeigt die Rückfrage mit dem Namen des Items.
func _on_destroy_button_pressed() -> void:
	var selected_entry := _find_selected_entry()
	if selected_entry == null:
		return

	var item := GameState.game_content.get_item(selected_entry.item_id)
	_confirm_destroy_label.text = ui_config.destroy_confirm_format % item.display_name
	var relic_count := GameState.get_relics().get_sockets(selected_entry.instance_id).size()
	if relic_count > 0:
		var warning_format := CountText.pick(
			relic_count,
			ui_config.destroy_relics_warning_one_format,
			ui_config.destroy_relics_warning_format
		)
		_confirm_destroy_label.text += "\n" + warning_format.format({"count": str(relic_count)})
	_hide_sale_confirmation()
	_hide_salvage_confirmation()
	_destroy_button.visible = false
	_confirm_destroy.visible = true


func _on_confirm_destroy_pressed() -> void:
	_hide_destroy_confirmation()
	if _selected_instance_id.is_empty():
		return

	var outcome := GameState.destroy_item(_selected_instance_id)
	AudioService.play(SoundEvent.Id.UI_ITEM_DESTROYED if outcome.is_ok else SoundEvent.Id.UI_DENY)
	_feedback_label.visible = not outcome.is_ok
	_feedback_label.text = outcome.message


func _hide_destroy_confirmation() -> void:
	_destroy_button.visible = true
	_confirm_destroy.visible = false


## Einschmelzen fragt erst nach und zeigt, was zurückkommt (PRD Einschmelzen 3.5).
func _on_salvage_button_pressed() -> void:
	var selected_entry := _find_selected_entry()
	if selected_entry == null:
		return

	var ids: Array[String] = [selected_entry.instance_id]
	var check := GameState.check_salvage(ids)
	if not check.is_ok:
		_feedback_label.visible = true
		_feedback_label.text = check.message
		return
	var item := GameState.game_content.get_item(selected_entry.item_id)
	var question_lines: Array[String] = [
		salvage_ui_config.confirm_format.format({"name": item.display_name})
	]
	question_lines.append_array(
		SalvageYieldText.build_lines(
			(check as SalvagePlan).total_yield, GameState.game_content, salvage_ui_config
		)
	)
	var relic_count := GameState.get_relics().get_sockets(ids[0]).size()
	if relic_count > 0:
		var lost_format := CountText.pick(
			relic_count,
			salvage_ui_config.relics_lost_one_format,
			salvage_ui_config.relics_lost_format
		)
		question_lines.append(lost_format.format({"count": relic_count}))
	_append_unique_warning(question_lines, item)
	_confirm_salvage_label.text = "\n".join(question_lines)
	_hide_destroy_confirmation()
	_hide_sale_confirmation()
	_salvage_button.visible = false
	_confirm_salvage.visible = true


func _on_confirm_salvage_pressed() -> void:
	_hide_salvage_confirmation()
	if _selected_instance_id.is_empty():
		return

	var ids: Array[String] = [_selected_instance_id]
	var outcome := GameState.salvage_items(ids)
	AudioService.play(SoundEvent.Id.UI_ITEM_DESTROYED if outcome.is_ok else SoundEvent.Id.UI_DENY)
	if not outcome.is_ok:
		_feedback_label.visible = true
		_feedback_label.text = outcome.message
		return
	_salvage_done_label.text = salvage_ui_config.done_format.format(
		{
			"yield":
			SalvageYieldText.build_line(
				(outcome as SalvagePlan).total_yield, GameState.game_content, salvage_ui_config
			)
		}
	)
	_salvage_done_label.visible = true


func _hide_salvage_confirmation() -> void:
	_confirm_salvage.visible = false
	_salvage_button.visible = true


## "Verkaufen (6 Gold)"; geht es nicht (aktives Raster, geprägtes Relikt), ist der Knopf gesperrt
## und sein Tooltip nennt den Grund.
func _show_sell_button(selected_entry: GridItemEntry) -> void:
	if GameState.game_content.gold_config == null:
		_sell_button.visible = false
		return
	var ids: Array[String] = [selected_entry.instance_id]
	var check := GameState.check_sale(ids)
	var sale_value := ItemSaleValue.get_value(
		selected_entry.item_id,
		ItemQuality.get_tier(GameState.save_data.item_qualities, selected_entry.instance_id),
		GameState.game_content
	)
	_sell_button.text = sale_ui_config.sell_button_format.format(
		{"gold": sale_ui_config.format_gold(sale_value)}
	)
	_sell_button.disabled = not check.is_ok
	_sell_button.tooltip_text = check.message


## Verkaufen fragt erst nach und nennt zum Vergleich den Ertrag des Einschmelzens (PRD Gold 3.2).
func _on_sell_button_pressed() -> void:
	var selected_entry := _find_selected_entry()
	if selected_entry == null:
		return

	var ids: Array[String] = [selected_entry.instance_id]
	var check := GameState.check_sale(ids)
	if not check.is_ok:
		_feedback_label.visible = true
		_feedback_label.text = check.message
		return
	var item := GameState.game_content.get_item(selected_entry.item_id)
	var question_lines: Array[String] = [
		sale_ui_config.confirm_format.format(
			{
				"name": item.display_name,
				"gold": sale_ui_config.format_gold((check as SalePlan).gold_amount)
			}
		)
	]
	var salvage := GameState.check_salvage(ids)
	if salvage.is_ok:
		var yield_text := SalvageYieldText.build_line(
			(salvage as SalvagePlan).total_yield, GameState.game_content, salvage_ui_config
		)
		question_lines.append(sale_ui_config.compare_format.format({"yield": yield_text}))
	_append_unique_warning(question_lines, item)
	_confirm_sale_label.text = "\n".join(question_lines)
	_hide_destroy_confirmation()
	_hide_salvage_confirmation()
	_sell_button.visible = false
	_confirm_sale.visible = true


func _on_confirm_sale_pressed() -> void:
	_hide_sale_confirmation()
	if _selected_instance_id.is_empty():
		return

	var ids: Array[String] = [_selected_instance_id]
	var outcome := GameState.sell_items(ids)
	AudioService.play(SoundEvent.Id.GOLD_EARNED if outcome.is_ok else SoundEvent.Id.UI_DENY)
	if not outcome.is_ok:
		_feedback_label.visible = true
		_feedback_label.text = outcome.message
		return
	_salvage_done_label.text = sale_ui_config.done_format.format(
		{"gold": sale_ui_config.format_gold((outcome as SalePlan).gold_amount)}
	)
	_salvage_done_label.visible = true


## Ein Unikat geht beim Verkaufen und Einschmelzen verloren: eine eigene Warnung in der Rückfrage
## (PRD Boss-Ressourcen und Unikate 5.1).
func _append_unique_warning(question_lines: Array[String], item: ItemDef) -> void:
	var equipment := item as GridEquipmentItemDef
	var unique_config := _get_unique_config()
	if equipment == null or not equipment.is_unique() or unique_config == null:
		return
	question_lines.append(
		unique_config.loss_warning_format.format({"rarity": unique_config.rarity_name})
	)


func _get_unique_config() -> UniqueConfig:
	var gear_affixes := GameState.game_content.gear_affixes
	return gear_affixes.unique if gear_affixes != null else null


func _hide_sale_confirmation() -> void:
	_confirm_sale.visible = false
	_sell_button.visible = true


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


## Der Faktor der Qualität dieser Instanz auf ihre Werte (1.0 = Normal), damit die Werte hier zu
## denen im Infokasten und in den Endwerten passen.
func _get_quality_factor(selected_entry: GridItemEntry) -> float:
	var quality_tier := ItemQuality.get_tier(
		GameState.save_data.item_qualities, selected_entry.instance_id
	)
	return GameState.game_content.quality_config.get_stat_factor(quality_tier)


## Name des Items, bei einer Qualität mit Stufe und in deren Farbe; darunter die Zeilen der Qualität
## (Stufe mit Bonus, bei einem Kunstwerk Effekt und Erklärung), damit man sie auch nach dem
## Rechtsklick sieht und nicht nur im Infokasten.
func _show_name_and_quality(selected_entry: GridItemEntry, item: GridEquipmentItemDef) -> void:
	var quality_tier := ItemQuality.get_tier(
		GameState.save_data.item_qualities, selected_entry.instance_id
	)
	var quality_look := QualityLook.create(
		item,
		quality_tier,
		GameState.save_data.item_artwork_effects.get(selected_entry.instance_id, ""),
		GameState.game_content
	)
	if item.is_unique() and _get_unique_config() != null:
		quality_look = QualityLook.create_unique(item, quality_tier, GameState.game_content)
	_show_look(item.display_name, quality_look)


## Der Name (mit Look in dessen Farbe) und die Zeilen des Looks unter dem Kopf.
func _show_look(display_name: String, quality_look: QualityLook) -> void:
	for old_label in _quality_labels:
		old_label.get_parent().remove_child(old_label)
		old_label.free()
	_quality_labels.clear()

	if quality_look == null:
		_name_label.text = display_name
		_name_label.remove_theme_color_override(&"font_color")
		return

	_name_label.text = quality_look.name_text
	_name_label.add_theme_color_override(&"font_color", quality_look.color)
	var insert_index := _header.get_index() + 1
	for line_index in quality_look.lines.size():
		var quality_label := Label.new()
		quality_label.name = "QualityLine%d" % line_index
		quality_label.text = quality_look.lines[line_index]
		quality_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quality_label.theme_type_variation = &"DimLabel" if line_index > 0 else &"AccentLabel"
		# Der Preis eines Unikats und der Nachteil eines verfluchten Relikts stehen rot.
		if quality_look.danger_lines.has(quality_look.lines[line_index]):
			quality_label.theme_type_variation = &"DangerLabel"
		_content.add_child(quality_label)
		_content.move_child(quality_label, insert_index + line_index)
		_quality_labels.append(quality_label)
