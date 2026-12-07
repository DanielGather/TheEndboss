class_name UniqueRunWarning
extends VBoxContainer
## Die Warnung vor einem Lauf oder Boss-Kampf, solange ein Unikat im aktiven Raster liegt (PRD
## Boss-Ressourcen und Unikate 5.1): je Unikat eine rote Zeile, z. B. „Unikat: Du brennst“. Hört
## selbst auf den `GameState` (Raster und Laden); ohne Unikat unsichtbar. Steht im Dungeon und im
## Boss-Fenster über dem Start-Knopf.


func _ready() -> void:
	GameState.grid_changed.connect(refresh)
	GameState.load_state_changed.connect(_on_load_state_changed)
	refresh()


## Baut die Zeilen aus den Warnungen des `GameState` neu.
func refresh() -> void:
	for old_label in get_children():
		remove_child(old_label)
		old_label.queue_free()
	var warnings := GameState.get_unique_run_warnings()
	visible = not warnings.is_empty()
	for warning in warnings:
		var warning_label := Label.new()
		warning_label.text = warning
		warning_label.theme_type_variation = &"DangerLabel"
		warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(warning_label)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
