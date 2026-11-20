class_name DungeonPanel
extends VBoxContainer
## Das Dungeon-Fenster der Hauptszene (neu, Wunsch von Daniel): Die Navigation links bleibt, rechts
## steht je Dungeon eine lange Leiste (`DungeonBar`) mit Name, Fortschritt und der Reihe der
## wählbaren Stufen. "Dungeon betreten" bittet mit `fullscreen_scene_requested` um die Welt; die
## Hauptszene öffnet sie im ganzen Fenster, und der Lauf beginnt sofort (zweites Argument `true`:
## wie bei einem Neustart). Dungeon und Stufe merkt sich die Welt in `restart_dungeon_id` und
## `restart_tier`.
##
## Das Fenster liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und bei
## jedem Signal, das die Anzeige ändert. Welche Stufe in einer Leiste gewählt ist, merkt sich das
## Fenster je Dungeon, solange es besteht; am Anfang die zuletzt gespielte.

## Die Hauptszene soll diese Szene im ganzen Fenster öffnen. `starts_at_once`: Der Lauf beginnt
## ohne Start-Bildschirm. Die Hauptszene erkennt Panels mit diesem Wunsch am Namen des Signals.
signal fullscreen_scene_requested(scene: PackedScene, starts_at_once: bool)

const DungeonBarScene = preload("res://src/features/dungeon/panel/dungeon_bar.tscn")
const InfoBoxScene = preload("res://src/features/dungeon/info/dungeon_info_panel.tscn")
const InfoPopupScene = preload("res://src/features/dungeon/info/dungeon_info_popup.tscn")

## Texte und Maße.
@export var ui_config: DungeonUiConfig
## Die Dungeon-Welt, die "Dungeon betreten" öffnet.
@export var world_scene: PackedScene

var _selected_tiers: Dictionary[String, int] = {}
## Je Dungeon die zugeschalteten Modifikatoren (IDs); wie die Stufe nur, solange das Fenster lebt.
var _chosen_modifier_ids: Dictionary[String, PackedStringArray] = {}
var _info_popup: DungeonInfoPopup = null

@onready var _panel: TitledPanel = %Panel
@onready var _intro_label: Label = %IntroLabel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _bars: VBoxContainer = %Bars
@onready var _preparation: ConsumablePreparation = %Preparation


func _ready() -> void:
	_panel.title = ui_config.panel_title
	_intro_label.text = ui_config.panel_intro
	_not_loaded_label.text = ui_config.panel_not_loaded_text
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.dungeon_progress_changed.connect(refresh)
	GameState.stats_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	GameState.consumables_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt eine Leiste je Dungeon (nach `sort_order`).
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_bars.visible = GameState.has_game()
	_preparation.visible = GameState.has_game()
	for bar in _bars.get_children():
		_bars.remove_child(bar)
		bar.queue_free()
	if not GameState.has_game():
		return

	var dungeon_content := GameState.game_content.dungeon
	var progress := GameState.save_data.dungeon_progress
	var choices := DungeonSelection.build_choices(
		dungeon_content,
		progress,
		GameState.save_data.boss_records,
		GameState.game_content.get_boss_names(),
		OS.is_debug_build()
	)
	for choice in choices:
		_add_bar(choice, dungeon_content, progress)
	_preparation.refresh(GameState.game_content.consumables, GameState.get_consumable_stock())
	_preparation.show_relics(GameState.get_active_relics(), GameState.game_content)


## Die Leisten von oben nach unten (nur lesen).
func get_bars() -> Array[DungeonBar]:
	var bars: Array[DungeonBar] = []
	for bar in _bars.get_children():
		bars.append(bar as DungeonBar)
	return bars


func _add_bar(
	choice: DungeonChoice,
	dungeon_content: DungeonContent,
	progress: Dictionary[String, DungeonProgressEntry]
) -> void:
	var bar := DungeonBarScene.instantiate() as DungeonBar
	_bars.add_child(bar)
	bar.show_choice(choice)
	bar.setup_info(GameState.game_content.dungeon.info_ui, _build_info_box)
	bar.info_pinned.connect(_on_info_pinned)
	bar.tier_selected.connect(_on_tier_selected)
	bar.modifier_toggled.connect(_on_modifier_toggled)
	bar.enter_requested.connect(_on_enter_requested)
	if not choice.is_unlocked:
		return

	var dungeon := choice.dungeon
	var config := dungeon_content.dungeon_config
	var tier := _get_selected_tier(dungeon, config, progress)
	var highest := DungeonProgress.get_highest_unlocked_tier(progress, dungeon, config)
	var last_unlocked := maxi(highest, dungeon.min_tier)
	if highest == DungeonProgress.UNLIMITED_TIER:
		last_unlocked = maxi(
			dungeon.min_tier,
			choice.highest_cleared_tier + ui_config.tier_strip_unlimited_ahead_count
		)
	last_unlocked = maxi(last_unlocked, tier)
	var locked_count := _count_preview_tiers(dungeon, highest, last_unlocked)
	var first_tier := maxi(
		dungeon.min_tier, last_unlocked + locked_count - ui_config.tier_strip_max_buttons + 1
	)
	bar.show_tiers(first_tier, last_unlocked, locked_count, tier)
	_show_tier_details(bar, dungeon_content, dungeon, tier)


## Wie viele gesperrte Stufen hinter der letzten freien zur Vorschau stehen: nicht über die
## höchste Stufe des Dungeons hinaus und nie, wenn alle Stufen frei sind.
func _count_preview_tiers(dungeon: DungeonDef, highest: int, last_unlocked: int) -> int:
	if highest == DungeonProgress.UNLIMITED_TIER:
		return 0
	var preview := ui_config.tier_strip_locked_preview_count
	if dungeon.max_tier > 0:
		preview = mini(preview, dungeon.max_tier - last_unlocked)
	return maxi(preview, 0)


func _show_tier_details(
	bar: DungeonBar, dungeon_content: DungeonContent, dungeon: DungeonDef, tier: int
) -> void:
	bar.show_selectable_modifiers(
		dungeon_content.get_selectable_modifiers(), _get_chosen_modifier_ids(dungeon)
	)
	_show_active_modifiers(bar, dungeon_content, dungeon, tier)
	var game_content := GameState.game_content
	bar.show_assessment(
		TierAssessment.assess(
			dungeon_content,
			dungeon,
			tier,
			DungeonStatCalc.compute_dungeon_stats(
				GameState.get_final_stats(), game_content, dungeon, tier
			),
			CharacterStats.compute_final_stats([], {}, game_content),
			game_content.character_config,
			GameState.get_mastery_nodes(AbilityHit.SOURCE_FIREBALL),
			GameState.get_allocated_passive_node_list()
		)
	)


func _show_active_modifiers(
	bar: DungeonBar, dungeon_content: DungeonContent, dungeon: DungeonDef, tier: int
) -> void:
	var active := dungeon_content.find_active_modifiers(
		dungeon, tier, _get_chosen_modifier_ids(dungeon)
	)
	bar.show_modifiers(active, ActiveModifiers.create(active).get_loot_multiplier())


func _get_chosen_modifier_ids(dungeon: DungeonDef) -> PackedStringArray:
	return _chosen_modifier_ids.get(dungeon.id, PackedStringArray())


func _get_selected_tier(
	dungeon: DungeonDef, config: DungeonConfig, progress: Dictionary[String, DungeonProgressEntry]
) -> int:
	var wanted_tier: int = _selected_tiers.get(
		dungeon.id, DungeonProgress.get_entry(progress, dungeon).last_selected_tier
	)
	return DungeonSelection.clamp_tier(config, progress, dungeon, wanted_tier)


## Die Box als Tooltip: eine frische Szene mit dem Inhalt für diesen Dungeon und diese Stufe.
func _build_info_box(dungeon: DungeonDef, tier: int) -> Control:
	var box := InfoBoxScene.instantiate() as DungeonInfoPanel
	box.ready.connect(
		box.show_info.bind(
			DungeonInfoSource.build(dungeon, tier), DungeonInfoData.TOOLTIP_CATEGORIES
		)
	)
	return box


## Der Klick auf das "i" pinnt die Box als Fenster an.
func _on_info_pinned(dungeon: DungeonDef, tier: int) -> void:
	if _info_popup == null:
		_info_popup = InfoPopupScene.instantiate() as DungeonInfoPopup
		add_child(_info_popup)
	_info_popup.show_info(DungeonInfoSource.build(dungeon, tier))


## Das angepinnte Fenster (zum Prüfen), oder `null`, solange noch keins geöffnet wurde.
func get_info_popup() -> DungeonInfoPopup:
	return _info_popup


func _on_tier_selected(dungeon: DungeonDef, tier: int) -> void:
	_selected_tiers[dungeon.id] = tier
	var bar := _find_bar(dungeon)
	if bar == null:
		return
	_show_tier_details(bar, GameState.game_content.dungeon, dungeon, tier)


func _on_modifier_toggled(dungeon: DungeonDef, modifier_id: String, is_on: bool) -> void:
	var chosen := _get_chosen_modifier_ids(dungeon)
	var position := chosen.find(modifier_id)
	if is_on and position < 0:
		chosen.append(modifier_id)
	elif not is_on and position >= 0:
		chosen.remove_at(position)
	_chosen_modifier_ids[dungeon.id] = chosen
	var bar := _find_bar(dungeon)
	if bar == null:
		return
	_show_active_modifiers(bar, GameState.game_content.dungeon, dungeon, bar.get_selected_tier())


func _on_enter_requested(dungeon: DungeonDef, tier: int) -> void:
	DungeonWorld.restart_dungeon_id = dungeon.id
	DungeonWorld.restart_tier = tier
	DungeonWorld.restart_modifier_ids = _get_chosen_modifier_ids(dungeon)
	DungeonWorld.start_consumables = GameState.consume_for_run(_preparation.get_planned())
	fullscreen_scene_requested.emit(world_scene, true)


func _find_bar(dungeon: DungeonDef) -> DungeonBar:
	var dungeon_bars := get_bars()
	var sorted_dungeons := GameState.game_content.dungeon.get_dungeons_sorted()
	for index in dungeon_bars.size():
		if sorted_dungeons[index] == dungeon:
			return dungeon_bars[index]
	return null


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
