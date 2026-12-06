class_name UpgradePanel
extends VBoxContainer
## Das Verbessern-Fenster (UpgradePanel.tsx in TheIdle): Für das per Rechtsklick gewählte Item
## (Beschluss 39) zeigt es die aktuelle Stufe, die nächste Stufe (Zuwachs, Gesamtbonus und die Werte
## danach), die Kosten mit der vorhandenen Menge und den Knopf "Verbessern". Ist alles verbessert,
## steht "Höchste Stufe erreicht." da, hat das Item keine Stufen, "Nicht verbesserbar" (beides ohne
## Knopf). Die Werte des Items stehen immer da: die der nächsten Stufe, sonst die aktuellen.
##
## Das Panel liest nur den `GameState` und ruft dessen Aktion `upgrade_item` auf; den Grund, warum
## ein Verbessern nicht geht, fragt es mit `check_item_upgrade` (Code und Meldung der Domain, in der
## Referenz ruft das Panel `planItemUpgrade` selbst auf). Die Werte der nächsten Stufe rechnet
## `CharacterStats.compute_item_stats`: dieselbe Skalierung wie die Endwerte. Es hält keinen
## Spielzustand (Beschluss 35): `refresh()` liest den Stand neu, einmal in `_ready()` und bei jedem
## Signal, das die Anzeige ändert; nur die gewählte Instanz und die Meldung sind Zustand der
## Oberfläche. Ist die gewählte Instanz nicht mehr in einem Raster (oder das Spiel nicht geladen),
## ist nichts gewählt. Die Texte stehen in der `UpgradeUiConfig`.
##
## Gliederung (PRD GUI-Untermenüs P1): Kopf mit Name und „Art · Größe“, Stufe mit Marken, die Werte
## als „jetzt → danach“, Kosten („2 nötig · 30 da“) mit dem breiten Knopf „Verbessern“, bei einem
## Stab die Runen, dann „Weitere Aktionen“ (Einschmelzen, Verkaufen) und ganz unten Zerstören.

## Texte und Breite des Fensters.
@export var ui_config: UpgradeUiConfig
## Texte des Einschmelzens (Knopf, Rückfrage, Ertrag).
@export var salvage_ui_config: SalvageUiConfig
## Texte von Gold und Verkaufen.
@export var sale_ui_config: SaleUiConfig
## „Art · Größe“ unter dem Namen (dieselbe Zeile wie im Infokasten).
@export var grid_ui_config: InventoryGridUiConfig

var _selected_instance_id: String = ""
## Zeilen zur Qualität des gewählten Items (Stufe, bei einem Kunstwerk der Effekt) unter der Stufe.
var _quality_labels: Array[Label] = []

@onready var _titled_panel: TitledPanel = %TitledPanel
@onready var _no_selection_label: Label = %NoSelectionLabel
@onready var _content: VBoxContainer = %Content
@onready var _icon: ItemIcon = %Icon
@onready var _header: HBoxContainer = %Header
@onready var _name_label: Label = %NameLabel
@onready var _sub_label: Label = %SubLabel
@onready var _level_label: Label = %LevelLabel
@onready var _level_pips: Label = %LevelPips
@onready var _next_step_heading: Label = %NextStepHeading
@onready var _stat_changes: GridContainer = %StatChanges
@onready var _stat_list: ItemStatList = %StatList
@onready var _cost_heading: Label = %CostHeading
@onready var _materials: RecipeMaterials = %Materials
@onready var _max_level_label: Label = %MaxLevelLabel
@onready var _upgrade_button: Button = %UpgradeButton
@onready var _blocked_label: Label = %BlockedLabel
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
	_cost_heading.text = ui_config.cost_heading.to_upper()
	_rune_heading.text = ui_config.rune_heading.to_upper()
	_more_heading.text = ui_config.more_actions_heading.to_upper()
	_max_level_label.text = ui_config.max_level_reached
	_upgrade_button.text = ui_config.upgrade_button
	_upgrade_button.pressed.connect(_on_upgrade_button_pressed)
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
	GameState.item_upgrades_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	refresh()


## Wählt das Item mit dieser Instanz-ID (leer = nichts gewählt) und nimmt die Meldung des letzten
## Verbesserns weg.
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
	_show_sub_line(game_content.get_item(selected_entry.item_id))
	var is_relic := game_content.get_item(selected_entry.item_id) is RelicItemDef
	_salvage_button.visible = not is_relic and not _confirm_salvage.visible
	_sell_button.visible = not is_relic and not _confirm_sale.visible
	if is_relic:
		_show_relic(selected_entry)
		return
	var item := game_content.get_item(selected_entry.item_id) as GridEquipmentItemDef
	var upgrade_steps := game_content.item_upgrade_config.get_steps(selected_entry.item_id)
	var current_level := ItemUpgrade.get_item_upgrade_level(
		GameState.save_data.item_upgrades, selected_entry.instance_id
	)

	_show_sell_button(selected_entry)
	_icon.show_item(item)
	_show_name_and_quality(selected_entry, item)
	_level_label.text = _build_level_text(
		selected_entry.item_id, current_level, upgrade_steps.size()
	)
	_level_pips.visible = not upgrade_steps.is_empty()
	_level_pips.text = (
		ui_config.level_pip_filled.repeat(current_level)
		+ ui_config.level_pip_empty.repeat(upgrade_steps.size() - current_level)
	)

	if item is StaffItemDef:
		_show_staff(selected_entry)
		return
	_level_label.visible = true

	var has_next_step := current_level < upgrade_steps.size()
	_next_step_heading.visible = true
	_stat_list.visible = not has_next_step
	_stat_changes.visible = has_next_step
	_cost_heading.visible = has_next_step
	_materials.visible = has_next_step
	_upgrade_button.visible = has_next_step
	# "Höchste Stufe erreicht." gibt es nur für ein Item mit Stufen, alle sind erreicht.
	_max_level_label.visible = not upgrade_steps.is_empty() and not has_next_step
	if not has_next_step:
		_next_step_heading.text = ui_config.current_stats_heading.to_upper()
		_stat_list.show_stats(
			CharacterStats.compute_item_stats(
				selected_entry.item_id,
				current_level,
				game_content,
				null,
				_get_quality_factor(selected_entry),
				null,
				_get_item_affixes(selected_entry)
			)
		)
		_blocked_label.visible = false
		return

	var next_step := upgrade_steps[current_level]
	var bonus_after_upgrade := ItemUpgrade.get_upgrade_bonus_percent(
		selected_entry.item_id, current_level + 1, game_content.item_upgrade_config
	)
	_next_step_heading.text = (
		(
			ui_config.next_step_format
			% [_format_percent(next_step.bonus_percent), _format_percent(bonus_after_upgrade)]
		)
		. to_upper()
	)
	_show_stat_changes(selected_entry, current_level)
	_materials.show_materials(
		next_step.cost,
		game_content,
		GameState.save_data.holdings.get_quantities(),
		ui_config.cost_amount_format
	)

	var blocker := GameState.check_item_upgrade(selected_entry.instance_id)
	_upgrade_button.disabled = not blocker.is_ok
	_blocked_label.visible = not blocker.is_ok
	_blocked_label.text = blocker.message


## Ein Stab hat keine Werte und keine Stufen: Statt ihrer zeigt das Fenster seine Runen (PRD
## Stäbe/Runen/Passivbaum 5.7).
func _show_staff(selected_entry: GridItemEntry) -> void:
	for hidden: Control in [
		_level_label,
		_level_pips,
		_next_step_heading,
		_stat_changes,
		_stat_list,
		_cost_heading,
		_materials,
		_upgrade_button,
		_max_level_label,
		_blocked_label
	]:
		hidden.visible = false
	_rune_heading.visible = true
	_rune_panel.visible = true
	_rune_panel.show_staff(selected_entry.instance_id)


## Die gewürfelten Werte dieses Stücks (PRD Item-Affixe 4.1), oder `null` (Stab, Rahmen).
func _get_item_affixes(selected_entry: GridItemEntry) -> ItemAffixes:
	return GameState.save_data.meta_progression.gear.get_affixes(selected_entry.instance_id)


## Je Wert eine Zeile: Name links, „jetzt → danach“ rechts.
func _show_stat_changes(selected_entry: GridItemEntry, current_level: int) -> void:
	var game_content := GameState.game_content
	var quality_factor := _get_quality_factor(selected_entry)
	var item_affixes := _get_item_affixes(selected_entry)
	var before := CharacterStats.compute_item_stats(
		selected_entry.item_id,
		current_level,
		game_content,
		null,
		quality_factor,
		null,
		item_affixes
	)
	var after := CharacterStats.compute_item_stats(
		selected_entry.item_id,
		current_level + 1,
		game_content,
		null,
		quality_factor,
		null,
		item_affixes
	)
	for old_cell in _stat_changes.get_children():
		_stat_changes.remove_child(old_cell)
		old_cell.queue_free()
	for definition in Stats.get_definitions():
		if after.get_value(definition.key) == 0.0:
			continue
		var name_cell := Label.new()
		name_cell.text = definition.label
		name_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stat_changes.add_child(name_cell)
		var value_cell := Label.new()
		value_cell.theme_type_variation = &"AccentLabel"
		value_cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_cell.text = (
			ui_config
			. stat_change_format
			. format(
				{
					"before":
					Stats.format_bonus_value(definition, before.get_value(definition.key)),
					"after": Stats.format_bonus_value(definition, after.get_value(definition.key)),
				}
			)
		)
		_stat_changes.add_child(value_cell)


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
	# Nur Ausrüstung lässt sich verbessern: Material, Taschen und Stationen zeigt das Fenster nie.
	if selected_entry == null:
		return null
	var item := GameState.game_content.get_item(selected_entry.item_id)
	if not (item is GridEquipmentItemDef or item is RelicItemDef):
		return null
	return selected_entry


## Ein Relikt lässt sich nicht verbessern, nur zerstören (PRD_Sockel_Praegen 4.5): Name, Stufe und
## Wurf wie im Infokasten, ohne Stufen, Werte und Kosten.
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
	_level_label.text = ""
	for hidden_part: Control in [
		_level_pips,
		_next_step_heading,
		_stat_changes,
		_stat_list,
		_cost_heading,
		_materials,
		_upgrade_button,
		_blocked_label
	]:
		hidden_part.visible = false
	_max_level_label.visible = false


## "Stufe 1 / 3 · +5 % auf alle Werte" (der Zusatz ab Stufe 1), ohne Stufen "Nicht verbesserbar".
func _build_level_text(item_id: String, current_level: int, step_count: int) -> String:
	if step_count == 0:
		return ui_config.not_upgradable

	var level_text := ui_config.level_format % [current_level, step_count]
	if current_level > 0:
		var total_bonus := ItemUpgrade.get_upgrade_bonus_percent(
			item_id, current_level, GameState.game_content.item_upgrade_config
		)
		level_text += ui_config.level_bonus_format % _format_percent(total_bonus)
	return level_text


## Ein Prozentwert ohne überflüssige Nullen ("5", "7.5"), gerundet wie die übrigen Werte.
func _format_percent(percent_value: float) -> String:
	return Stats.format_stat_value(Stats.StatFormat.NUMBER, percent_value)


func _on_upgrade_button_pressed() -> void:
	if _selected_instance_id.is_empty():
		return

	var outcome := GameState.upgrade_item(_selected_instance_id)
	_feedback_label.visible = not outcome.is_ok
	_feedback_label.text = outcome.message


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
	if ItemUpgrade.get_item_upgrade_level(GameState.save_data.item_upgrades, ids[0]) > 0:
		question_lines.append(salvage_ui_config.upgrade_not_refunded)
	var relic_count := GameState.get_relics().get_sockets(ids[0]).size()
	if relic_count > 0:
		var lost_format := CountText.pick(
			relic_count,
			salvage_ui_config.relics_lost_one_format,
			salvage_ui_config.relics_lost_format
		)
		question_lines.append(lost_format.format({"count": relic_count}))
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
	if ItemUpgrade.get_item_upgrade_level(GameState.save_data.item_upgrades, ids[0]) > 0:
		question_lines.append(salvage_ui_config.upgrade_not_refunded)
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
	var quality_look := QualityLook.create(
		item,
		ItemQuality.get_tier(GameState.save_data.item_qualities, selected_entry.instance_id),
		GameState.save_data.item_artwork_effects.get(selected_entry.instance_id, ""),
		GameState.game_content
	)
	_show_look(item.display_name, quality_look)


## Der Name (mit Look in dessen Farbe) und die Zeilen des Looks unter der Stufe.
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
		_content.add_child(quality_label)
		_content.move_child(quality_label, insert_index + line_index)
		_quality_labels.append(quality_label)
