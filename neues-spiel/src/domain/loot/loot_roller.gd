class_name LootRoller
extends RefCounted
## Würfelt eine Beute-Tabelle aus (PRD_Beute_Fortschrittskette 4.2): welche Items und wie viele,
## eine reine Entscheidung ohne Spawn und ohne Gutschrift (Regel 5). Für die neuen Quellen
## (Elite-Zusatz, Schatz-Goblin, Truhen, Boss-Material); die Drops der Gegner würfelt weiter
## `EnemyDrops`, und dessen Regeln für Chance und Menge gelten auch hier (`is_dropped`,
## `pick_quantity`).
##
## Reihenfolge: `guaranteed`, dann `independent`, dann `weighted`. Einträge, die auf der Stufe nicht
## gelten (`LootEntryDef.is_active_on_tier`), fallen weg. Die Stufe erhöht keine Chance (anders als
## der Zuschlag bei den Gegner-Drops, Entscheidung von Daniel vom 20.11.2026); die Menge wächst nur
## mit `loot_multiplier` der Modifikatoren, wie bei `EnemyDrops`. Gleiche Items werden zu einem
## Ergebnis zusammengefasst, in der Reihenfolge ihres ersten Vorkommens.
##
## **Würfe:** ein garantierter Eintrag einen (Menge), ein unabhängiger immer zwei (Chance, Menge),
## auch wenn er nicht fällt oder der Pech-Ausgleich ihn erzwingt, jeder Zug aus der Auswahl zwei
## (Zug, Menge), davor ein Wurf für `weighted_chance_percent`, wenn sie unter 100 liegt; bei einem
## `loot_multiplier` mit Rest einen mehr je Treffer (`EnemyDrops.roll_fraction`). Ein Eintrag
## außerhalb seiner Stufen würfelt nicht.
##
## **Pech-Ausgleich:** Ein unabhängiger Eintrag mit `pity_key` zählt jeden Versuch in `pity`; ist
## die Garantie fällig (`PityState.is_due`), fällt er sicher.
##
## **Selten (PRD 10):** Ein Ergebnis ist selten, wenn ein unabhängiger Eintrag mit einer Chance
## unter `rare_threshold_percent` (Prozent, aus `LootFeedbackConfig.rare_threshold`) oder mit
## `pity_key` es gebracht hat. Sichere Einträge und die Auswahl sind nie selten; 0 = nur der
## Pech-Ausgleich zählt.


static func roll(
	table: LootTableDef,
	tier: int,
	loot_multiplier: float,
	pity: PityState,
	rng: RandomNumberGenerator,
	rare_threshold_percent: float = 0.0
) -> Array[RolledItemDrop]:
	var quantities: Dictionary[String, int] = {}
	var rare_ids: Dictionary[String, bool] = {}
	for entry in table.guaranteed:
		if entry.is_active_on_tier(tier):
			var quantity := EnemyDrops.pick_quantity(entry, rng.randf())
			_add(quantities, entry.item_id, quantity, loot_multiplier, rng)
	for entry in table.independent:
		if entry.is_active_on_tier(tier):
			var is_hit := _roll_independent(quantities, entry, loot_multiplier, pity, rng)
			if is_hit and _is_rare_entry(entry, rare_threshold_percent):
				rare_ids[entry.item_id] = true
	_roll_weighted(quantities, table, tier, loot_multiplier, rng)
	var rolled_drops: Array[RolledItemDrop] = []
	for item_id in quantities:
		rolled_drops.append(
			RolledItemDrop.create(item_id, quantities[item_id], rare_ids.has(item_id))
		)
	return rolled_drops


## Der Index, in dessen Bereich `roll` (0 bis 1) fällt; jeder Bereich ist so groß wie sein Gewicht
## (wie `BossLoot.pick_weighted_index`). Ein Wurf von 1,0 fällt auf den letzten Eintrag. Alle
## Gewichte müssen größer als 0 sein.
static func pick_weighted_index(weights: PackedFloat64Array, roll: float) -> int:
	var total_weight := 0.0
	for weight in weights:
		total_weight += weight
	var remaining_weight := roll * total_weight
	for index in weights.size():
		remaining_weight -= weights[index]
		if remaining_weight < 0.0:
			return index
	return weights.size() - 1


## Ein unabhängiger Eintrag (zwei Würfe); gibt zurück, ob er getroffen hat.
static func _roll_independent(
	quantities: Dictionary[String, int],
	entry: LootEntryDef,
	loot_multiplier: float,
	pity: PityState,
	rng: RandomNumberGenerator
) -> bool:
	var chance_roll := rng.randf()
	var quantity_roll := rng.randf()
	var has_pity := not entry.pity_key.is_empty()
	var is_hit := (
		(has_pity and pity.is_due(entry.pity_key)) or EnemyDrops.is_dropped(entry, chance_roll)
	)
	if has_pity:
		pity.record_attempt(entry.pity_key, is_hit)
	if is_hit:
		var quantity := EnemyDrops.pick_quantity(entry, quantity_roll)
		_add(quantities, entry.item_id, quantity, loot_multiplier, rng)
	return is_hit


## `pick_count` Züge ohne Zurücklegen aus den Einträgen, die auf der Stufe gelten und ein Gewicht
## haben; sind keine mehr übrig, endet die Auswahl. Unter 100 % `weighted_chance_percent`
## entscheidet vorher ein Wurf, ob überhaupt gezogen wird.
static func _roll_weighted(
	quantities: Dictionary[String, int],
	table: LootTableDef,
	tier: int,
	loot_multiplier: float,
	rng: RandomNumberGenerator
) -> void:
	var candidates: Array[LootEntryDef] = []
	for entry in table.weighted:
		if entry.is_active_on_tier(tier) and entry.weight > 0.0:
			candidates.append(entry)
	if table.weighted_chance_percent < 100.0 and table.pick_count > 0 and not candidates.is_empty():
		if rng.randf() * 100.0 >= table.weighted_chance_percent:
			return
	for pick in table.pick_count:
		if candidates.is_empty():
			return
		var weights := PackedFloat64Array()
		for candidate in candidates:
			weights.append(candidate.weight)
		var picked := candidates.pop_at(pick_weighted_index(weights, rng.randf())) as LootEntryDef
		var quantity := EnemyDrops.pick_quantity(picked, rng.randf())
		_add(quantities, picked.item_id, quantity, loot_multiplier, rng)


static func _add(
	quantities: Dictionary[String, int],
	item_id: String,
	quantity: int,
	loot_multiplier: float,
	rng: RandomNumberGenerator
) -> void:
	var scaled_quantity := quantity
	if loot_multiplier > 1.0:
		scaled_quantity = EnemyDrops.scale_quantity(
			quantity, loot_multiplier, EnemyDrops.roll_fraction(quantity, loot_multiplier, rng)
		)
	quantities[item_id] = quantities.get(item_id, 0) + scaled_quantity


## Bringt dieser unabhängige Eintrag seltene Beute? Mit Pech-Ausgleich immer, sonst unter der
## Schwelle.
static func _is_rare_entry(entry: LootEntryDef, rare_threshold_percent: float) -> bool:
	return not entry.pity_key.is_empty() or entry.drop_chance_percent < rare_threshold_percent
