class_name EncyclopediaScreen
extends HBoxContainer
## Die Enzyklopädie (Wunsch von Daniel vom 24.11.2026): links die Kapitel, rechts die Seiten des
## gewählten Kapitels als Reiter. Die Inhalte baut die `EncyclopediaSource`, aus denselben Quellen
## wie Regeln-Fenster und Boss-Auswahl. Kapitel zu Dungeons oder Bossen haben darüber den Dungeon
## oder Boss und die Stufe zur Wahl; Gesperrtes steht als "???" da, und sein Name ist überall
## verdeckt (`InfoMask`).
##
## Das Suchfeld über den Kapiteln durchsucht alle Seiten (`EncyclopediaSearch`); ein Klick auf einen
## Treffer öffnet seine Seite.
##
## PRD GUI-Untermenüs P16: Ein Kapitel mit nur einer Seite zeigt keine Reiterzeile (ein einzelner
## Reiter ist kein Reiter, der Titel nennt die Seite schon); das Suchfeld hat Rahmen und Lupe.
##
## Ein Panel (Beschluss 35): Es liest den `GameState`, jedes Mal wenn es sichtbar wird.

## Kapitel, Texte und Maße.
@export var config: EncyclopediaConfig
## Die Bosse und ihre Arenen (für die Regeln der Kämpfe).
@export var roster: BossRoster
## Der Feuerball (Basis-Abklingzeit für die Seite „Ausrüstung“ des Seelenhirten).
@export var fireball_config: FireballConfig

var _chapter_index: int = 0
var _pages: Array[InfoSection.Category] = []
var _info: DungeonInfoData = null
var _dungeons: Array[EncyclopediaSubject] = []
var _bosses: Array[EncyclopediaSubject] = []
## Je Art (Dungeon, Boss) der gewählte; je `id` die gezeigte Stufe.
var _subject_indexes: Dictionary[EncyclopediaChapterDef.Subject, int] = {}
var _tiers: Dictionary[String, int] = {}
var _chapter_buttons: Array[Button] = []
## Was die Suche durchsucht; leer = beim nächsten Suchen neu bauen.
var _search_entries: Array[EncyclopediaSearch.Entry] = []

@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _chapter_panel: Control = %ChapterPanel
@onready var _heading_label: Label = %HeadingLabel
@onready var _search_edit: LineEdit = %SearchEdit
@onready var _result_scroll: ScrollContainer = %ResultScroll
@onready var _result_list: VBoxContainer = %ResultList
@onready var _chapter_list: VBoxContainer = %ChapterList
@onready var _content: Control = %Content
@onready var _title_label: Label = %TitleLabel
@onready var _subject_row: Control = %SubjectRow
@onready var _subject_tabs: UiTabs = %SubjectTabs
@onready var _tier_down_button: Button = %TierDownButton
@onready var _tier_label: Label = %TierLabel
@onready var _tier_up_button: Button = %TierUpButton
@onready var _page_tabs: UiTabs = %PageTabs
@onready var _scroll: ScrollContainer = %Scroll
@onready var _info_panel: DungeonInfoPanel = %InfoPanel


func _ready() -> void:
	_not_loaded_label.text = config.not_loaded_text
	_heading_label.text = config.heading
	_search_edit.placeholder_text = config.search_placeholder
	_search_edit.right_icon = config.search_icon
	_search_edit.custom_minimum_size.y = config.tier_button_size_px
	_search_edit.text_changed.connect(_on_search_changed)
	_chapter_panel.custom_minimum_size.x = config.chapter_list_width_px
	_info_panel.is_wide = true
	_info_panel.show_title = false
	_info_panel.column_count = config.column_count
	_info_panel.custom_minimum_size.x = 0.0
	_tier_down_button.text = config.tier_down_text
	_tier_up_button.text = config.tier_up_text
	for arrow: Button in [_tier_down_button, _tier_up_button]:
		arrow.custom_minimum_size = Vector2.ONE * config.tier_button_size_px
	_tier_down_button.pressed.connect(_step_tier.bind(-1))
	_tier_up_button.pressed.connect(_step_tier.bind(1))
	_subject_tabs.tab_selected.connect(select_subject)
	_page_tabs.tab_selected.connect(select_page)
	_build_chapter_list()
	GameState.load_state_changed.connect(_on_load_state_changed)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


## Liest den `GameState` und zeigt das gewählte Kapitel neu.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_chapter_panel.visible = GameState.has_game()
	_content.visible = GameState.has_game()
	if not GameState.has_game():
		return
	_dungeons = EncyclopediaSource.list_dungeons(config.info)
	_bosses = EncyclopediaSource.list_bosses(roster, fireball_config, config.hidden_text)
	_search_entries.clear()
	_show_chapter()
	_on_search_changed(_search_edit.text)


## Wechselt auf dieses Kapitel, auf seine erste Seite.
func select_chapter(chapter_index: int) -> void:
	_end_search()
	_chapter_index = chapter_index
	_chapter_buttons[chapter_index].button_pressed = true
	_show_chapter()
	select_page(0)


## Öffnet diese Seite, wenn es sie gibt. `subject_id`: der Dungeon oder Boss (leer = der gewählte);
## die Seite eines Bosses steht im Kapitel der Bosse.
func open_page(page: InfoSection.Category, subject_id: String = "") -> void:
	if not GameState.has_game():
		return
	var is_boss := subject_id.begins_with(EncyclopediaSource.BOSS_PREFIX)
	for chapter_index in config.chapters.size():
		var chapter := config.chapters[chapter_index]
		var is_boss_chapter := chapter.subject == EncyclopediaChapterDef.Subject.BOSS
		if is_boss_chapter != is_boss or not chapter.categories.has(page):
			continue
		var subjects := _bosses if is_boss else _dungeons
		for subject_index in subjects.size():
			if subjects[subject_index].id == subject_id:
				_subject_indexes[chapter.subject] = subject_index
		select_chapter(chapter_index)
		select_page(maxi(0, _pages.find(page)))
		return


## Wechselt auf diese Seite des Kapitels (0-basiert).
func select_page(page_index: int) -> void:
	if _pages.is_empty():
		return
	_page_tabs.select(page_index)
	_show_page()


## Zeigt die Seiten für diesen Dungeon oder Boss (0-basiert), von der ersten an.
func select_subject(subject_index: int) -> void:
	_subject_indexes[_get_chapter().subject] = subject_index
	_show_chapter()
	select_page(0)


## Die Knöpfe der Treffer (zum Prüfen).
func get_result_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	buttons.assign(_result_list.get_children())
	return buttons


func get_info_panel() -> DungeonInfoPanel:
	return _info_panel


func get_chapter_buttons() -> Array[Button]:
	return _chapter_buttons


func get_subject_buttons() -> Array[Button]:
	return _subject_tabs.get_tab_buttons()


## Die Beschriftungen der Reiter (zum Prüfen).
func get_page_titles() -> Array[String]:
	var titles: Array[String] = []
	for button in _page_tabs.get_tab_buttons():
		titles.append(button.text)
	return titles


func _build_chapter_list() -> void:
	var group := ButtonGroup.new()
	for chapter_index in config.chapters.size():
		var button := Button.new()
		button.text = config.chapters[chapter_index].title
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.theme_type_variation = &"NavButton"
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = chapter_index == _chapter_index
		button.pressed.connect(select_chapter.bind(chapter_index))
		_chapter_list.add_child(button)
		_chapter_buttons.append(button)


func _get_chapter() -> EncyclopediaChapterDef:
	return config.chapters[_chapter_index]


## Die Dungeons oder Bosse des gezeigten Kapitels; ohne eigene Wahl die Dungeons.
func _get_subjects() -> Array[EncyclopediaSubject]:
	return _bosses if _get_chapter().subject == EncyclopediaChapterDef.Subject.BOSS else _dungeons


## Der gewählte; ist er gesperrt, der erste freie.
func _get_subject_index() -> int:
	var subjects := _get_subjects()
	var wanted: int = _subject_indexes.get(_get_chapter().subject, 0)
	if wanted < subjects.size() and subjects[wanted].is_unlocked:
		return wanted
	for subject_index in subjects.size():
		if subjects[subject_index].is_unlocked:
			return subject_index
	return 0


func _get_subject() -> EncyclopediaSubject:
	return _get_subjects()[_get_subject_index()]


func _show_chapter() -> void:
	var chapter := _get_chapter()
	_title_label.text = chapter.title
	_subject_row.visible = chapter.subject != EncyclopediaChapterDef.Subject.NONE
	_show_subject_row()
	var subject := _get_subject()
	_info = _build_masked_info(subject)
	_pages.clear()
	var titles: Array[String] = []
	var present := _info.get_categories()
	for category in chapter.categories:
		if present.has(category):
			_pages.append(category)
			titles.append(_info_panel.texts.get_category_label(category))
	_page_tabs.set_tabs(titles)
	_page_tabs.set_marker_color(chapter.accent_color)
	_page_tabs.visible = _shows_page_tabs(_is_searching(_search_edit.text))
	_show_page()


## Was dieser Dungeon oder Boss zeigt, Gesperrtes und noch nie Gefundenes verdeckt.
func _build_masked_info(subject: EncyclopediaSubject) -> DungeonInfoData:
	var hidden_item_names := FoundItems.get_hidden_names(
		GameState.save_data, GameState.game_content
	)
	# Ungefundene Zusatzboni: nur ihr Abschnitt ist zu, ihr Name bleibt in den Regeln lesbar.
	var hidden_bonus_names := FoundItems.get_hidden_corruption_bonus_names(
		GameState.save_data, GameState.game_content
	)
	# Berufungen vor der Freischaltung: Name verdeckt (vor den Runen, „Blutmagie“ steckt in
	# „Blutmagier“), Abschnitt zu; danach bleibt ihr Name lesbar, auch neben einer ungefundenen Rune.
	var hidden_vocations := VocationInfoBuilder.get_hidden_names(
		GameState.game_content, GameState.is_vocation_unlocked()
	)
	var kept_vocations: Array[String] = []
	if hidden_vocations.is_empty():
		kept_vocations = VocationInfoBuilder.get_names(GameState.game_content)
	# Nie gefundene Unikate: nur der Name ist verdeckt, Wirkung, Preis und Chance bleiben lesbar.
	var hidden_uniques := FoundItems.get_hidden_unique_names(
		GameState.save_data, GameState.game_content
	)
	# Gesperrte Wegmarken-Optionen: nur der Name ist verdeckt, Wirkung und Bedingung bleiben lesbar.
	var hidden_waypoints := WaypointInfoBuilder.get_hidden_names(
		GameState.game_content,
		DungeonWaypoints.list_unlocked_ids(GameState.game_content.dungeon.waypoints)
	)
	var hidden_names := (
		hidden_vocations
		+ _get_hidden_names()
		+ hidden_item_names
		+ hidden_uniques
		+ hidden_waypoints
	)
	return InfoMask.apply(
		subject.build_info(_get_tier(subject)),
		hidden_names,
		config.hidden_text,
		hidden_item_names + hidden_bonus_names + hidden_vocations,
		kept_vocations + _get_kept_word_names(hidden_names)
	)


## Runentafel und bekannte Runenwörter mit ihren Runen bleiben lesbar (PRD Zauber, Auslöser,
## Runenwörter 6.2): Das Wort oder die Tafel hat die Runen schon verraten. Steckt ein solcher Name
## in einem längeren verdeckten (Rune „Blutmagie“ in der gesperrten Berufung „Blutmagier“), bleibt
## er verdeckt, sonst würde der längere sichtbar.
func _get_kept_word_names(hidden_names: Array[String]) -> Array[String]:
	var kept: Array[String] = []
	for kept_name in RuneWordInfoBuilder.get_kept_names(
		GameState.game_content, GameState.get_known_rune_word_ids()
	):
		var is_inside_hidden := hidden_names.any(
			func(hidden: String) -> bool: return hidden != kept_name and hidden.contains(kept_name)
		)
		if not is_inside_hidden:
			kept.append(kept_name)
	return kept


func _on_search_changed(query: String) -> void:
	var is_searching := _is_searching(query)
	_result_scroll.visible = is_searching
	_page_tabs.visible = _shows_page_tabs(is_searching)
	_scroll.visible = not is_searching
	var chapter := _get_chapter()
	_subject_row.visible = (
		not is_searching and chapter.subject != EncyclopediaChapterDef.Subject.NONE
	)
	_title_label.text = chapter.title
	if is_searching and GameState.has_game():
		_show_results(query)


## Die Reiterzeile steht nur ab zwei Seiten und nicht während der Suche.
func _shows_page_tabs(is_searching: bool) -> bool:
	return _pages.size() > 1 and not is_searching


func _is_searching(query: String) -> bool:
	return query.strip_edges().length() >= config.search_min_characters


func _end_search() -> void:
	_search_edit.clear()
	_on_search_changed("")


func _show_results(query: String) -> void:
	if _search_entries.is_empty():
		_build_search_entries()
	for old_button in _result_list.get_children():
		_result_list.remove_child(old_button)
		old_button.queue_free()
	var hits := EncyclopediaSearch.find(_search_entries, query, config.search_max_hits)
	_title_label.text = config.search_title_format.format({"count": str(hits.size())})
	if hits.is_empty():
		_title_label.text = config.search_empty_text
	for hit in hits:
		_result_list.add_child(_build_result_button(hit))
	_result_scroll.scroll_vertical = 0


func _build_search_entries() -> void:
	for chapter_index in config.chapters.size():
		var chapter := config.chapters[chapter_index]
		var has_subject := chapter.subject != EncyclopediaChapterDef.Subject.NONE
		var subjects := (
			_bosses if chapter.subject == EncyclopediaChapterDef.Subject.BOSS else _dungeons
		)
		for subject_index in subjects.size():
			if not subjects[subject_index].is_unlocked:
				continue
			var info := _build_masked_info(subjects[subject_index])
			for section in info.get_sections(chapter.categories):
				_search_entries.append(
					EncyclopediaSearch.Entry.create(
						chapter_index, subject_index if has_subject else -1, section
					)
				)
			if not has_subject:
				break


func _build_result_button(hit: EncyclopediaSearch.Hit) -> Button:
	var entry := hit.entry
	var chapter := config.chapters[entry.chapter_index]
	var path := PackedStringArray([chapter.title])
	var subject_id := ""
	if entry.subject_index >= 0:
		var is_boss := chapter.subject == EncyclopediaChapterDef.Subject.BOSS
		var subject := (_bosses if is_boss else _dungeons)[entry.subject_index]
		path.append(subject.title)
		subject_id = subject.id
	path.append(_info_panel.texts.get_category_label(entry.section.category))
	var button := Button.new()
	button.text = config.search_hit_format.format(
		{"path": config.search_path_separator.join(path), "heading": entry.section.heading}
	)
	if not hit.line_text.is_empty():
		button.text += "\n" + hit.line_text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = config.tier_button_size_px
	button.pressed.connect(open_page.bind(entry.section.category, subject_id))
	return button


func _show_page() -> void:
	if _pages.is_empty():
		return
	_info_panel.show_info(_info, [_pages[_page_tabs.get_selected()]] as Array[InfoSection.Category])
	_scroll.scroll_vertical = 0


## Die Dungeons oder Bosse als Reiter (gesperrte als "???") und die Stufe des gewählten.
func _show_subject_row() -> void:
	var subjects := _get_subjects()
	var titles: Array[String] = []
	for subject in subjects:
		titles.append(subject.title if subject.is_unlocked else config.hidden_text)
	_subject_tabs.set_tabs(titles)
	var buttons := _subject_tabs.get_tab_buttons()
	for subject_index in subjects.size():
		var is_locked := not subjects[subject_index].is_unlocked
		buttons[subject_index].disabled = is_locked
		buttons[subject_index].tooltip_text = config.hidden_tooltip if is_locked else ""
	_subject_tabs.select(_get_subject_index())
	var shown := _get_subject()
	_subject_tabs.set_marker_color(shown.accent_color)
	var tier := _get_tier(shown)
	_tier_label.text = config.tier_format.format({"tier": str(tier)})
	_tier_down_button.disabled = tier <= shown.min_tier
	_tier_up_button.disabled = tier >= shown.max_tier


func _step_tier(step: int) -> void:
	var subject := _get_subject()
	_tiers[subject.id] = subject.clamp_tier(_get_tier(subject) + step)
	_show_chapter()


func _get_tier(subject: EncyclopediaSubject) -> int:
	return subject.clamp_tier(_tiers.get(subject.id, subject.start_tier))


func _get_hidden_names() -> Array[String]:
	var hidden_names: Array[String] = []
	for subject: EncyclopediaSubject in _dungeons + _bosses:
		if not subject.is_unlocked:
			hidden_names.append(subject.title)
	return hidden_names


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		refresh()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
