class_name SkillSet
extends RefCounted
## Der Stand aller Skills (`skills` in characterSave.ts, dort `Record<SkillType, { level, xp }>`).
## Jeder Skill hat ein benanntes Feld, wie `StatBlock` die Charakterwerte: Ein Skill kann weder
## fehlen noch `null` sein. Ein neuer Skill = ein Feld hier, ein Zweig in `get_progress` und
## `with_progress` (siehe `Skills`).
##
## Wie die anderen Wertobjekte wird ein `SkillSet` nach `create` nie verändert; `with_progress` gibt
## ein neues zurück.

## Stand des Schmelzens.
var smelting: SkillProgress
## Stand des Schmiedens.
var smithing: SkillProgress
## Stand des Juwelier-Handwerks.
var jewelcrafting: SkillProgress


## Ohne `jewelcrafting_progress` steht der Juwelier auf Level 1 ohne XP.
static func create(
	smelting_progress: SkillProgress,
	smithing_progress: SkillProgress,
	jewelcrafting_progress: SkillProgress = null
) -> SkillSet:
	var skills := SkillSet.new()
	skills.smelting = smelting_progress
	skills.smithing = smithing_progress
	skills.jewelcrafting = (
		jewelcrafting_progress if jewelcrafting_progress != null else SkillProgress.create_initial()
	)
	return skills


## Ein neuer Charakter: alle Skills auf Level 1 ohne XP.
static func create_initial() -> SkillSet:
	return create(
		SkillProgress.create_initial(),
		SkillProgress.create_initial(),
		SkillProgress.create_initial()
	)


func get_progress(skill_type: Skills.SkillType) -> SkillProgress:
	var progress: SkillProgress = null
	match skill_type:
		Skills.SkillType.SMELTING:
			progress = smelting
		Skills.SkillType.SMITHING:
			progress = smithing
		Skills.SkillType.JEWELCRAFTING:
			progress = jewelcrafting
		_:
			assert(false, "Unbekannter SkillType: %d" % skill_type)
	return progress


## Das Gesamtlevel: die Summe der Level aller Skills (Beschluss 37; in TheIdle ein DB-Trigger,
## `total_character_level`). Die XP zählen nicht; ein neuer Skill zählt automatisch mit.
func get_total_level() -> int:
	var total_level := 0
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		total_level += get_progress(skill_type).level
	return total_level


## Ein neues `SkillSet`, in dem der Stand von `skill_type` durch `new_progress` ersetzt ist. Der
## andere Skills sind dieselben Objekte wie hier.
func with_progress(skill_type: Skills.SkillType, new_progress: SkillProgress) -> SkillSet:
	var updated_skills := SkillSet.create(smelting, smithing, jewelcrafting)
	match skill_type:
		Skills.SkillType.SMELTING:
			updated_skills.smelting = new_progress
		Skills.SkillType.SMITHING:
			updated_skills.smithing = new_progress
		Skills.SkillType.JEWELCRAFTING:
			updated_skills.jewelcrafting = new_progress
		_:
			assert(false, "Unbekannter SkillType: %d" % skill_type)
	return updated_skills
