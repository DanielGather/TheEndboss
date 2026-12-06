class_name Skills
extends RefCounted
## Die Berufe des Spiels: Schmelzen, Schmieden und Juwelier (Umplanung "kein Idle-Spiel", siehe
## docs/migration/PLAN.md). Level und XP haben sie seit dem 06.12.2026 nicht mehr; der Typ benennt
## noch den Beruf eines Rezepts, eines Ereignisses und des Mitleids-Zählers. Die Nummern stehen im
## Spielstand (`skills`, `quality_pity`): keinen Eintrag entfernen oder umsortieren.

enum SkillType {
	SMELTING,
	SMITHING,
	JEWELCRAFTING,
}


## Name des Enum-Werts (z. B. "SMELTING") für Log- und Fehlermeldungen.
static func get_key_name(skill_type: SkillType) -> String:
	return SkillType.keys()[skill_type]
