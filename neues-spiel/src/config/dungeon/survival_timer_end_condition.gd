class_name SurvivalTimerEndCondition
extends DungeonEndCondition
## Der Lauf endet nach einer festen Zeit (`survivalTimer`): Wer so lange überlebt, hat gewonnen.

@export_group("Zeit")
## Dauer des Laufs in Sekunden (größer als 0). Referenz: `durationSec`.
@export var duration_sec: float = 0.0


func is_met(elapsed_seconds: float, _alive_enemy_count: int, _boss_killed: bool = false) -> bool:
	return elapsed_seconds >= duration_sec


func get_planned_end_sec() -> float:
	return duration_sec


func describe(texts: DungeonInfoUiConfig) -> String:
	return texts.end_survival_format.format(
		{"time": ElapsedTimeFormat.format_elapsed(duration_sec)}
	)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("duration_sec", duration_sec)
