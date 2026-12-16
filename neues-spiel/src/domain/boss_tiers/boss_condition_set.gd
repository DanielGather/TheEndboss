class_name BossConditionSet
extends RefCounted
## Die für einen Boss-Kampf zugeschalteten Bedingungen und was aus ihnen folgt (PRD
## Boss-Bedingungen): Kampfwerte, Zielstärke, Beute-Bonus und die Stufe, unter der Sieg und
## Item-Auswahl gebucht werden (1 + Zahl der Bedingungen, höchstens die letzte). Nach `create` nie
## verändert; ohne Bedingung ist alles neutral.

## Die wirksamen Bedingungen in der Reihenfolge des Bosses.
var conditions: Array[BossAffixDef] = []
## Die Stufe, die ihrer Zahl entspricht (ab 1).
var tier: int = 1
## Was sie am Kampf ändern.
var modifiers: BossTierModifiers = BossTierModifiers.neutral()
## Faktor auf Materialmenge, Runen- und Unikat-Chance (1 = kein Bonus).
var loot_multiplier: float = 1.0
## Die Zielstärke der Grundform mal das Gewicht jeder Bedingung; 0 ohne Config.
var recommended_power: float = 0.0


## Die Auswahl `wanted_ids` für diesen Boss. Doppelte und für ihn nicht erlaubte IDs zählen nicht.
## Ein Boss ohne Config (null) hat keine Bedingungen.
static func create(
	wanted_ids: PackedStringArray, config: BossTierConfig, pool: BossAffixPoolConfig
) -> BossConditionSet:
	var condition_set := BossConditionSet.new()
	if config == null:
		return condition_set
	condition_set.recommended_power = config.base_recommended_power
	for condition_id in config.condition_ids:
		var condition := pool.get_affix(condition_id)
		if condition == null or not wanted_ids.has(condition_id):
			continue
		condition_set.conditions.append(condition)
		condition_set.loot_multiplier += condition.loot_bonus_percent / 100.0
		condition_set.recommended_power *= condition.power_weight
	condition_set.tier = mini(1 + condition_set.conditions.size(), config.get_tier_count())
	condition_set.modifiers = BossTierModifiers.create(1.0, 1.0, 1.0, condition_set.conditions)
	return condition_set


## Sind die Bedingungen dieses Bosses frei? Ab dem ersten Sieg; nach einem Neustart im Profil
## (`BossRecord.without_cleared_tiers`) wieder erst nach dem nächsten.
static func is_unlocked(record: BossRecord) -> bool:
	return record.highest_cleared_tier > 0


## Die IDs der wirksamen Bedingungen.
func get_ids() -> PackedStringArray:
	var condition_ids := PackedStringArray()
	for condition in conditions:
		condition_ids.append(condition.id)
	return condition_ids
