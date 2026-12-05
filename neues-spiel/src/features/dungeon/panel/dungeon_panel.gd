class_name DungeonPanel
extends VBoxContainer
## Das Dungeon-Fenster der Hauptszene (neu, Wunsch von Daniel; PRD UI-Überarbeitung, Etappe 7): eine
## Kachel je Dungeon (`PortraitTile`: Bild aus seinen Gegnern, Akzentfarbe, gewählte Stufe,
## Fortschritt, Bewertung), die beim Zeigen nacheinander erscheinen. Ein Klick (oder Enter) auf
## einen freien Dungeon öffnet sein Detailfenster (`DungeonDetailWindow`); ein gesperrter nennt auf
## der Kachel mit Schloss in normaler Textfarbe, was fehlt, Fläche und Bild sind abgedunkelt. Alle
## Kacheln sind gleich hoch. Oben die Kopfzeile mit Titel und Enzyklopädie-Knopf (PRD
## GUI-Untermenüs P14). "Dungeon betreten" schließt das Fenster und bittet mit
## `fullscreen_scene_requested` um die Welt; die Hauptszene öffnet sie im ganzen Fenster, und der
## Lauf beginnt sofort (zweites Argument `true`: wie bei einem Neustart). Dungeon und Stufe merkt
## sich die Welt in `restart_dungeon_id` und `restart_tier`.
##
## Das Fenster liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und bei
## jedem Signal, das die Anzeige ändert; ein offenes Detailfenster frischt mit auf. Welche Stufe je
## Dungeon gewählt ist, merkt sich das Fenster, solange es besteht; am Anfang die zuletzt gespielte.

## Die Hauptszene soll diese Szene im ganzen Fenster öffnen. `starts_at_once`: Der Lauf beginnt
## ohne Start-Bildschirm. Die Hauptszene erkennt Panels mit diesem Wunsch am Namen des Signals.
signal fullscreen_scene_requested(scene: PackedScene, starts_at_once: bool)

const PortraitTileScene = preload("res://src/ui/portrait_tile.tscn")
const InfoPopupScene = preload("res://src/features/dungeon/info/dungeon_info_popup.tscn")

## Texte und Maße.
@export var ui_config: DungeonUiConfig
## Die Dungeon-Welt, die "Dungeon betreten" öffnet.
@export var world_scene: PackedScene

var _selected_tiers: Dictionary[String, int] = {}
## Je Dungeon die zugeschalteten Modifikatoren (IDs); wie die Stufe nur, solange das Fenster lebt.
var _chosen_modifier_ids: Dictionary[String, PackedStringArray] = {}
var _info_popup: DungeonInfoPopup = null
## Die Karten der Dungeons vom letzten Auffrischen (`id` -> Karte).
var _choices_by_dungeon: Dictionary[String, DungeonChoice] = {}
## Der Dungeon im Detailfenster (leer = noch keiner geöffnet).
var _shown_dungeon_id: String = ""

@onready var _title_label: Label = %TitleLabel
@onready var _intro_label: Label = %IntroLabel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _tiles: HFlowContainer = %Tiles
@onready var _detail_window: DungeonDetailWindow = %DetailWindow


func _ready() -> void:
	_title_label.text = ui_config.panel_title
	_intro_label.text = ui_config.panel_intro
	_not_loaded_label.text = ui_config.panel_not_loaded_text
	_detail_window.setup(ui_config)
	var bar := _detail_window.get_bar()
	bar.tier_selected.connect(_on_tier_selected)
	bar.modifier_toggled.connect(_on_modifier_toggled)
	bar.enter_requested.connect(_on_enter_requested)
	_detail_window.rules_requested.connect(_on_rules_requested)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.dungeon_progress_changed.connect(refresh)
	GameState.stats_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	GameState.consumables_changed.connect(refresh)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


## Liest den `GameState` und zeigt eine Kachel je Dungeon (nach `sort_order`).
func refresh() -> void:
	_refresh(false)


## Die Kacheln von links nach rechts (nur lesen).
func get_tiles() -> Array[PortraitTile]:
	var tiles: Array[PortraitTile] = []
	for tile in _tiles.get_children():
		tiles.append(tile as PortraitTile)
	return tiles


## Das Detailfenster (zum Prüfen).
func get_detail_window() -> DungeonDetailWindow:
	return _detail_window


## Das angeheftete Fenster "Alle Regeln" (zum Prüfen), oder `null`, solange noch keins offen war.
func get_info_popup() -> DungeonInfoPopup:
	return _info_popup


## `animated`: Ein offenes Detailfenster blendet seine Reiter weich neu ein (Stufenwechsel).
func _refresh(animated: bool) -> void:
	_not_loaded_label.visible = not GameState.has_game()
	for old_tile in _tiles.get_children():
		_tiles.remove_child(old_tile)
		old_tile.queue_free()
	_choices_by_dungeon.clear()
	if not GameState.has_game():
		_detail_window.close()
		return

	var choices := DungeonSelection.build_choices(
		GameState.game_content.dungeon,
		GameState.save_data.dungeon_progress,
		GameState.save_data.boss_records,
		GameState.game_content.get_boss_names(),
		OS.is_debug_build()
	)
	for choice in choices:
		_choices_by_dungeon[choice.dungeon.id] = choice
		_add_tile(choice)
	var preparation := _detail_window.get_preparation()
	preparation.refresh(GameState.game_content.consumables, GameState.get_consumable_stock())
	preparation.show_relics(GameState.get_active_relics(), GameState.game_content)
	if _detail_window.is_open():
		_show_detail(animated)


## Die Kachel des Dungeons: Bild aus seinen Gegnern, Name, gewählte Stufe, Fortschritt und die
## Bewertung der gewählten Stufe; gesperrt mit abgedunkeltem Bild und dem, was fehlt, hinter einem
## Schloss.
func _add_tile(choice: DungeonChoice) -> void:
	var dungeon := choice.dungeon
	var tile := PortraitTileScene.instantiate() as PortraitTile
	tile.custom_minimum_size.x = ui_config.tile_min_width_px
	_tiles.add_child(tile)
	var sprite := dungeon.portrait_sprite
	tile.show_portrait(
		sprite.walk if sprite != null else null,
		sprite.frame_size if sprite != null else 0,
		dungeon.portrait_scale,
		dungeon.accent_color,
		ui_config.tile_glow_alpha,
		ui_config.tile_portrait_height_px,
		sprite != null and sprite.smooth_filter
	)
	var tier_text := ""
	var record_text := DungeonBar.describe_status(choice, ui_config)
	if choice.is_unlocked:
		var tier := _get_selected_tier(dungeon)
		tier_text = ui_config.tier_label_format.format({"tier": str(tier)})
		var assessment := _assess(dungeon, tier)
		tile.show_rating(
			ui_config.get_rating_text(assessment.rating),
			ui_config.get_rating_color(assessment.rating)
		)
	else:
		record_text = "%s %s" % [ui_config.tile_lock_symbol, record_text]
		tile.show_locked(ui_config.locked_modulate)
	tile.show_texts(dungeon.display_name, tier_text, record_text)
	tile.reserve_record_lines(ui_config.tile_record_lines)
	tile.activated.connect(_open_detail.bind(dungeon.id))


## Öffnet das Detailfenster eines freien Dungeons (ein gesperrter öffnet nichts).
func _open_detail(dungeon_id: String) -> void:
	var choice: DungeonChoice = _choices_by_dungeon.get(dungeon_id)
	if choice == null or not choice.is_unlocked:
		return
	_shown_dungeon_id = dungeon_id
	_show_detail(false)
	_detail_window.open()


## Füllt das Detailfenster mit dem gezeigten Dungeon auf seiner gewählten Stufe.
func _show_detail(animated: bool) -> void:
	var choice: DungeonChoice = _choices_by_dungeon.get(_shown_dungeon_id)
	if choice == null or not choice.is_unlocked:
		_detail_window.close()
		return
	var dungeon := choice.dungeon
	var dungeon_content := GameState.game_content.dungeon
	var tier := _get_selected_tier(dungeon)
	var highest := DungeonProgress.get_highest_unlocked_tier(
		GameState.save_data.dungeon_progress, dungeon, dungeon_content.dungeon_config
	)
	var bar := _detail_window.get_bar()
	bar.show_choice(choice)
	var start_check := GameState.check_run_start()
	bar.show_start_block("" if start_check.is_ok else start_check.message)
	bar.show_tiers(dungeon.min_tier, maxi(highest, dungeon.min_tier), dungeon.max_tier, tier)
	bar.show_selectable_modifiers(
		dungeon_content.get_selectable_modifiers(), _get_chosen_modifier_ids(dungeon)
	)
	_show_active_modifiers(dungeon, tier)
	bar.show_assessment(_assess(dungeon, tier))
	_detail_window.show_dungeon(dungeon.display_name, dungeon.accent_color, dungeon.id)
	_detail_window.show_pages(DungeonInfoSource.build(dungeon, tier), animated)


func _assess(dungeon: DungeonDef, tier: int) -> TierAssessment:
	var game_content := GameState.game_content
	return TierAssessment.assess(
		game_content.dungeon,
		dungeon,
		tier,
		DungeonStatCalc.compute_dungeon_stats(
			GameState.get_measured_final_stats(), game_content, dungeon, tier
		),
		CharacterStats.compute_final_stats([], {}, game_content),
		game_content.character_config,
		GameState.get_mastery_nodes(AbilityHit.SOURCE_FIREBALL),
		GameState.get_allocated_passive_node_list(),
		GameState.get_staff_loadout(false) as StaffLoadout
	)


func _show_active_modifiers(dungeon: DungeonDef, tier: int) -> void:
	var active := GameState.game_content.dungeon.find_active_modifiers(
		dungeon, tier, _get_chosen_modifier_ids(dungeon)
	)
	_detail_window.get_bar().show_modifiers(
		active, ActiveModifiers.create(active).get_loot_multiplier()
	)


func _get_chosen_modifier_ids(dungeon: DungeonDef) -> PackedStringArray:
	return _chosen_modifier_ids.get(dungeon.id, PackedStringArray())


## Die gewählte Stufe: im Fenster gewählt, sonst die zuletzt gespielte, begrenzt auf die freien.
func _get_selected_tier(dungeon: DungeonDef) -> int:
	var progress := GameState.save_data.dungeon_progress
	var wanted_tier: int = _selected_tiers.get(
		dungeon.id, DungeonProgress.get_entry(progress, dungeon).last_selected_tier
	)
	return DungeonSelection.clamp_tier(
		GameState.game_content.dungeon.dungeon_config, progress, dungeon, wanted_tier
	)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	var tiles: Array[Control] = []
	tiles.assign(get_tiles())
	UiMotion.stagger_in(tiles)


func _on_tier_selected(dungeon: DungeonDef, tier: int) -> void:
	_selected_tiers[dungeon.id] = tier
	_refresh(true)


func _on_modifier_toggled(dungeon: DungeonDef, modifier_id: String, is_on: bool) -> void:
	var chosen := _get_chosen_modifier_ids(dungeon)
	var position := chosen.find(modifier_id)
	if is_on and position < 0:
		chosen.append(modifier_id)
	elif not is_on and position >= 0:
		chosen.remove_at(position)
	_chosen_modifier_ids[dungeon.id] = chosen
	_show_active_modifiers(dungeon, _detail_window.get_bar().get_selected_tier())


func _on_enter_requested(dungeon: DungeonDef, tier: int) -> void:
	DungeonWorld.restart_dungeon_id = dungeon.id
	DungeonWorld.restart_tier = tier
	DungeonWorld.restart_modifier_ids = _get_chosen_modifier_ids(dungeon)
	DungeonWorld.start_consumables = GameState.consume_for_run(
		_detail_window.get_preparation().get_planned()
	)
	_detail_window.close()
	fullscreen_scene_requested.emit(world_scene, true)


## "Alle Regeln" heftet die ganze Box für den gezeigten Dungeon und seine Stufe als Fenster an.
func _on_rules_requested() -> void:
	var choice: DungeonChoice = _choices_by_dungeon.get(_shown_dungeon_id)
	if choice == null:
		return
	if _info_popup == null:
		_info_popup = InfoPopupScene.instantiate() as DungeonInfoPopup
		add_child(_info_popup)
	var tier := _detail_window.get_bar().get_selected_tier()
	_info_popup.show_info(DungeonInfoSource.build(choice.dungeon, tier).for_rules_window())


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
