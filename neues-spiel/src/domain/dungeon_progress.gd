class_name DungeonProgress
extends RefCounted
## Die Regeln um den Fortschritt in den Dungeons (PRD_Dungeon_Skalierung 13): welche Stufen
## wählbar sind, ob ein Dungeon freigeschaltet ist und wie ein Ergebnis den Fortschritt ändert.
## Reine Funktionen (Regel 5) über `Dictionary[String, DungeonProgressEntry]` (je `dungeon_id`);
## `GameState` führt aus und speichert. Ein Dungeon ohne Eintrag hat keinen Fortschritt.

## Die höchste wählbare Stufe, wenn alle frei sind und der Dungeon kein Ende hat.
const UNLIMITED_TIER: int = 2147483647


## Der Fortschritt in diesem Dungeon; ohne Eintrag ein leerer (nichts geschafft, niedrigste Stufe).
static func get_entry(
	progress: Dictionary[String, DungeonProgressEntry], dungeon: DungeonDef
) -> DungeonProgressEntry:
	if progress.has(dungeon.id):
		return progress[dungeon.id]
	return DungeonProgressEntry.create_empty(dungeon.min_tier)


## Die höchste wählbare Stufe: der Fortschritt plus `unlock_ahead`, mindestens
## `start_unlocked_tier`,
## höchstens die letzte Stufe des Dungeons. Mit `ALL` alle (bis `max_tier`, sonst unbegrenzt).
static func get_highest_unlocked_tier(
	progress: Dictionary[String, DungeonProgressEntry], dungeon: DungeonDef, config: DungeonConfig
) -> int:
	if config.tier_unlock_mode == DungeonConfig.TierUnlockMode.ALL:
		return dungeon.max_tier if dungeon.max_tier > 0 else UNLIMITED_TIER
	var entry := get_entry(progress, dungeon)
	var highest := maxi(
		config.start_unlocked_tier, entry.highest_cleared_tier + config.unlock_ahead
	)
	if dungeon.max_tier > 0:
		highest = mini(highest, dungeon.max_tier)
	return highest


## Darf diese Stufe gewählt werden? Sie muss im Dungeon existieren und freigeschaltet sein.
static func is_tier_unlocked(
	progress: Dictionary[String, DungeonProgressEntry],
	dungeon: DungeonDef,
	config: DungeonConfig,
	tier: int
) -> bool:
	return dungeon.has_tier(tier) and tier <= get_highest_unlocked_tier(progress, dungeon, config)


## Ist der Dungeon freigeschaltet? Ohne Voraussetzung immer, sonst `is_requirement_met`.
static func is_dungeon_unlocked(
	progress: Dictionary[String, DungeonProgressEntry],
	dungeon: DungeonDef,
	boss_records: Dictionary[String, BossRecord] = {}
) -> bool:
	return is_requirement_met(dungeon.unlock_requirement, progress, boss_records)


## Ist diese Voraussetzung erfüllt (eines Dungeons oder eines Rezepts, `Eligibility`)? Ohne
## Voraussetzung immer; sonst muss die genannte Stufe des genannten Dungeons geschafft sein oder vom
## genannten Boss mindestens eine Stufe (`boss_records`, Boss-ID -> Rekord; die Siege allein zählen
## nicht, sie überleben den Neustart im Profil).
static func is_requirement_met(
	requirement: DungeonUnlockRequirement,
	progress: Dictionary[String, DungeonProgressEntry],
	boss_records: Dictionary[String, BossRecord]
) -> bool:
	if requirement == null:
		return true
	if requirement.kind == DungeonUnlockRequirement.Kind.BOSS_DEFEATED:
		return (
			boss_records.has(requirement.boss_id)
			and boss_records[requirement.boss_id].highest_cleared_tier > 0
		)
	if not progress.has(requirement.dungeon_id):
		return false
	return progress[requirement.dungeon_id].highest_cleared_tier >= requirement.tier


## Der Fortschritt nach einem Lauf: Die gespielte Stufe ist die zuletzt gewählte, und wer sie
## geschafft hat (`is_cleared`), hebt die höchste geschaffte Stufe an (nie darunter). Ein neues
## Dictionary; das übergebene bleibt unverändert.
static func apply_run_result(
	progress: Dictionary[String, DungeonProgressEntry],
	dungeon: DungeonDef,
	tier: int,
	is_cleared: bool
) -> Dictionary[String, DungeonProgressEntry]:
	var previous := get_entry(progress, dungeon)
	var cleared_tier := previous.highest_cleared_tier
	if is_cleared:
		cleared_tier = maxi(cleared_tier, tier)
	var updated := progress.duplicate()
	updated[dungeon.id] = DungeonProgressEntry.create(cleared_tier, tier)
	return updated
