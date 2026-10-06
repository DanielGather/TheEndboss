class_name DefeatAllEnemiesEndCondition
extends DungeonEndCondition
## Der Lauf endet nicht nach fester Zeit, sondern erst, wenn nach dem Ende der letzten Welle (danach
## spawnt garantiert nichts mehr) kein Gegner mehr lebt (`defeatAllEnemies`, Daniel-Feature).

@export_group("Zeit")
## Ab wann in Sekunden nichts mehr spawnt: Ende der letzten Welle (10 Wellen à 30 s = 300). Ändert
## sich die Zahl oder Dauer der Wellen, muss dieser Wert mit. Referenz: `lastWaveEndsAtSec`.
@export var last_wave_ends_at_sec: float = 0.0


func is_met(elapsed_seconds: float, alive_enemy_count: int) -> bool:
	return elapsed_seconds >= last_wave_ends_at_sec and alive_enemy_count == 0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("last_wave_ends_at_sec", last_wave_ends_at_sec)
