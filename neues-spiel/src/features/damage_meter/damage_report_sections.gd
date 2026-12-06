class_name DamageReportSections
extends RefCounted
## Die Reiter „Karten“ und „Heilung“ des Auswertungsfensters (PRD Damage-Meter A6, E5, E6), gebaut
## in einen leeren Kasten: Karten als Tabelle (Zeit, Karte, Seltenheit als Plakette mit Farbe und
## Wort, Stufe), Verschmelzungen und Wandlungen erkennbar an ihrer Seltenheit; Heilung je Quelle mit
## Summe, HPS und Anteil samt Summenzeile, Absorb der Barriere (Summenzeile nur bei mehreren
## Quellen). Ohne Einträge steht ein Hinweis. `get_lines` liest eine Tabelle zeilenweise
## („Feuerwelle | Normal | …“) zum Prüfen.

const RatingBadgeScene = preload("res://src/ui/rating_badge.tscn")
## Trennt die Zellen einer Zeile in `get_lines`.
const CELL_SEPARATOR: String = " | "
const CARD_COLUMNS: int = 4
const HEAL_COLUMNS: int = 4
const ABSORB_COLUMNS: int = 2


## Die gewählten Karten in `box` (vorher geleert); gibt die Tabelle zurück, ohne Karten null.
static func fill_cards(
	box: VBoxContainer,
	picks: Array[DamageMeterCardPick],
	ui_config: DamageReportUiConfig,
	dungeon_ui: DungeonUiConfig,
	pool: UpgradePoolConfig
) -> GridContainer:
	_clear(box)
	if picks.is_empty():
		box.add_child(_hint(ui_config.cards_empty_text))
		return null
	box.add_child(_hint(ui_config.cards_hint_text))
	var grid := _grid(CARD_COLUMNS)
	box.add_child(grid)
	var width := ui_config.section_value_column_px
	grid.add_child(_head(ui_config.card_time_text, width / 2.0, HORIZONTAL_ALIGNMENT_RIGHT))
	grid.add_child(_head(ui_config.card_name_text, 0.0, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(_head(ui_config.card_rarity_text, 0.0, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(_head(ui_config.card_level_text, 0.0, HORIZONTAL_ALIGNMENT_LEFT))
	for pick in picks:
		grid.add_child(_cell(ElapsedTimeFormat.format_elapsed(pick.run_ms / 1000.0), true))
		grid.add_child(_cell(pick.label, false))
		var badge := RatingBadgeScene.instantiate() as RatingBadge
		grid.add_child(badge)
		badge.show_rating(
			dungeon_ui.get_rarity_text(pick.rarity).capitalize(), pool.get_color(pick.rarity)
		)
		grid.add_child(_cell(ui_config.stage_format.format({"level": str(pick.level)}), false))
	return grid


## Die Heilung je Quelle mit Summe, HPS und Anteil und einer Summenzeile, unter einer Überschrift in
## `box` (nicht geleert); gibt die Tabelle zurück, ohne Heilung null.
static func add_heals(
	box: VBoxContainer,
	heals: Array[DamageMeterAmount],
	run_ms: float,
	meter_config: DamageMeterConfig,
	ui_config: DamageReportUiConfig
) -> GridContainer:
	box.add_child(_heading(ui_config.heal_heading_text, ""))
	if heals.is_empty():
		box.add_child(_hint(ui_config.heal_empty_text))
		return null
	var grid := _grid(HEAL_COLUMNS)
	box.add_child(grid)
	var width := ui_config.section_value_column_px
	grid.add_child(_head(ui_config.heal_source_text, 0.0, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(_head(ui_config.heal_amount_text, width, HORIZONTAL_ALIGNMENT_RIGHT))
	var hps_head := _head(ui_config.heal_hps_text, width, HORIZONTAL_ALIGNMENT_RIGHT)
	hps_head.tooltip_text = ui_config.heal_hps_tooltip
	hps_head.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(hps_head)
	grid.add_child(_head(ui_config.heal_share_text, width, HORIZONTAL_ALIGNMENT_RIGHT))
	var total := 0.0
	for heal in heals:
		total += heal.amount
	var seconds := run_ms / 1000.0
	for heal in heals:
		var source_name: String = meter_config.heal_source_names.get(
			heal.source_id, String(heal.source_id)
		)
		_add_heal_row(grid, source_name, heal.amount, seconds, total, meter_config)
	var total_cells := _add_heal_row(
		grid, ui_config.total_text, total, seconds, total, meter_config
	)
	for total_cell in total_cells:
		total_cell.theme_type_variation = &"SlotLabel"
	return grid


## Was die Barriere geschluckt hat, unter einer Überschrift in `box` (nicht geleert); gibt die
## Tabelle zurück, ohne Absorb null.
static func add_absorbs(
	box: VBoxContainer,
	absorbs: Array[DamageMeterAmount],
	meter_config: DamageMeterConfig,
	ui_config: DamageReportUiConfig
) -> GridContainer:
	box.add_child(_heading(ui_config.absorb_heading_text, ui_config.absorb_tooltip))
	if absorbs.is_empty():
		box.add_child(_hint(ui_config.absorb_empty_text))
		return null
	var grid := _grid(ABSORB_COLUMNS)
	box.add_child(grid)
	var width := ui_config.section_value_column_px
	grid.add_child(_head(ui_config.heal_source_text, 0.0, HORIZONTAL_ALIGNMENT_LEFT))
	grid.add_child(_head(ui_config.absorb_amount_text, width, HORIZONTAL_ALIGNMENT_RIGHT))
	var total := 0.0
	for absorb in absorbs:
		total += absorb.amount
		var source_name: String = meter_config.absorb_source_names.get(
			absorb.source_id, String(absorb.source_id)
		)
		grid.add_child(_cell(source_name, false))
		grid.add_child(_cell(DamageMeterTexts.format_amount(absorb.amount, meter_config), true))
	if absorbs.size() > 1:
		for total_text: String in [
			ui_config.total_text, DamageMeterTexts.format_amount(total, meter_config)
		]:
			var total_cell := _cell(total_text, total_text != ui_config.total_text)
			total_cell.theme_type_variation = &"SlotLabel"
			grid.add_child(total_cell)
	return grid


## Die Zeilen einer Tabelle ohne Überschrift, Zellen getrennt durch `CELL_SEPARATOR`.
static func get_lines(grid: GridContainer) -> Array[String]:
	var lines: Array[String] = []
	var cells := grid.get_children()
	for start in range(grid.columns, cells.size(), grid.columns):
		var texts: Array[String] = []
		for cell: Node in cells.slice(start, start + grid.columns):
			texts.append(
				(cell as RatingBadge).get_text() if cell is RatingBadge else (cell as Label).text
			)
		lines.append(CELL_SEPARATOR.join(texts))
	return lines


## Leert einen Kasten.
static func _clear(box: Container) -> void:
	for old_child in box.get_children():
		box.remove_child(old_child)
		old_child.queue_free()


static func _add_heal_row(
	grid: GridContainer,
	source_name: String,
	amount: float,
	seconds: float,
	total: float,
	meter_config: DamageMeterConfig
) -> Array[Label]:
	var cells: Array[Label] = [
		_cell(source_name, false),
		_cell(DamageMeterTexts.format_amount(amount, meter_config), true),
		_cell(
			DamageMeterTexts.format_rate(amount / seconds if seconds > 0.0 else 0.0, meter_config),
			true
		),
		_cell(DamageMeterTexts.format_share(amount, total, meter_config), true),
	]
	for cell in cells:
		grid.add_child(cell)
	return cells


static func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	return grid


static func _heading(text: String, tooltip: String) -> Label:
	var heading := Label.new()
	heading.theme_type_variation = &"SectionHeadingLabel"
	heading.text = text
	heading.tooltip_text = tooltip
	if not tooltip.is_empty():
		heading.mouse_filter = Control.MOUSE_FILTER_PASS
	return heading


static func _head(text: String, width: float, alignment: HorizontalAlignment) -> Label:
	var head := Label.new()
	head.theme_type_variation = &"HintLabel"
	head.text = text
	head.custom_minimum_size.x = width
	head.horizontal_alignment = alignment
	return head


static func _cell(text: String, is_number: bool) -> Label:
	var cell := Label.new()
	cell.text = text
	if is_number:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return cell


static func _hint(text: String) -> Label:
	var hint := Label.new()
	hint.theme_type_variation = &"DimLabel"
	hint.text = text
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return hint
