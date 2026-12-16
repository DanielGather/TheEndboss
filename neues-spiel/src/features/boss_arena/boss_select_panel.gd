class_name BossSelectPanel
extends VBoxContainer
## Die Boss-Auswahl (neu, ohne Vorbild in TheIdle): eine Kachel je Boss (PRD UI-Überarbeitung,
## Etappe 5: Bild, Akzentfarbe, Name, bester Sieg, Bilanz, Bewertung der Grundform), die beim Zeigen
## nacheinander erscheinen. Ein Klick auf eine Kachel öffnet das Detailfenster des Bosses (PRD
## Boss-Bedingungen, Etappe 2: Bedingungen, Belohnung, Stärke und Bewertung, rechts Reiter mit
## Fähigkeiten, Beute und Stärke). Oben die Kopfzeile mit Titel und Enzyklopädie-Knopf (Kapitel
## Bosse); alle Kacheln sind gleich hoch (PRD GUI-Untermenüs P15). "Kampf beginnen" setzt die
## Bedingungen (`BossArena.selected_condition_ids`), schließt das Fenster und bittet mit
## `fullscreen_scene_requested` um
## die Arena des Boss; die Hauptszene öffnet sie im ganzen Fenster (call down, signal up).
##
## Das Panel liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und bei
## jedem Signal, das die Zahlen ändert (`load_state_changed`, `boss_records_changed`,
## `stats_changed`); ein offenes Detailfenster frischt mit auf. Vor dem Laden steht ein Hinweis da.
## Namen und Reihenfolge kommen aus den Inhalten (`GameContent.boss_encounters`), Arenen und Bilder
## aus dem `BossRoster`.

## Die Hauptszene soll diese Szene im ganzen Fenster öffnen (die Arena des gewählten Boss). Die
## Hauptszene erkennt Panels mit diesem Wunsch am Namen des Signals.
signal fullscreen_scene_requested(scene: PackedScene)

const PortraitTileScene = preload("res://src/ui/portrait_tile.tscn")

## Die Texte des Fensters.
@export var ui_config: BossSelectUiConfig
## Welche Arena zu welchem Boss gehört.
@export var roster: BossRoster
## Der Feuerball (Basis-Abklingzeit für das Profil der Figur auf der Seite „Ausrüstung“ des
## Seelenhirten).
@export var fireball_config: FireballConfig

## Die angehakten Bedingungen je Boss (`boss_id` -> IDs); bleiben beim Auffrischen und Schließen
## stehen.
var _selected_conditions: Dictionary[String, PackedStringArray] = {}
## Der Boss im Detailfenster (leer = noch keiner geöffnet).
var _shown_boss_id: String = ""
## Die Regeln je Boss: Sie hängen nicht vom Spielstand ab und werden einmal gebaut.
var _rules_by_boss: Dictionary[String, DungeonInfoData] = {}

@onready var _title_label: Label = %TitleLabel
@onready var _encyclopedia_button: EncyclopediaButton = %EncyclopediaButton
@onready var _intro_label: Label = %IntroLabel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _tiles: HFlowContainer = %Tiles
@onready var _detail_window: BossDetailWindow = %DetailWindow


func _ready() -> void:
	_title_label.text = ui_config.title
	_intro_label.text = ui_config.intro
	_not_loaded_label.text = ui_config.not_loaded_text
	_detail_window.setup(ui_config)
	_detail_window.conditions_changed.connect(_on_conditions_changed)
	_detail_window.fight_requested.connect(_on_fight_requested)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.boss_records_changed.connect(refresh)
	GameState.stats_changed.connect(refresh)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


## Liest den `GameState` und zeigt eine Kachel je Boss. Ein Boss ohne Eintrag im `BossRoster` hat
## keine Arena und erscheint nicht (der Config-Test des Roster fängt das), ein abgeschalteter
## (`BossEntry.enabled`) auch nicht.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	for old_tile in _tiles.get_children():
		_tiles.remove_child(old_tile)
		old_tile.queue_free()
	if not GameState.has_game():
		_detail_window.close()
		return

	for encounter in GameState.game_content.boss_encounters:
		var entry := roster.get_entry(encounter.boss_id)
		if entry == null or not entry.enabled:
			continue
		if _tiles.get_child_count() == 0:
			_encyclopedia_button.subject_id = EncyclopediaSource.BOSS_PREFIX + encounter.boss_id
		_add_tile(encounter, entry)
	if _detail_window.is_open():
		_show_detail(false)


## Die Kacheln von links nach rechts (nur lesen).
func get_tiles() -> Array[PortraitTile]:
	var tiles: Array[PortraitTile] = []
	for tile in _tiles.get_children():
		tiles.append(tile as PortraitTile)
	return tiles


## Das Detailfenster (zum Prüfen).
func get_detail_window() -> BossDetailWindow:
	return _detail_window


## Die Kachel des Bosses: Bild mit Akzentfarbe, Name, bester Sieg, Bilanz und die Bewertung der
## Grundform (ohne Bedingung). Ein Klick öffnet sein Detailfenster.
func _add_tile(encounter: BossEncounterConfig, entry: BossEntry) -> void:
	var tile := PortraitTileScene.instantiate() as PortraitTile
	tile.custom_minimum_size.x = ui_config.tile_min_width_px
	_tiles.add_child(tile)
	tile.show_portrait(
		entry.portrait,
		entry.portrait_frame_size,
		entry.portrait_scale,
		entry.accent_color,
		ui_config.portrait_glow_alpha,
		ui_config.portrait_height_px
	)
	var base_form := BossConditionSet.create(
		PackedStringArray(), encounter.tiers, GameState.game_content.boss_affixes
	)
	var view := _build_tier_view(encounter, base_form)
	tile.show_rating(view.rating_word, view.rating_color)
	tile.show_texts(
		encounter.display_name, _best_win_text(encounter), _record_text(encounter.boss_id)
	)
	tile.reserve_record_lines(ui_config.tile_record_lines)
	tile.activated.connect(_open_detail.bind(encounter.boss_id))


## Der beste Sieg nach Zahl der Bedingungen; vor dem ersten, dass sie noch gesperrt sind. Gezählt
## werden höchstens so viele, wie der Fortschritt kennt.
func _best_win_text(encounter: BossEncounterConfig) -> String:
	var record := _get_record(encounter.boss_id)
	if not BossConditionSet.is_unlocked(record):
		return ui_config.tile_locked_text
	var condition_count := record.highest_cleared_tier - 1
	if condition_count == 0:
		return ui_config.tile_best_plain_text
	var count_format := CountText.pick(
		condition_count, ui_config.tile_best_one_text, ui_config.tile_best_format
	)
	if record.highest_cleared_tier >= encounter.tiers.get_tier_count():
		count_format = ui_config.tile_best_most_format
	return count_format.format({"count": str(condition_count)})


func _get_record(boss_id: String) -> BossRecord:
	return GameState.save_data.boss_records.get(boss_id, BossRecord.create_empty())


## Die angehakten Bedingungen dieses Bosses; keine, solange sie gesperrt sind.
func _build_conditions(encounter: BossEncounterConfig) -> BossConditionSet:
	var wanted_ids := PackedStringArray()
	if BossConditionSet.is_unlocked(_get_record(encounter.boss_id)):
		wanted_ids = _selected_conditions.get(encounter.boss_id, PackedStringArray())
	return BossConditionSet.create(wanted_ids, encounter.tiers, GameState.game_content.boss_affixes)


## Bisherige Kämpfe des Bosses, mit Bestzeit, falls es eine gibt.
func _record_text(boss_id: String) -> String:
	var record := _get_record(boss_id)
	var record_text: String = ui_config.record_format % [record.attempts, record.wins]
	if record.has_best_time():
		record_text += (
			"  ·  "
			+ (
				ui_config.best_time_format
				% ElapsedTimeFormat.format_elapsed(record.best_time_ms / 1000.0)
			)
		)
	return record_text


func _open_detail(boss_id: String) -> void:
	_shown_boss_id = boss_id
	_show_detail(false)
	_detail_window.open()


## Füllt das Detailfenster mit dem gezeigten Boss und seinen gemerkten Bedingungen (anfangs keine).
## `animated` blendet die Reiter weich ein (neue Auswahl).
func _show_detail(animated: bool) -> void:
	var encounter := _find_encounter(_shown_boss_id)
	var entry := roster.get_entry(_shown_boss_id)
	if encounter == null or entry == null or not entry.enabled:
		_detail_window.close()
		return
	_detail_window.show_boss(encounter.display_name, _record_text(_shown_boss_id), entry)
	var start_check := GameState.check_run_start()
	_detail_window.show_start_block("" if start_check.is_ok else start_check.message)
	var conditions := _build_conditions(encounter)
	var available: Array[BossAffixDef] = []
	for condition_id in encounter.tiers.condition_ids:
		available.append(GameState.game_content.boss_affixes.get_affix(condition_id))
	_detail_window.show_conditions(
		available, conditions.get_ids(), BossConditionSet.is_unlocked(_get_record(_shown_boss_id))
	)
	_detail_window.show_fight(_build_tier_view(encounter, conditions))
	_detail_window.show_pages(_rules_of(entry), _build_tier_info(encounter, conditions), animated)


func _find_encounter(boss_id: String) -> BossEncounterConfig:
	for encounter in GameState.game_content.boss_encounters:
		if encounter.boss_id == boss_id:
			return encounter
	return null


func _rules_of(entry: BossEntry) -> DungeonInfoData:
	if not _rules_by_boss.has(entry.boss_id):
		_rules_by_boss[entry.boss_id] = entry.build_rules_info()
	return _rules_by_boss[entry.boss_id]


func _build_tier_info(
	encounter: BossEncounterConfig, conditions: BossConditionSet
) -> DungeonInfoData:
	var content := GameState.game_content
	var profile := PlayerCombatProfile.from_stats(
		GameState.get_final_stats(), content.character_config, fireball_config.base_cooldown_s
	)
	var info := BossTierInfoBuilder.build(
		encounter,
		conditions,
		content,
		content.dungeon.info_ui,
		profile,
		GameState.get_meta_progression().loot_pity
	)
	# Noch nie gefundene Beute ist wie in der Enzyklopädie ein Geheimnis.
	var hidden_names := FoundItems.get_hidden_names(GameState.save_data, content)
	return InfoMask.apply(info, hidden_names, ui_config.hidden_text, hidden_names)


func _build_tier_view(encounter: BossEncounterConfig, conditions: BossConditionSet) -> BossTierView:
	return BossTierView.build(
		encounter,
		conditions,
		GameState.game_content,
		GameState.get_measured_final_stats(),
		ui_config,
		GameState.get_allocated_passive_node_list(),
		GameState.get_staff_loadout(false) as StaffLoadout
	)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	var tiles: Array[Control] = []
	tiles.assign(get_tiles())
	UiMotion.stagger_in(tiles)


func _on_conditions_changed(condition_ids: PackedStringArray) -> void:
	_selected_conditions[_shown_boss_id] = condition_ids
	_show_detail(true)


func _on_fight_requested() -> void:
	var conditions := _build_conditions(_find_encounter(_shown_boss_id))
	BossArena.selected_condition_ids = conditions.get_ids()
	_detail_window.close()
	fullscreen_scene_requested.emit(roster.get_entry(_shown_boss_id).arena_scene)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
