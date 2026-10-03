class_name XpApplication
extends RefCounted
## Ergebnis von `LevelCurve.apply_xp`: neue XP-Summe, neues Level und ob ein Levelaufstieg
## stattfand (XpApplication in TheIdle).

var new_xp: int
var new_level: int
var leveled_up: bool


static func create(total_xp: int, level: int, did_level_up: bool) -> XpApplication:
	var application := XpApplication.new()
	application.new_xp = total_xp
	application.new_level = level
	application.leveled_up = did_level_up
	return application
