class_name BossSelectPanel
extends VBoxContainer
## Die Boss-Auswahl (neu, ohne Vorbild in TheIdle): eine Zeile je Boss mit Name, bisherigen
## Versuchen und Siegen und dem Knopf "Kampf beginnen". Der Knopf bittet mit
## `fullscreen_scene_requested` um die Arena des Boss; die Hauptszene öffnet sie im ganzen Fenster
## (call down, signal up).
##
## Das Panel liest nur den `GameState` (Beschluss 35): `refresh()` einmal in `_ready()` und bei
## jedem Signal, das die Zahlen ändert (`load_state_changed`, `boss_records_changed`). Vor dem Laden
## steht ein Hinweis da. Namen und Reihenfolge kommen aus den Inhalten
## (`GameContent.boss_encounters`), die Arenen aus dem `BossRoster`.

## Die Hauptszene soll diese Szene im ganzen Fenster öffnen (die Arena des gewählten Boss). Die
## Hauptszene erkennt Panels mit diesem Wunsch am Namen des Signals.
signal fullscreen_scene_requested(scene: PackedScene)

const BossSelectRowScene = preload("res://src/features/boss_arena/boss_select_row.tscn")

## Die Texte des Fensters.
@export var ui_config: BossSelectUiConfig
## Welche Arena zu welchem Boss gehört.
@export var roster: BossRoster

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
	row.fight_requested.connect(fullscreen_scene_requested.emit.bind(entry.arena_scene))


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
