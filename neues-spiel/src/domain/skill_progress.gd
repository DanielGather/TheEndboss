class_name SkillProgress
extends RefCounted
## Level und XP eines Skills (`{ level, xp }` in characterSave.ts). Nach `create` wird das Objekt
## nie verändert. Seit dem 06.12.2026 wird der Stand nur noch gelesen und gespeichert
## (die Stationen haben kein Level mehr), bis das Feld aus dem Spielstand verschwindet.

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
