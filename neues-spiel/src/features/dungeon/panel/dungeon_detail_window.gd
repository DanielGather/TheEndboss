class_name DungeonDetailWindow
extends Control
## Das Detailfenster eines Dungeons (PRD UI-Überarbeitung 5.3, Etappe 7): ein `UiModal`,
## zweispaltig. Links die `DungeonBar` (Fortschritt, Stufenpfeile, Modifikatoren, Stärke und
## Bewertung, Vorbereitung, "Dungeon betreten"), rechts Reiter mit den Seiten der gewählten Stufe
## (Überblick, Gegner, Elite, Affixe, Drops, Stärke und Stufen; nur die, die es gibt) und "Alle
## Regeln", das die ganze Box als eigenes Fenster anheftet. Fensterkopf und Reiter-Strich tragen die
## Akzentfarbe des Dungeons (Regel 14). Ein Baustein: Er zeigt, was ihm das Panel gibt, und meldet
## Wünsche per Signal. Als `top_level` liegt es über der ganzen Hauptszene; geschlossen lässt es die
## Maus durch.
##
## PRD GUI-Untermenüs P8: Die linke Spalte scrollt nur in der Mitte (Stufe, Vorbereitung), Kopf und
## "Dungeon betreten" stehen fest (`DungeonBar`). Der Enzyklopädie-Knopf steht rechts in der
## Reiterzeile. Beim Öffnen hat "Dungeon betreten" den Fokus; ist der Start gesperrt, der erste
## Reiter. Das Bild im Kopf läuft, solange das Fenster offen ist (außer mit "Animationen
## reduzieren").

## Der Spieler will alle Regeln des Dungeons sehen.
signal rules_requested

## Die Seiten der Info-Box, die als Reiter erscheinen (in dieser Reihenfolge, nur vorhandene). Der
## Rest (Fähigkeiten, Upgrades, Talente, Relikte …) steht unter "Alle Regeln".
const TAB_CATEGORIES: Array[InfoSection.Category] = [
	InfoSection.Category.OVERVIEW,
	InfoSection.Category.ENEMIES,
	InfoSection.Category.ELITES,
	InfoSection.Category.AFFIXES,
	InfoSection.Category.DROPS,
	InfoSection.Category.LADDER,
]

var _info: DungeonInfoData = null
var _tab_categories: Array[InfoSection.Category] = []

@onready var _modal: UiModal = %Modal
@onready var _left: Control = %Left
@onready var _bar: DungeonBar = %Bar
@onready var _tabs: UiTabs = %Tabs
@onready var _scroll: ScrollContainer = %Scroll
@onready var _info_panel: DungeonInfoPanel = %InfoPanel
@onready var _rules_button: Button = %RulesButton
@onready var _encyclopedia_button: EncyclopediaButton = %EncyclopediaButton


func _ready() -> void:
	_info_panel.is_wide = true
	_info_panel.show_title = false
	_info_panel.custom_minimum_size.x = 0.0
	_tabs.tab_selected.connect(_show_page.bind(true))
	_rules_button.pressed.connect(rules_requested.emit)
	_encyclopedia_button.pressed.connect(close)
	_modal.closed.connect(_bar.get_portrait().set_playing.bind(false))


## Maße und Texte (das Panel setzt sie einmal).
func setup(ui_config: DungeonUiConfig) -> void:
	_left.custom_minimum_size.x = ui_config.detail_left_width_px
	_info_panel.column_count = ui_config.detail_info_columns
	_rules_button.text = ui_config.rules_button


## Name im Kopf und Akzentfarbe (Linie unter dem Kopf, Reiter-Strich); `dungeon_id` für den Knopf
## zur Enzyklopädie.
func show_dungeon(dungeon_name: String, accent_color: Color, dungeon_id: String = "") -> void:
	_encyclopedia_button.subject_id = EncyclopediaSource.DUNGEON_PREFIX + dungeon_id
	_modal.title = dungeon_name
	_modal.set_accent(accent_color)
	_tabs.set_marker_color(accent_color)


## Die Reiter aus dieser Info-Box (gewählte Stufe). Der gewählte Reiter bleibt; `animated` blendet
## seinen Inhalt weich ein (Stufenwechsel).
func show_pages(info: DungeonInfoData, animated: bool) -> void:
	_info = info
	_tab_categories.clear()
	var titles: Array[String] = []
	var present := info.get_categories()
	for category in TAB_CATEGORIES:
		if present.has(category):
			_tab_categories.append(category)
			titles.append(_info_panel.texts.get_category_label(category))
	_tabs.set_tabs(titles)
	_show_page(_tabs.get_selected(), animated)


## Öffnet das Fenster auf dem ersten Reiter; "Dungeon betreten" hat den Fokus, ist der Start
## gesperrt, der erste Reiter.
func open() -> void:
	_tabs.select(0)
	_show_page(0, false)
	_scroll.scroll_vertical = 0
	_modal.open()
	_bar.get_portrait().set_playing(not InterfaceService.is_motion_reduced())
	var enter_button := _bar.get_enter_button()
	var tab_buttons := _tabs.get_tab_buttons()
	if enter_button.disabled and not tab_buttons.is_empty():
		tab_buttons[0].grab_focus()
	else:
		enter_button.grab_focus()


func close() -> void:
	_modal.close()


func is_open() -> bool:
	return _modal.is_open()


## Die linke Spalte.
func get_bar() -> DungeonBar:
	return _bar


## Die Vorbereitung in der linken Spalte.
func get_preparation() -> ConsumablePreparation:
	return _bar.get_preparation()


func get_rules_button() -> Button:
	return _rules_button


## Wählt diesen Reiter (zum Bedienen und Prüfen).
func select_tab(index: int) -> void:
	_tabs.select(index)
	_show_page(index, true)


func get_selected_tab() -> int:
	return _tabs.get_selected()


func get_tab_titles() -> Array[String]:
	var titles: Array[String] = []
	for button in _tabs.get_tab_buttons():
		titles.append(button.text)
	return titles


func get_info_panel() -> DungeonInfoPanel:
	return _info_panel


func _show_page(index: int, animated: bool) -> void:
	if _info == null or index >= _tab_categories.size():
		return
	_info_panel.show_info(_info, [_tab_categories[index]] as Array[InfoSection.Category])
	if animated:
		_animate_page_in.call_deferred()


## Blendet den Inhalt des Reiters ein, nachdem der Container ihn platziert hat (deshalb verzögert).
func _animate_page_in() -> void:
	UiMotion.fade_slide_in(_info_panel)
