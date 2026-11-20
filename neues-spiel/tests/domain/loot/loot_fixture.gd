class_name LootFixture
extends RefCounted
## Gemeinsame Bausteine der Beute-Tests (PRD_Beute_Fortschrittskette 4 und 5): Einträge, Tabellen,
## Regeln des Pech-Ausgleichs und Zufall mit festem Seed.


## Ein Eintrag mit Chance in Prozent und Mengenbereich.
static func entry(
	item_id: String, chance_percent: float = 100.0, quantity_min: int = 1, quantity_max: int = 1
) -> LootEntryDef:
	var loot_entry := LootEntryDef.new()
	loot_entry.item_id = item_id
	loot_entry.drop_chance_percent = chance_percent
	loot_entry.quantity_min = quantity_min
	loot_entry.quantity_max = quantity_max
	return loot_entry


## Ein Eintrag für die Auswahl-Gruppe mit diesem Gewicht (Menge 1).
static func weighted_entry(item_id: String, weight: float) -> LootEntryDef:
	var loot_entry := entry(item_id)
	loot_entry.weight = weight
	return loot_entry


## Eine Tabelle aus drei Gruppen; `pick_count` Züge aus der Auswahl.
static func table(
	guaranteed: Array[LootEntryDef] = [],
	independent: Array[LootEntryDef] = [],
	weighted: Array[LootEntryDef] = [],
	pick_count: int = 0
) -> LootTableDef:
	var loot_table := LootTableDef.new()
	loot_table.guaranteed = guaranteed
	loot_table.independent = independent
	loot_table.weighted = weighted
	loot_table.pick_count = pick_count
	return loot_table


static func rule(key: String, guarantee_after: int, is_persistent: bool = true) -> PityRuleDef:
	var pity_rule := PityRuleDef.new()
	pity_rule.key = key
	pity_rule.guarantee_after = guarantee_after
	pity_rule.persistent = is_persistent
	return pity_rule


static func rules(rule_list: Array[PityRuleDef]) -> PityRulesConfig:
	var config := PityRulesConfig.new()
	config.rules = rule_list
	return config


## Ein Pech-Ausgleich ohne Regeln (für Tabellen ohne `pity_key`).
static func no_pity() -> PityState:
	return PityState.create(rules([]))


static func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Die Menge dieses Items im Ergebnis, 0 ohne Eintrag.
static func quantity_of(drops: Array[RolledItemDrop], item_id: String) -> int:
	for rolled_drop in drops:
		if rolled_drop.item_id == item_id:
			return rolled_drop.quantity
	return 0


static func item_ids_of(drops: Array[RolledItemDrop]) -> Array[String]:
	var item_ids: Array[String] = []
	for rolled_drop in drops:
		item_ids.append(rolled_drop.item_id)
	return item_ids
