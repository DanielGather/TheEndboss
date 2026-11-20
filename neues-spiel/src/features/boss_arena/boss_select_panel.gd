class_name BossSelectPanel
extends VBoxContainer
## Die Boss-Auswahl (neu, ohne Vorbild in TheIdle): eine Zeile je Boss mit Name, bisherigen
## Versuchen und Siegen, der Stufenwahl (PRD Balancing-Leiter 7.4: Affixe, Belohnung, Stärke und
## Bewertung der gewählten Stufe) und dem Knopf "Kampf beginnen". Der Knopf setzt die gewählte Stufe
## (`BossArena.selected_tier`) und bittet mit `fullscreen_scene_requested` um die Arena des Boss;
## die Hauptszene öffnet sie im ganzen Fenster (call down, signal up).
##
## Das Panel liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und bei
## jedem Signal, das die Zahlen ändert (`load_state_changed`, `boss_records_changed`). Vor dem Laden
## steht ein Hinweis da. Namen und Reihenfolge kommen aus den Inhalten
## (`GameContent.boss_encounters`), die Arenen aus dem `BossRoster`.

## Die Hauptszene soll diese Szene im ganzen Fenster öffnen (die Arena des gewählten Boss). Die
## Hauptszene erkennt Panels mit diesem Wunsch am Namen des Signals.
signal fullscreen_scene_requested(scene: PackedScene)

const BossSelectRowScene = preload("res://src/features/boss_arena/boss_select_row.tscn")
const InfoBoxScene = preload("res://src/features/dungeon/info/dungeon_info_panel.tscn")
const InfoPopupScene = preload("res://src/features/dungeon/info/dungeon_info_popup.tscn")

## Die Texte des Fensters.
@export var ui_config: BossSelectUiConfig
## Welche Arena zu welchem Boss gehört.
@export var roster: BossRoster
## Der Feuerball (Basis-Abklingzeit für das Profil der Figur auf der Seite „Ausrüstung“ des
## Seelenhirten im „i“).
@export var fireball_config: FireballConfig

## Die gewählte Stufe je Boss (`boss_id` -> Stufe); bleibt beim Auffrischen stehen.
var _selected_tiers: Dictionary[String, int] = {}
var _info_popup: DungeonInfoPopup = null

@onready var _panel: TitledPanel = %Panel
@onready var _intro_label: Label = %IntroLabel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	_panel.title = ui_config.title
	_intro_label.text = ui_config.intro
	_not_loaded_label.text = ui_config.not_loaded_text
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.boss_records_changed.connect(refresh)
	GameState.stats_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt eine Zeile je Boss. Ein Boss ohne Eintrag im `BossRoster` hat
## keine Arena und erscheint nicht (der Config-Test des Roster fängt das), ein abgeschalteter
## (`BossEntry.enabled`) auch nicht.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_rows.visible = GameState.has_game()
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	if not GameState.has_game():
		return

	for encounter in GameState.game_content.boss_encounters:
		var entry := roster.get_entry(encounter.boss_id)
		if entry == null or not entry.enabled:
			continue
		_add_row(encounter, entry)


## Die Zeilen von oben nach unten (nur lesen).
func get_rows() -> Array[BossSelectRow]:
	var rows: Array[BossSelectRow] = []
	for row in _rows.get_children():
		rows.append(row as BossSelectRow)
	return rows


func _add_row(encounter: BossEncounterConfig, entry: BossEntry) -> void:
	var record: BossRecord = GameState.save_data.boss_records.get(
		encounter.boss_id, BossRecord.create_empty()
	)
	var row := BossSelectRowScene.instantiate() as BossSelectRow
	row.ui_config = ui_config
	_rows.add_child(row)
	var record_text: String = ui_config.record_format % [record.attempts, record.wins]
	if record.has_best_time():
		record_text += (
			"  ·  "
			+ (
				ui_config.best_time_format
				% ElapsedTimeFormat.format_elapsed(record.best_time_ms / 1000.0)
			)
		)
	row.show_boss(encounter.display_name, record_text, ui_config.fight_button)
	row.fight_requested.connect(_on_fight_requested.bind(encounter.boss_id, entry.arena_scene))
	if encounter.tiers == null:
		return
	var highest := GameState.get_highest_unlocked_boss_tier(encounter.boss_id)
	var remembered: int = _selected_tiers.get(encounter.boss_id, highest)
	var selected := clampi(remembered, 1, highest)
	_selected_tiers[encounter.boss_id] = selected
	row.show_tiers(encounter.tiers.get_tier_count(), highest, selected)
	_show_tier(row, encounter, selected)
	row.tier_selected.connect(_on_tier_selected.bind(row, encounter))
	var texts := GameState.game_content.dungeon.info_ui
	row.setup_tier_info(
		texts.info_button_text, ui_config.tier_info_tooltip, _build_info_box.bind(encounter)
	)
	row.tier_info_pinned.connect(_on_tier_info_pinned.bind(encounter))


## Die Erklärung der Stufe als Tooltip: eine frische Box mit der Seite der Stufe (die Beute steht
## nur im angehefteten Fenster, sie wäre für einen Tooltip zu lang).
func _build_info_box(tier: int, encounter: BossEncounterConfig) -> Control:
	var box := InfoBoxScene.instantiate() as DungeonInfoPanel
	var tier_page: Array[InfoSection.Category] = [InfoSection.Category.LADDER]
	box.ready.connect(box.show_info.bind(_build_tier_info(encounter, tier), tier_page))
	return box


## Der Klick auf das "i" zeigt die Erklärung als Fenster.
func _on_tier_info_pinned(tier: int, encounter: BossEncounterConfig) -> void:
	if _info_popup == null:
		_info_popup = InfoPopupScene.instantiate() as DungeonInfoPopup
		add_child(_info_popup)
	_info_popup.show_info(_build_tier_info(encounter, tier))


## Das Fenster der Erklärung (zum Prüfen), oder `null`, solange keins geöffnet wurde.
func get_info_popup() -> DungeonInfoPopup:
	return _info_popup


func _build_tier_info(encounter: BossEncounterConfig, tier: int) -> DungeonInfoData:
	var content := GameState.game_content
	var profile := PlayerCombatProfile.from_stats(
		GameState.get_final_stats(), content.character_config, fireball_config.base_cooldown_s
	)
	return BossTierInfoBuilder.build(encounter, tier, content, content.dungeon.info_ui, profile)


func _show_tier(row: BossSelectRow, encounter: BossEncounterConfig, tier: int) -> void:
	row.show_tier_view(
		BossTierView.build(
			encounter,
			tier,
			GameState.game_content,
			GameState.get_final_stats(),
			ui_config,
			GameState.get_allocated_passive_node_list()
		)
	)


func _on_tier_selected(tier: int, row: BossSelectRow, encounter: BossEncounterConfig) -> void:
	_selected_tiers[encounter.boss_id] = tier
	_show_tier(row, encounter, tier)


func _on_fight_requested(boss_id: String, arena_scene: PackedScene) -> void:
	var tier: int = _selected_tiers.get(boss_id, 1)
	BossArena.selected_tier = tier
	fullscreen_scene_requested.emit(arena_scene)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
