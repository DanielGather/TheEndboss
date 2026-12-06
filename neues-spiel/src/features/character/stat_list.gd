class_name StatList
extends VBoxContainer
## Die Werteübersicht (StatList.tsx in TheIdle): eine Zeile (`StatRow`) je Charakterwert in der
## Reihenfolge der Charakterwerte. Basiswert, Ausrüstungsbonus und Endwert kommen ausschließlich aus
## `GameState.get_final_stats()` (Regel 9: kein paralleler Wert, nichts wird gecacht); das Panel
## frischt bei `stats_changed` auf (aktives Raster, Passivbaum oder Runen geändert) und beim Laden.
## Vor dem Laden steht ein Hinweis da (Beschluss 35).

const StatRowScene = preload("res://src/features/character/stat_row.tscn")

@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _rows: GridContainer = %Rows


func _ready() -> void:
	for definition in Stats.get_definitions():
		_rows.add_child(StatRowScene.instantiate())
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.stats_changed.connect(refresh)
	refresh()


## Liest die Endwerte des `GameState` und zeigt sie.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_rows.visible = GameState.has_game()
	if not GameState.has_game():
		return

	var final_stats := GameState.get_final_stats()
	var definitions := Stats.get_definitions()
	for row_index in definitions.size():
		var definition := definitions[row_index]
		(_rows.get_child(row_index) as StatRow).show_stat(
			definition, final_stats.get_breakdown(definition.key)
		)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
