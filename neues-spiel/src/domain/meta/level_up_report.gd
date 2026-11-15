class_name LevelUpReport
extends RefCounted
## Was ein Lauf oder Kampf zum Charakter-Level beigetragen hat (seit 15.11.2026, ersetzt den
## Bericht der Meilensteine), für den Ergebnis-Bildschirm: Level vorher und nachher und die freien
## Punkte des Passivbaums danach. Nach `create` nie verändert.

## Das Level vor dem Buchen.
var level_before: int
## Das Level danach.
var level_after: int
## Die freien Punkte des Passivbaums nach dem Lauf.
var available_points: int


static func create(before: int, after: int, available: int) -> LevelUpReport:
	var report := LevelUpReport.new()
	report.level_before = before
	report.level_after = after
	report.available_points = available
	return report


## Ist der Charakter in diesem Lauf aufgestiegen?
func has_level_up() -> bool:
	return level_after > level_before


## Wie viele Level es waren.
func get_levels_gained() -> int:
	return maxi(level_after - level_before, 0)
