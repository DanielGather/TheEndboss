class_name TotalLevelLabel
extends Label
## Das Gesamtlevel in der Kopfzeile (`Charakter-Level N` in App.tsx in TheIdle, Beschluss 37):
## die Summe der Level von Schmelzen und Schmieden, berechnet aus dem Spielstand
## (`SkillSet.get_total_level`). Das Label liest nur den `GameState` (Beschluss 35: `refresh()`
## einmal in `_ready()` und danach bei jedem Signal) und ist vor dem Laden unsichtbar.


func _ready() -> void:
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.skill_changed.connect(_on_skill_changed)
	refresh()


## Liest den `GameState` und zeigt das Gesamtlevel.
func refresh() -> void:
	visible = GameState.has_game()
	if not GameState.has_game():
		text = ""
		return
	text = "Gesamtlevel %d" % GameState.save_data.skills.get_total_level()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


func _on_skill_changed(_skill_type: Skills.SkillType) -> void:
	refresh()
