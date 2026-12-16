class_name BossDetailWindow
extends Control
## Das Detailfenster eines Bosses (PRD UI-Überarbeitung 5.2, Etappe 6): ein `UiModal`, zweispaltig.
## Links fest: das Bild mit Schein in der Akzentfarbe (es bewegt sich, solange das Fenster offen
## ist), Versuche, Siege und Bestzeit, die Bedingungen zum Anhaken (PRD Boss-Bedingungen, Etappe 2),
## was sie erhöhen, Belohnung, Stärke gegen Ziel als Balken, Bewertung und "Kampf beginnen" (hat
## den Fokus: Enter startet). Rechts Reiter: die Regeln des Kampfes und die Seiten zur Auswahl
## (Stärke und Stufen, Beute, beim Seelenhirten Ausrüstung); eine neue Auswahl blendet weich
## ein. Ein Baustein: Er kennt weder den `GameState` noch die Arena, er zeigt, was ihm die
## `show_*`-Funktionen sagen, und meldet Auswahl und Kampf per Signal. Als `top_level` liegt es
## über der ganzen Hauptszene (Ankerfläche ist das Fenster), obwohl es im Panel der Boss-Auswahl
## steckt; geschlossen lässt es die Maus durch.
##
## PRD GUI-Untermenüs P9 (wie das Dungeon-Detail, P8): Die linke Spalte hat drei Gruppen. Der Kopf
## (Bild, Bilanz) und die Aktion (Sperrhinweis, "Kampf beginnen") stehen fest; dazwischen scrollt
## bei Bedarf die Gruppe Bedingungen, damit "Kampf beginnen" bei jeder UI-Größe ohne Scrollen
## sichtbar bleibt. Pfeiltasten und Tab führen zu den Bedingungen, Enter hakt sie an; unter ihnen
## steht die Wirkung der Bedingung unter der Maus oder mit dem Fokus. Beim Öffnen hat "Kampf
## beginnen" den Fokus, ist der Kampf gesperrt, der erste Reiter. Der Enzyklopädie-Knopf steht
## rechts in der Reiterzeile; bei nur einem Reiter ist die Reiterzeile verborgen, der Knopf bleibt
## rechts oben und hat bei gesperrtem Kampf den Fokus (P15: ein einzelner Reiter ist kein Reiter).

## Der Spieler hat die Auswahl geändert; jetzt sind diese Bedingungen angehakt.
signal conditions_changed(condition_ids: PackedStringArray)
## Der Spieler will den Kampf beginnen.
signal fight_requested


## Ein Reiter: welche Daten mit welchen Seiten.
class TabPage:
	extends RefCounted
	var info: DungeonInfoData
	var categories: Array[InfoSection.Category] = []


var _ui_config: BossSelectUiConfig = null
## Die gezeigten Bedingungen, in der Reihenfolge ihrer Kästchen.
var _conditions: Array[BossAffixDef] = []
## Der Text unter den Bedingungen, solange keine gezeigt wird.
var _default_hint: String = ""
var _pages: Array[TabPage] = []

@onready var _modal: UiModal = %Modal
@onready var _left: Control = %Left
@onready var _portrait: PortraitView = %Portrait
@onready var _record_label: Label = %RecordLabel
@onready var _condition_heading: Label = %ConditionHeading
@onready var _condition_grid: GridContainer = %ConditionGrid
@onready var _condition_hint: Label = %ConditionHintLabel
@onready var _scaling_label: Label = %ScalingLabel
@onready var _reward_label: Label = %RewardLabel
@onready var _power_label: Label = %PowerLabel
@onready var _power_bar: ProgressBar = %PowerBar
@onready var _rating_badge: RatingBadge = %RatingBadge
@onready var _fight_button: Button = %FightButton
@onready var _start_block_label: Label = %StartBlockLabel
@onready var _tabs: UiTabs = %Tabs
@onready var _scroll: ScrollContainer = %Scroll
@onready var _encyclopedia_button: EncyclopediaButton = %EncyclopediaButton
@onready var _info_panel: DungeonInfoPanel = %InfoPanel


func _ready() -> void:
	_info_panel.is_wide = true
	_info_panel.show_title = false
	_info_panel.custom_minimum_size.x = 0.0
	_fight_button.pressed.connect(fight_requested.emit)
	_tabs.tab_selected.connect(_show_page.bind(true))
	_modal.closed.connect(_on_closed)
	_encyclopedia_button.pressed.connect(close)


## Texte und Maße der Boss-Auswahl (die Hauptszene setzt sie einmal).
func setup(ui_config: BossSelectUiConfig) -> void:
	_ui_config = ui_config
	_left.custom_minimum_size.x = ui_config.detail_left_width_px
	_portrait.custom_minimum_size = Vector2.ONE * ui_config.detail_portrait_size_px
	_info_panel.column_count = ui_config.detail_info_columns
	_condition_heading.text = ui_config.conditions_label
	_condition_grid.columns = ui_config.condition_columns
	_condition_hint.custom_minimum_size.y = (
		_condition_hint.get_line_height() * ui_config.condition_hint_lines
	)
	_fight_button.text = ui_config.fight_button


## Name (im Kopf), Versuche, Siege und Bestzeit, Bild (größer als auf der Kachel) und Akzentfarbe
## des Bosses: Schein hinter dem Bild, Linie unter dem Kopf, Strich unter dem Reiter.
func show_boss(boss_name: String, record_text: String, entry: BossEntry) -> void:
	_modal.title = boss_name
	_encyclopedia_button.subject_id = EncyclopediaSource.BOSS_PREFIX + entry.boss_id
	_modal.set_accent(entry.accent_color)
	_tabs.set_marker_color(entry.accent_color)
	_record_label.text = record_text
	_portrait.show_portrait(
		entry.portrait,
		entry.portrait_frame_size,
		entry.portrait_scale * _ui_config.detail_portrait_zoom,
		entry.accent_color,
		_ui_config.portrait_glow_alpha
	)


## Die Bedingungen zum Anhaken, `selected_ids` angehakt; gesperrt (`is_unlocked` false) steht der
## Grund darunter. Die Kästchen bleiben stehen, solange es dieselben Bedingungen sind (Fokus).
func show_conditions(
	conditions: Array[BossAffixDef], selected_ids: PackedStringArray, is_unlocked: bool
) -> void:
	_default_hint = (
		_ui_config.conditions_hint if is_unlocked else _ui_config.conditions_locked_text
	)
	if conditions != _conditions:
		_build_condition_boxes(conditions)
	var boxes := get_condition_boxes()
	for index in boxes.size():
		boxes[index].disabled = not is_unlocked
		boxes[index].set_pressed_no_signal(selected_ids.has(_conditions[index].id))


## Was die Bedingungen erhöhen, Belohnung, Stärke gegen Ziel und Bewertung.
func show_fight(view: BossTierView) -> void:
	_scaling_label.text = view.scaling_text
	_reward_label.text = view.reward_text
	_power_label.text = view.power_text
	_power_label.tooltip_text = view.power_tooltip
	_power_bar.max_value = view.target_power
	_power_bar.value = view.power
	var fill := _power_bar.get_theme_stylebox(&"fill").duplicate() as StyleBoxFlat
	fill.bg_color = view.rating_color
	_power_bar.add_theme_stylebox_override(&"fill", fill)
	_rating_badge.show_rating(view.rating_word, view.rating_color)


## Sperrt den Kampf mit diesem Grund (z. B. kein Stab mit Fertigkeits-Rune im aktiven Raster): Der
## Knopf ist aus, der Grund steht darüber und im Tooltip. Leer = keine Sperre.
func show_start_block(reason: String) -> void:
	_fight_button.disabled = not reason.is_empty()
	_fight_button.tooltip_text = reason
	_start_block_label.text = reason
	_start_block_label.visible = not reason.is_empty()


## Der Grund, aus dem der Kampf gesperrt ist (leer = frei).
func get_start_block_text() -> String:
	return _start_block_label.text if _start_block_label.visible else ""


## Die Reiter: zuerst die Regeln des Kampfes (`rules`, null = keine), dann je Seite der
## Auswahl (`tier_info`, null = keine) einer. Der gewählte Reiter bleibt; `animated` blendet
## seinen Inhalt weich ein.
func show_pages(rules: DungeonInfoData, tier_info: DungeonInfoData, animated: bool) -> void:
	_pages.clear()
	var titles: Array[String] = []
	if rules != null:
		_pages.append(_page(rules, rules.get_categories()))
		titles.append(_ui_config.abilities_tab_title)
	if tier_info != null:
		for category in tier_info.get_categories():
			_pages.append(_page(tier_info, [category] as Array[InfoSection.Category]))
			titles.append(_info_panel.texts.get_category_label(category))
	_tabs.set_tabs(titles)
	_tabs.visible = titles.size() > 1
	_show_page(_tabs.get_selected(), animated)


## Öffnet das Fenster auf dem ersten Reiter (die Reiter der Bosse unterscheiden sich).
func open() -> void:
	_show_default_hint()
	_tabs.select(0)
	_show_page(0, false)
	_modal.open()
	_portrait.set_playing(not InterfaceService.is_motion_reduced())
	var tab_buttons := _tabs.get_tab_buttons()
	if not _fight_button.disabled:
		_fight_button.grab_focus()
	elif _tabs.visible and not tab_buttons.is_empty():
		tab_buttons[0].grab_focus()
	else:
		_encyclopedia_button.grab_focus()


func close() -> void:
	_modal.close()


func is_open() -> bool:
	return _modal.is_open()


## Wählt diesen Reiter (zum Bedienen und Prüfen).
func select_tab(index: int) -> void:
	_tabs.select(index)
	_show_page(index, true)


func get_portrait() -> SpritePortrait:
	return _portrait.get_portrait()


## Die Kästchen der Bedingungen in der Reihenfolge des Bosses.
func get_condition_boxes() -> Array[CheckBox]:
	var boxes: Array[CheckBox] = []
	for box in _condition_grid.get_children():
		boxes.append(box as CheckBox)
	return boxes


func get_fight_button() -> Button:
	return _fight_button


func get_tab_titles() -> Array[String]:
	var titles: Array[String] = []
	for button in _tabs.get_tab_buttons():
		titles.append(button.text)
	return titles


func get_selected_tab() -> int:
	return _tabs.get_selected()


func get_info_panel() -> DungeonInfoPanel:
	return _info_panel


func _page(info: DungeonInfoData, categories: Array[InfoSection.Category]) -> TabPage:
	var page := TabPage.new()
	page.info = info
	page.categories = categories
	return page


func _show_page(index: int, animated: bool) -> void:
	var page := _pages[index]
	_info_panel.show_info(page.info, page.categories)
	_scroll.scroll_vertical = 0
	if animated:
		_animate_page_in.call_deferred()


## Blendet den Inhalt des Reiters ein, nachdem der Container ihn platziert hat (deshalb verzögert).
func _animate_page_in() -> void:
	UiMotion.fade_slide_in(_info_panel)


func _build_condition_boxes(conditions: Array[BossAffixDef]) -> void:
	_conditions = conditions.duplicate()
	for old_box in _condition_grid.get_children():
		_condition_grid.remove_child(old_box)
		old_box.queue_free()
	for condition in _conditions:
		var box := CheckBox.new()
		box.text = (
			_ui_config
			. condition_format
			. format(
				{
					"icon": condition.icon,
					"name": condition.display_name,
					"percent": str(roundi(condition.loot_bonus_percent)),
				}
			)
		)
		box.custom_minimum_size.y = _ui_config.condition_min_height_px
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.toggled.connect(_on_condition_toggled)
		box.mouse_entered.connect(_show_hint.bind(condition))
		box.focus_entered.connect(_show_hint.bind(condition))
		box.mouse_exited.connect(_show_focused_hint)
		box.focus_exited.connect(_show_default_hint)
		_condition_grid.add_child(box)


func _on_condition_toggled(_is_on: bool) -> void:
	var selected_ids := PackedStringArray()
	var boxes := get_condition_boxes()
	for index in boxes.size():
		if boxes[index].button_pressed:
			selected_ids.append(_conditions[index].id)
	conditions_changed.emit(selected_ids)


func _show_hint(condition: BossAffixDef) -> void:
	_condition_hint.text = _ui_config.condition_detail_format.format(
		{"name": condition.display_name, "description": condition.description}
	)


func _show_default_hint() -> void:
	_condition_hint.text = _default_hint


## Die Wirkung der Bedingung mit dem Fokus, sonst der allgemeine Text.
func _show_focused_hint() -> void:
	var boxes := get_condition_boxes()
	for index in boxes.size():
		if boxes[index].has_focus():
			_show_hint(_conditions[index])
			return
	_show_default_hint()


func _on_closed() -> void:
	_portrait.set_playing(false)
