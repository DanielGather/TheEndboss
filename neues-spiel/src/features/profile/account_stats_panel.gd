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
## Das Panel liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und danach
## bei jedem Signal, das die Zahlen ändert. Die Boss-Zahlen ändert das Ende eines Boss-Kampfes
## (`GameState.record_boss_result`), das dafür `boss_records_changed` meldet.

const AccountStatTileScene = preload("res://src/features/profile/account_stat_tile.tscn")

## Die Beschriftungen der Kacheln, in der Reihenfolge von `_get_values`.
const TILE_LABELS: Array[String] = [
	"Gesamtlevel",
	"Ausrüstung gecraftet",
	"Boss-Versuche",
	"Boss-Siege",
	"Schaden insgesamt",
	"Dungeon-Kills",
	"Gesamtspielzeit",
	"Beste Dungeon-Laufzeit",
	"Meiste Kills in einem Lauf",
	"Schatz-Goblins gesehen",
	"Schatz-Goblins erlegt",
	"Schatz-Goblins entkommen",
]

@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _tiles: GridContainer = %Tiles


func _ready() -> void:
	for tile_label in TILE_LABELS:
		_tiles.add_child(AccountStatTileScene.instantiate())
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.skill_changed.connect(_on_skill_changed)
	GameState.account_stats_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt die Zahlen.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_tiles.visible = GameState.has_game()
	if not GameState.has_game():
		return

	var values := _get_values(AccountSummary.from_save_data(GameState.save_data))
	for tile_index in TILE_LABELS.size():
		(_tiles.get_child(tile_index) as AccountStatTile).show_tile(
			values[tile_index], TILE_LABELS[tile_index]
		)


func _get_values(summary: AccountSummary) -> Array[String]:
	return [
		str(summary.total_level),
		str(summary.equipment_crafted_count),
		str(summary.boss_attempts),
		str(summary.boss_wins),
		GermanNumberFormat.format_whole_number(summary.total_damage_dealt),
		GermanNumberFormat.format_whole_number(summary.dungeon_kill_count),
		ElapsedTimeFormat.format_elapsed(summary.play_time_ms / 1000.0),
		ElapsedTimeFormat.format_elapsed(summary.dungeon_best_survival_ms / 1000.0),
		GermanNumberFormat.format_whole_number(summary.dungeon_best_kills),
		str(summary.treasure_goblins_seen),
		str(summary.treasure_goblins_killed),
		str(summary.treasure_goblins_escaped),
	]


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


func _on_skill_changed(_skill_type: Skills.SkillType) -> void:
	refresh()
