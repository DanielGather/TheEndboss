class_name AccountStatsPanel
extends VBoxContainer
## Die Account-Stats (AccountStatsPanel.tsx in TheIdle): neun Kacheln mit Zahl und Beschriftung:
## Gesamtlevel, Ausrüstung gecraftet, Boss-Versuche, Boss-Siege, Schaden insgesamt, Dungeon-Kills
## und (neu, Vorbereitung der Rangliste) Gesamtspielzeit, beste Dungeon-Laufzeit, meiste Kills in
## einem Lauf, dazu die Schatz-Goblins (gesehen, erlegt, entkommen; PRD_Beute_Fortschrittskette
## 7.5). Lokal kommen alle Zahlen aus dem Spielstand (`AccountSummary`), nicht aus einer
## Server-View; "Produzierte Ressourcen" entfällt mit den `accountResourceTotals` (Beschluss 19).
## Schaden und Kills haben Tausenderpunkte (`GermanNumberFormat`, `formatTotal` der Referenz).
##
## Beim Öffnen der Seite zählen die Zahlen von 0 hoch (PRD UI-Überarbeitung 5.4).
##
## Seit PRD GUI-Untermenüs P10 heißt der Abschnitt „Konto-Statistik“, und die Kacheln stehen in vier
## Gruppen mit Überschrift nebeneinander: Allgemein, Bosse, Dungeon, Schatz-Goblins. Texte und
## Größe der Gruppen kommen aus der `ProfileUiConfig`.
##
## Das Panel liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und danach
## bei jedem Signal, das die Zahlen ändert. Die Boss-Zahlen ändert das Ende eines Boss-Kampfes
## (`GameState.record_boss_result`), das dafür `boss_records_changed` meldet.

const AccountStatTileScene = preload("res://src/features/profile/account_stat_tile.tscn")

## Überschriften, Gruppen und Beschriftungen der Kacheln.
@export var ui_config: ProfileUiConfig

## Alle Kacheln, Gruppe für Gruppe, in der Reihenfolge von `_get_values`.
var _stat_tiles: Array[AccountStatTile] = []

@onready var _stats_panel: TitledPanel = %StatsPanel
@onready var _not_loaded_label: Label = %NotLoadedLabel
## Die Gruppen nebeneinander; jede hat eine Überschrift (Kind 0) und eine Spalte für die Kacheln
## (Kind 1).
@onready var _tiles: HBoxContainer = %Tiles


func _ready() -> void:
	_stats_panel.title = ui_config.stats_title
	_not_loaded_label.text = ui_config.not_loaded_text
	_build_groups()
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.skill_changed.connect(_on_skill_changed)
	GameState.account_stats_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


## Liest den `GameState` und zeigt die Zahlen.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_tiles.visible = GameState.has_game()
	if not GameState.has_game():
		return

	var values := _get_values(AccountSummary.from_save_data(GameState.save_data))
	var formatters := _get_formatters()
	for tile_index in _stat_tiles.size():
		_stat_tiles[tile_index].show_count(
			values[tile_index], formatters[tile_index], ui_config.tile_labels[tile_index]
		)


func _build_groups() -> void:
	var groups := _tiles.get_children()
	for group_index in groups.size():
		var group := groups[group_index]
		(group.get_child(0) as Label).text = ui_config.group_headings[group_index]
		for tile_number in ProfileUiConfig.GROUP_TILE_COUNTS[group_index]:
			var tile := AccountStatTileScene.instantiate() as AccountStatTile
			group.get_child(1).add_child(tile)
			_stat_tiles.append(tile)


## Die Zahlen, Gruppe für Gruppe: Allgemein, Bosse, Dungeon, Schatz-Goblins.
func _get_values(summary: AccountSummary) -> Array[float]:
	return [
		summary.total_level,
		summary.play_time_ms,
		summary.total_damage_dealt,
		summary.equipment_crafted_count,
		summary.boss_attempts,
		summary.boss_wins,
		summary.dungeon_kill_count,
		summary.dungeon_best_survival_ms,
		summary.dungeon_best_kills,
		summary.treasure_goblins_seen,
		summary.treasure_goblins_killed,
		summary.treasure_goblins_escaped,
	]


## Wie jede Zahl als Text erscheint, in der Reihenfolge von `_get_values`.
func _get_formatters() -> Array[Callable]:
	var count := _format_count
	var thousands := GermanNumberFormat.format_whole_number
	var duration := _format_duration_ms
	return [
		count,
		duration,
		thousands,
		count,
		count,
		count,
		thousands,
		duration,
		thousands,
		count,
		count,
		count,
	]


static func _format_count(value: float) -> String:
	return str(int(roundf(value)))


static func _format_duration_ms(milliseconds: float) -> String:
	return ElapsedTimeFormat.format_elapsed(milliseconds / 1000.0)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree() or not GameState.has_game():
		return
	for tile in _stat_tiles:
		tile.replay_count()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


func _on_skill_changed(_skill_type: Skills.SkillType) -> void:
	refresh()
