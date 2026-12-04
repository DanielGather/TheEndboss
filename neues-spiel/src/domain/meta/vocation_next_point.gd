class_name VocationNextPoint
extends RefCounted
## Woher der nächste Berufungspunkt kommt (PRD Berufungen und Passivbaum 4.5: „Nächster
## Punkt: Warlock Stufe 4“): die niedrigste noch nicht geschaffte Stufe über alle Bosse; bei
## Gleichstand der Boss, der in den Inhalten zuerst steht. Ein Boss ohne Stufen (Archivar) zählt
## als eine Stufe. Keiner (`null`), wenn schon alle vergebbaren Punkte verdient oder alle Stufen
## geschafft sind. Reine Entscheidung (Regel 5).

## `boss_id` des Bosses.
var boss_id: String
## Name des Bosses für den Spieler.
var boss_name: String
## Die Stufe, deren erster Sieg den Punkt gibt (ab 1).
var tier: int
## Hat der Boss Stufen? Ohne (Archivar) heißt der Punkt einfach „Sieg über …“.
var has_tiers: bool


static func create(
	next_boss_id: String, next_boss_name: String, next_tier: int, with_tiers: bool
) -> VocationNextPoint:
	var next_point := VocationNextPoint.new()
	next_point.boss_id = next_boss_id
	next_point.boss_name = next_boss_name
	next_point.tier = next_tier
	next_point.has_tiers = with_tiers
	return next_point


## Der nächste Punkt, oder null (siehe Klassenkommentar).
static func find(
	boss_records: Dictionary[String, BossRecord],
	encounters: Array[BossEncounterConfig],
	catalog: VocationCatalog
) -> VocationNextPoint:
	if VocationAllocation.count_earned_points(boss_records) >= catalog.max_allocatable_points:
		return null
	var best: VocationNextPoint = null
	for encounter in encounters:
		if encounter == null:
			continue
		var tier_count := _count_tiers(encounter)
		var record: BossRecord = boss_records.get(encounter.boss_id)
		var cleared := record.highest_cleared_tier if record != null else 0
		if cleared >= tier_count:
			continue
		if best == null or cleared + 1 < best.tier:
			best = create(
				encounter.boss_id, encounter.display_name, cleared + 1, _has_tiers(encounter)
			)
	return best


static func _count_tiers(encounter: BossEncounterConfig) -> int:
	return encounter.tiers.get_tier_count() if _has_tiers(encounter) else 1


static func _has_tiers(encounter: BossEncounterConfig) -> bool:
	return encounter.tiers != null and encounter.tiers.get_tier_count() > 0
