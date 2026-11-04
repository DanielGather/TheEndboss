class_name Skills
extends RefCounted
## Die Fertigkeiten des Spiels. Es gibt nur Handwerk auf Knopfdruck: Schmelzen, Schmieden und
## Juwelier (Umplanung "kein Idle-Spiel", siehe docs/migration/PLAN.md). Ein neuer Skill = ein
## Eintrag in `SkillType`, ein Feld und ein Zweig in `GameContent` sowie eine `SkillConfig`.

enum SkillType {
	SMELTING,
	SMITHING,
	JEWELCRAFTING,
}


## Name des Enum-Werts (z. B. "SMELTING") für Log- und Fehlermeldungen.
static func get_key_name(skill_type: SkillType) -> String:
	return SkillType.keys()[skill_type]
