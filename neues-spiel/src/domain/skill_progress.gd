class_name SkillProgress
extends RefCounted
## Level und XP eines Skills (`{ level, xp }` in characterSave.ts). Nach `create` wird das Objekt
## nie verändert; `LevelCurve.apply_xp` liefert die Werte für ein neues.

## Aktuelles Level. Mindestens 1.
var level: int
## Gesammelte XP insgesamt (nicht nur im aktuellen Level). Nie negativ.
var xp: int


static func create(skill_level: int, skill_xp: int) -> SkillProgress:
	assert(skill_level >= 1, "Das Level ist mindestens 1: %d" % skill_level)
	assert(skill_xp >= 0, "Die XP sind nie negativ: %d" % skill_xp)
	var progress := SkillProgress.new()
	progress.level = skill_level
	progress.xp = skill_xp
	return progress


## Ein neuer Charakter: Level 1 ohne XP.
static func create_initial() -> SkillProgress:
	return create(1, 0)
