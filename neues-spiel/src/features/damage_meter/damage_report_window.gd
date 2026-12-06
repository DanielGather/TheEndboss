class_name DamageReportWindow
extends Control
## Das Auswertungsfenster des Damage-Meters (PRD Damage-Meter A6): ein `UiModal` mit der Akzentfarbe
## des Meters (Regel 14) in der Linie unter dem Kopf und im Strich unter dem Reiter. Oben
## Gesamtschaden, Gesamt-DPS, Laufzeit, Kills und Overkill (Erklärungen als Tooltip), darunter
## Reiter: „Schaden“ (`DamageReportTable`: je Quelle alle Spalten, sortierbar, aufklappbar),
## „Verlauf“ (`DamageReportChartPage`: DPS-Verlauf mit Schaltern je Linie), „Karten“ und „Heilung“
## (`DamageReportSections`). Esc, ✕, ein Klick daneben und „Schließen“
## schließen es.
##
## Ein Baustein: Es entscheidet und zählt nichts, es zeigt das Zählwerk, das ihm `open_report` gibt,
## zur Laufzeit von dann (E8: nur der aktuelle Lauf). Wer es öffnet (Ergebnisbildschirm,
## Pausenmenü), hört auf `closed`. Es läuft auch im pausierten Baum (`PROCESS_MODE_ALWAYS`), als
## `top_level` liegt es über allem; geschlossen lässt es die Maus durch. Jede Auswertung beginnt
## auf dem ersten Reiter, nach DPS sortiert und zugeklappt.

## Das Fenster wurde geschlossen (✕, Esc, Klick daneben, „Schließen“).
signal closed

## Die Reiter in dieser Reihenfolge.
enum Tab { DAMAGE, CHART, CARDS, HEAL }

## Werte, Namen, Farben und Zahlenformate des Meters.
@export var meter_config: DamageMeterConfig
## Texte und Spalten des Fensters.
@export var ui_config: DamageReportUiConfig
## Namen der Seltenheiten der Karten.
@export var dungeon_ui: DungeonUiConfig
## Zeigt den Knopf „Mehr in der Enzyklopädie“ (Seite „Schadensstatistik“). Aus, wo er den Lauf
## verließe (Pausenmenü, Beute nach dem Boss-Sieg noch nicht abgeholt): Die Hauptszene schließt für
## die Enzyklopädie die Arena bzw. den Dungeon.
@export var shows_encyclopedia: bool = true

var _head_values: Array[Label] = []
var _head_captions: Array[Label] = []
var _cards_grid: GridContainer = null
var _heal_grid: GridContainer = null
var _absorb_grid: GridContainer = null

@onready var _modal: UiModal = %Modal
@onready var _head: HBoxContainer = %Head
@onready var _tabs: UiTabs = %Tabs
@onready var _table: DamageReportTable = %Table
@onready var _chart_page: DamageReportChartPage = %ChartBox
@onready var _cards_box: VBoxContainer = %CardsBox
@onready var _heal_box: VBoxContainer = %HealBox
@onready var _close_button: Button = %CloseButton
@onready var _encyclopedia_button: EncyclopediaButton = %EncyclopediaButton
@onready var _pages: Array[Control] = [%DamagePage, %ChartPage, %CardsPage, %HealPage]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_modal.title = ui_config.title
	_modal.set_accent(meter_config.accent_color)
	_modal.closed.connect(closed.emit)
	_tabs.set_marker_color(meter_config.accent_color)
	(
		_tabs
		. set_tabs(
			[
				ui_config.damage_tab_text,
				ui_config.chart_tab_text,
				ui_config.cards_tab_text,
				ui_config.heal_tab_text,
			]
		)
	)
	_tabs.tab_selected.connect(_show_page.bind(true))
	_close_button.text = ui_config.close_text
	_close_button.pressed.connect(close)
	_table.setup(meter_config, ui_config, GameState.game_content)
	_chart_page.setup(meter_config, ui_config, GameState.game_content)
	_build_head()


## Zeigt die Auswertung dieses Zählwerks zur Laufzeit `run_ms` (ms) und öffnet das Fenster.
func open_report(tally: DamageMeterTally, run_ms: float) -> void:
	_show_head(tally, run_ms)
	_table.show_tally(tally, run_ms)
	_chart_page.show_tally(tally, run_ms)
	var content := GameState.game_content
	_cards_grid = DamageReportSections.fill_cards(
		_cards_box, tally.get_card_picks(), ui_config, dungeon_ui, content.dungeon.upgrade_pool
	)
	for old_child in _heal_box.get_children():
		_heal_box.remove_child(old_child)
		old_child.queue_free()
	_heal_grid = DamageReportSections.add_heals(
		_heal_box, tally.get_heals(), run_ms, meter_config, ui_config
	)
	_absorb_grid = DamageReportSections.add_absorbs(
		_heal_box, tally.get_absorbs(), meter_config, ui_config
	)
	_encyclopedia_button.visible = shows_encyclopedia
	_modal.open()
	select_tab(Tab.DAMAGE)


func close() -> void:
	_modal.close()


func is_open() -> bool:
	return _modal.is_open()


## Wählt diesen Reiter (`Tab`); der Fokus geht mit (sonst trüge ein anderer Reiter den Fokusrahmen
## und es sähe aus wie zwei gewählte).
func select_tab(index: int) -> void:
	_tabs.select(index)
	_show_page(index, false)


func get_selected_tab() -> int:
	return _tabs.get_selected()


func get_tab_titles() -> Array[String]:
	var titles: Array[String] = []
	for button in _tabs.get_tab_buttons():
		titles.append(button.text)
	return titles


## Der Inhalt eines Reiters.
func get_page(index: int) -> Control:
	return _pages[index]


## Die Werte des Kopfs: Gesamtschaden, Gesamt-DPS, Laufzeit, Kills, Overkill.
func get_head_texts() -> Array[String]:
	var texts: Array[String] = []
	for value_label in _head_values:
		texts.append(value_label.text)
	return texts


## Die Überschriften des Kopfs in derselben Reihenfolge.
func get_head_captions() -> Array[String]:
	var texts: Array[String] = []
	for caption_label in _head_captions:
		texts.append(caption_label.text)
	return texts


func get_table() -> DamageReportTable:
	return _table


func get_chart_page() -> DamageReportChartPage:
	return _chart_page


## Die gewählten Karten zeilenweise („0:30 | Feuerwelle | Normal | Stufe 1“), ohne Karten der
## Hinweis.
func get_card_lines() -> Array[String]:
	if _cards_grid == null:
		return [ui_config.cards_empty_text] as Array[String]
	return DamageReportSections.get_lines(_cards_grid)


## Die Plaketten der Seltenheiten in der Reihenfolge der Karten.
func get_card_badges() -> Array[RatingBadge]:
	var badges: Array[RatingBadge] = []
	if _cards_grid == null:
		return badges
	for cell in _cards_grid.get_children():
		if cell is RatingBadge:
			badges.append(cell as RatingBadge)
	return badges


## Die Heilung zeilenweise mit Summenzeile, ohne Heilung der Hinweis.
func get_heal_lines() -> Array[String]:
	if _heal_grid == null:
		return [ui_config.heal_empty_text] as Array[String]
	return DamageReportSections.get_lines(_heal_grid)


## Der Absorb zeilenweise, ohne Absorb der Hinweis.
func get_absorb_lines() -> Array[String]:
	if _absorb_grid == null:
		return [ui_config.absorb_empty_text] as Array[String]
	return DamageReportSections.get_lines(_absorb_grid)


func get_close_button() -> Button:
	return _close_button


func get_encyclopedia_button() -> EncyclopediaButton:
	return _encyclopedia_button


## Fünf Kennzahlen im Kopf: Überschrift (mit Erklärung als Tooltip) über dem Wert.
func _build_head() -> void:
	var captions: Array[String] = [
		ui_config.head_total_text,
		ui_config.head_dps_text,
		ui_config.head_time_text,
		ui_config.head_kills_text,
		ui_config.head_overkill_text,
	]
	var tooltips: Array[String] = [
		ui_config.head_total_tooltip,
		ui_config.head_dps_tooltip,
		ui_config.head_time_tooltip,
		"",
		ui_config.head_overkill_tooltip,
	]
	for index in captions.size():
		var block := VBoxContainer.new()
		block.theme_type_variation = &"TightVBox"
		block.custom_minimum_size.x = ui_config.head_block_min_width_px
		block.tooltip_text = tooltips[index]
		block.mouse_filter = (
			Control.MOUSE_FILTER_PASS
			if not tooltips[index].is_empty()
			else Control.MOUSE_FILTER_IGNORE
		)
		var caption := Label.new()
		caption.theme_type_variation = &"HintLabel"
		caption.text = captions[index]
		block.add_child(caption)
		var value := Label.new()
		value.theme_type_variation = &"ValueTitleLabel"
		block.add_child(value)
		_head.add_child(block)
		_head_captions.append(caption)
		_head_values.append(value)


func _show_head(tally: DamageMeterTally, run_ms: float) -> void:
	var texts: Array[String] = [
		DamageMeterTexts.format_amount(tally.get_total_effective(), meter_config),
		DamageMeterTexts.format_rate(tally.get_total_dps(run_ms), meter_config),
		ElapsedTimeFormat.format_elapsed(run_ms / 1000.0),
		GermanNumberFormat.format_whole_number(tally.get_kill_count()),
		DamageMeterTexts.format_amount(tally.get_total_overkill(), meter_config),
	]
	for index in texts.size():
		_head_values[index].text = texts[index]


## Zeigt nur den Inhalt dieses Reiters und gibt seinem Knopf den Fokus; `animated` blendet ihn
## weich ein.
func _show_page(index: int, animated: bool) -> void:
	for page_index in _pages.size():
		_pages[page_index].visible = page_index == index
	_tabs.get_tab_buttons()[index].grab_focus()
	if animated:
		_animate_page_in.call_deferred(_pages[index])


## Blendet den Inhalt des Reiters ein, nachdem der Container ihn platziert hat (deshalb verzögert).
func _animate_page_in(page: Control) -> void:
	UiMotion.fade_slide_in(page)
