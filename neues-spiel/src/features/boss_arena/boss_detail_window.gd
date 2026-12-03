class_name BossDetailWindow
extends Control
## Das Detailfenster eines Bosses (PRD UI-Überarbeitung 5.2, Etappe 6): ein `UiModal`, zweispaltig.
## Links fest: das Bild mit Schein in der Akzentfarbe (es bewegt sich, solange das Fenster offen
## ist), Versuche, Siege und Bestzeit, die Stufenwahl (gesperrte mit Tooltip), was die Stufe
## erhöht, Affixe als Plaketten, Belohnung, Stärke gegen Ziel als Balken, Bewertung und "Kampf
## beginnen" (hat den Fokus: Enter startet). Rechts Reiter: die Regeln des Kampfes und die Seiten
## der Stufe (Stärke und Stufen, Beute, beim Seelenhirten Ausrüstung); ein Wechsel blendet weich
## ein. Ein Baustein: Er kennt weder den `GameState` noch die Arena, er zeigt, was ihm die
## `show_*`-Funktionen sagen, und meldet Stufenwahl und Kampf per Signal. Als `top_level` liegt es
## über der ganzen Hauptszene (Ankerfläche ist das Fenster), obwohl es im Panel der Boss-Auswahl
## steckt; geschlossen lässt es die Maus durch.
##
## PRD GUI-Untermenüs P9 (wie das Dungeon-Detail, P8): Die linke Spalte hat drei Gruppen. Der Kopf
## (Bild, Bilanz) und die Aktion (Sperrhinweis, "Kampf beginnen") stehen fest; dazwischen scrollt
## bei Bedarf die Gruppe Stufe, damit "Kampf beginnen" bei jeder UI-Größe ohne Scrollen sichtbar
## bleibt. Ohne Stufen (Archivar) sagt die Gruppe das statt der Stufenwerte (P15). Pfeil
## links/rechts wechselt die Stufe, solange "Kampf beginnen" oder ein Stufenknopf den Fokus hat;
## nach einer Stufenwahl bleibt der Fokus auf dem Knopf der Stufe. Beim Öffnen hat "Kampf
## beginnen" den Fokus, ist der Kampf gesperrt, der erste Reiter. Der Enzyklopädie-Knopf steht
## rechts in der Reiterzeile; bei nur einem Reiter ist die Reiterzeile verborgen, der Knopf bleibt
## rechts oben und hat bei gesperrtem Kampf den Fokus (P15: ein einzelner Reiter ist kein Reiter).

## Der Spieler hat diese Stufe gewählt.
signal tier_selected(tier: int)
## Der Spieler will den Kampf beginnen.
signal fight_requested

const RatingBadgeScene = preload("res://src/ui/rating_badge.tscn")


## Ein Reiter: welche Daten mit welchen Seiten.
class TabPage:
	extends RefCounted
	var info: DungeonInfoData
	var categories: Array[InfoSection.Category] = []


var _ui_config: BossSelectUiConfig = null
var _selected_tier: int = 1
var _highest_unlocked_tier: int = 1
var _pages: Array[TabPage] = []

@onready var _modal: UiModal = %Modal
@onready var _left: Control = %Left
@onready var _portrait: PortraitView = %Portrait
@onready var _record_label: Label = %RecordLabel
@onready var _tier_heading: Label = %TierHeading
@onready var _tier_strip: HFlowContainer = %TierStrip
@onready var _tier_details: Control = %TierDetails
@onready var _no_tiers_label: Label = %NoTiersLabel
@onready var _no_tiers_hint_label: Label = %NoTiersHintLabel
@onready var _scaling_label: Label = %ScalingLabel
@onready var _affixes: HFlowContainer = %Affixes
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
	_fight_button.gui_input.connect(_on_tier_key.bind(_fight_button))
	_tabs.tab_selected.connect(_show_page.bind(true))
	_modal.closed.connect(_on_closed)
	_encyclopedia_button.pressed.connect(close)


## Texte und Maße der Boss-Auswahl (die Hauptszene setzt sie einmal).
func setup(ui_config: BossSelectUiConfig) -> void:
	_ui_config = ui_config
	_left.custom_minimum_size.x = ui_config.detail_left_width_px
	_portrait.custom_minimum_size = Vector2.ONE * ui_config.detail_portrait_size_px
	_info_panel.column_count = ui_config.detail_info_columns
	_tier_heading.text = ui_config.tier_label
	_no_tiers_label.text = ui_config.no_tiers_text
	_no_tiers_hint_label.text = ui_config.no_tiers_hint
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


## Die Stufenknöpfe: 1 bis `tier_count`, wählbar bis `highest_unlocked`, `selected` gedrückt. Mit
## nur einer Stufe bleiben die Knöpfe verborgen; ohne Stufen (0) steht statt Knöpfen und Werten
## "Ohne Stufen" mit einer Erklärung in der Gruppe Stufe. Hatte ein
## Stufenknopf den Fokus, bekommt ihn der Knopf der gewählten Stufe (die Knöpfe sind neu).
func show_tiers(tier_count: int, highest_unlocked: int, selected: int) -> void:
	_selected_tier = selected
	_highest_unlocked_tier = highest_unlocked
	_tier_strip.visible = tier_count > 1
	_tier_details.visible = tier_count > 0
	_no_tiers_label.visible = tier_count == 0
	_no_tiers_hint_label.visible = tier_count == 0
	var focus_owner := get_viewport().gui_get_focus_owner()
	var had_tier_focus := focus_owner != null and _tier_strip.is_ancestor_of(focus_owner)
	for old_button in _tier_strip.get_children():
		_tier_strip.remove_child(old_button)
		old_button.queue_free()
	var button_group := ButtonGroup.new()
	for tier in range(1, tier_count + 1):
		_tier_strip.add_child(_build_tier_button(tier, tier <= highest_unlocked, button_group))
	if had_tier_focus and selected <= tier_count:
		(_tier_strip.get_child(selected - 1) as Button).grab_focus()


## Was die gewählte Stufe erhöht, ihre Affixe, Belohnung, Stärke gegen Ziel und Bewertung.
func show_tier(view: BossTierView) -> void:
	_scaling_label.text = view.scaling_text
	_show_affixes(view)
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


## Die Reiter: zuerst die Regeln des Kampfes (`rules`, null = keine), dann je Seite der Stufe
## (`tier_info`, null = keine) einer. Der gewählte Reiter bleibt; `animated` blendet seinen Inhalt
## weich ein.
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


func get_selected_tier() -> int:
	return _selected_tier


## Die Stufenknöpfe von links nach rechts.
func get_tier_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for button in _tier_strip.get_children():
		buttons.append(button as Button)
	return buttons


## Die Plaketten der Affixe als Text, oder der Text "keine Affixe".
func get_affix_texts() -> Array[String]:
	var texts: Array[String] = []
	for child in _affixes.get_children():
		if child is RatingBadge:
			texts.append((child as RatingBadge).get_text())
		else:
			texts.append((child as Label).text)
	return texts


## Die Tooltips der Plaketten (die Beschreibungen der Affixe).
func get_affix_tooltips() -> Array[String]:
	var tooltips: Array[String] = []
	for child in _affixes.get_children():
		tooltips.append((child as Control).tooltip_text)
	return tooltips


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


func _show_affixes(view: BossTierView) -> void:
	for old_chip in _affixes.get_children():
		_affixes.remove_child(old_chip)
		old_chip.queue_free()
	if view.affix_labels.is_empty():
		var none_label := Label.new()
		none_label.text = _ui_config.no_affix_text
		none_label.theme_type_variation = &"DimLabel"
		_affixes.add_child(none_label)
		return
	for affix_index in view.affix_labels.size():
		var chip := RatingBadgeScene.instantiate() as RatingBadge
		chip.tooltip_text = view.affix_descriptions[affix_index]
		_affixes.add_child(chip)
		chip.show_rating(view.affix_labels[affix_index], _ui_config.affix_chip_color)


func _build_tier_button(tier: int, is_unlocked: bool, button_group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = str(tier)
	button.theme_type_variation = &"NavButton"
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.toggle_mode = true
	button.button_group = button_group
	button.custom_minimum_size = Vector2.ONE * _ui_config.tier_button_min_size_px
	button.disabled = not is_unlocked
	if not is_unlocked:
		button.tooltip_text = _ui_config.tier_locked_tooltip_format.format(
			{"tier": str(tier), "previous": str(tier - 1)}
		)
	button.set_pressed_no_signal(tier == _selected_tier)
	button.pressed.connect(_on_tier_pressed.bind(tier))
	button.gui_input.connect(_on_tier_key.bind(button))
	return button


func _on_tier_pressed(tier: int) -> void:
	_selected_tier = tier
	tier_selected.emit(tier)


## Pfeil links/rechts auf "Kampf beginnen" oder einem Stufenknopf wählt die Stufe daneben, statt
## den Fokus zu verschieben; gesperrt oder am Rand bleibt alles, wie es ist. Auf einem Stufenknopf
## geht der Fokus mit zur neuen Stufe.
func _on_tier_key(event: InputEvent, key_target: Button) -> void:
	var step := 0
	if event.is_action_pressed(&"ui_left"):
		step = -1
	elif event.is_action_pressed(&"ui_right"):
		step = 1
	var buttons := get_tier_buttons()
	if step == 0 or buttons.size() < 2:
		return
	key_target.accept_event()
	var tier := _selected_tier + step
	if tier < 1 or tier > mini(_highest_unlocked_tier, buttons.size()):
		return
	var tier_button := buttons[tier - 1]
	tier_button.button_pressed = true
	if key_target != _fight_button:
		tier_button.grab_focus()
	_on_tier_pressed(tier)


func _on_closed() -> void:
	_portrait.set_playing(false)
