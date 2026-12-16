class_name RuneDrop
extends RefCounted
## Das Würfeln einer Rune aus einer Truhe oder nach einem Boss-Sieg (PRD Stäbe/Runen/Passivbaum
## 5.8): erst die Chance, dann gewichtet eine Unterstützungs-Rune aus dem Pool. Jeder Aufruf
## verbraucht genau zwei Zufallswerte, ob eine Rune fällt oder nicht. Reine Funktionen (Regel 5).


## Die Rune einer Truhe dieser Stufe als Item-ID, oder leer.
static func roll_chest(
	tier: ChestTier.Tier, catalog: RuneCatalog, rng: RandomNumberGenerator
) -> String:
	if catalog == null or catalog.drops == null:
		return ""
	return _roll(catalog.drops.get_chest_chance(tier), catalog.drops.chest_level, catalog, rng)


## Die Rune nach einem Sieg über einen Boss dieser Stufe als Item-ID, oder leer.
## `chance_multiplier`: Beute-Bonus der Bedingungen.
static func roll_boss(
	boss_tier: int, catalog: RuneCatalog, rng: RandomNumberGenerator, chance_multiplier: float = 1.0
) -> String:
	if catalog == null or catalog.drops == null:
		return ""
	var drops := catalog.drops
	return _roll(
		drops.boss_chance * chance_multiplier, drops.get_boss_level(boss_tier), catalog, rng
	)


static func _roll(
	chance: float, level: int, catalog: RuneCatalog, rng: RandomNumberGenerator
) -> String:
	var chance_roll := rng.randf()
	var pick_roll := rng.randf()
	if chance_roll >= chance:
		return ""
	var weights := catalog.drops.weights
	var total := 0.0
	for rune_id in weights:
		total += weights[rune_id]
	var pick := pick_roll * total
	var picked_id: StringName = &""
	for rune_id in weights:
		picked_id = rune_id
		pick -= weights[rune_id]
		if pick < 0.0:
			break
	if String(picked_id).is_empty():
		return ""
	return RuneItemDef.support_item_id(picked_id, level)
