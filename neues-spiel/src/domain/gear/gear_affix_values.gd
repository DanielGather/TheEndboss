class_name GearAffixValues
extends RefCounted
## Rechnet aus einem gewürfelten Platz seinen Wert (PRD Item-Affixe 4.1 und 4.4): der Bereich des
## Tiers an der Stelle des Wurfs, gerundet auf den Schritt des Affixes; als Grundwert mal
## `base_value_factor`. Die Einheit ist die des Trägers (Charakterwerte als Zahl oder Anteil,
## Schadens- und Tempo-Affixe in Prozent, Stückzahl-Affixe als Zahl). Reine Funktionen (Regel 5).


## Der Wert dieses Platzes. 0 für einen unbekannten Affix.
static func get_value(rolled: RolledAffix, is_base_value: bool, config: GearAffixConfig) -> float:
	var affix := config.get_affix(rolled.affix_id)
	if affix == null:
		return 0.0
	if affix is CountGearAffixDef:
		return float((affix as CountGearAffixDef).count)
	var tier_range := affix.get_tier_range(rolled.tier)
	var value := lerpf(tier_range.x, tier_range.y, rolled.roll_t)
	if is_base_value:
		value *= config.base_value_factor
	return snappedf(value, affix.step)


## Die Charakterwerte, die dieses Stück gibt: sein Grundwert und seine Charakterwert-Affixe. Vor
## Qualität und Rahmen.
static func to_stat_block(item_affixes: ItemAffixes, config: GearAffixConfig) -> StatBlock:
	var values: Dictionary[Stats.StatKey, float] = {}
	for rolled in item_affixes.get_all():
		var stat_affix := config.get_affix(rolled.affix_id) as StatGearAffixDef
		if stat_affix == null:
			continue
		var is_base_value := rolled == item_affixes.base_value
		values[stat_affix.stat_key] = (
			values.get(stat_affix.stat_key, 0.0) + get_value(rolled, is_base_value, config)
		)
	return StatBlock.with_values(values)
