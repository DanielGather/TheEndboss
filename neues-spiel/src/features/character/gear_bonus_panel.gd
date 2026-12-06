class_name GearBonusPanel
extends VBoxContainer
## „Weitere Boni“ im Charakter-Fenster (PRD Item-Affixe 7): alle Effekt- und Regel-Affixe der Stücke
## im aktiven Raster, je Affix summiert und mal Qualität („+12 % Frostschaden“, „+1 Geschoss“). Die
## Charakterwert-Affixe stehen schon in den Werten darüber. Ohne solche Affixe (und vor dem Laden)
## ist der Block nicht zu sehen. Die Zeilen liefert `GameState.get_gear_bonus_lines`; das Panel hört
## auf `stats_changed` (Regel 9: nichts gecacht). Überschrift aus der `GearAffixConfig`.

@onready var _panel: TitledPanel = %Panel
@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.stats_changed.connect(refresh)
	refresh()


## Liest die Zeilen neu und blendet den Block aus, wenn es keine gibt.
func refresh() -> void:
	for old_row in _rows.get_children():
		_rows.remove_child(old_row)
		old_row.queue_free()
	var lines := GameState.get_gear_bonus_lines()
	visible = not lines.is_empty()
	if lines.is_empty():
		return
	_panel.title = GameState.game_content.gear_affixes.bonus_panel_title
	for line in lines:
		var row := Label.new()
		row.text = line
		row.theme_type_variation = &"AccentLabel"
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows.add_child(row)


## Die Zeilen, wie sie zu sehen sind (für Tests).
func get_line_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _rows.get_children():
		texts.append((row as Label).text)
	return texts


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
