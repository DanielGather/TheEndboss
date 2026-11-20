class_name EnemyDrops
extends RefCounted
## Das Auswürfeln der Drops eines gestorbenen Gegners (`rollEnemyDrops` in rollEnemyDrops.ts in
## TheIdle): welche Items fallen und wie viele, eine reine Entscheidung ohne Spawn (Regel 5). Das
## Erzeugen der sichtbaren Items macht die Szene (Phase 8b).
##
## Jeder Eintrag wird einzeln gewürfelt: erst die Dropchance (Prozent), bei Erfolg die Menge
## zwischen `quantity_min` und `quantity_max` (beide eingeschlossen), in der Reihenfolge der Liste.
##
## **Würfe:** `roll` würfelt mit dem übergebenen `RandomNumberGenerator`, **zwei Würfe je Eintrag**
## (Dropchance, Menge), auch wenn der Eintrag nicht fällt: ein Eintrag verbraucht immer gleich
## viel. Die Referenz würfelt die Menge nur bei einem Treffer. Der Kern `roll_from_rolls` ist rein
## und bekommt die Würfe als Liste (ein Generator lässt sich nicht auf genau 0,5 setzen).


## Die Drops mit Würfen aus `rng`. `loot_multiplier` (Modifikatoren, `ActiveModifiers`) vergrößert
## die Mengen (`scale_quantity`); bei 1 gibt es keinen zusätzlichen Wurf. `chance_bonus_points`
## (Stufe, `DungeonDef.get_drop_chance_bonus_points`) erhöht jede Chance über 0.
static func roll(
	drops: Array[ItemDropDef],
	rng: RandomNumberGenerator,
	loot_multiplier: float = 1.0,
	chance_bonus_points: float = 0.0
) -> Array[RolledItemDrop]:
	var rolls := PackedFloat64Array()
	for drop in drops:
		var chance_roll := rng.randf()
		var quantity_roll := rng.randf()
		rolls.append(chance_roll)
		rolls.append(quantity_roll)
	var rolled_drops := roll_from_rolls(drops, rolls, chance_bonus_points)
	if loot_multiplier <= 1.0:
		return rolled_drops
	var scaled_drops: Array[RolledItemDrop] = []
	for rolled_drop in rolled_drops:
		var scaled_quantity := scale_quantity(
			rolled_drop.quantity,
			loot_multiplier,
			roll_fraction(rolled_drop.quantity, loot_multiplier, rng)
		)
		scaled_drops.append(RolledItemDrop.create(rolled_drop.item_id, scaled_quantity))
	return scaled_drops


## Die Menge mal Faktor: der ganze Teil sicher, der Rest als Chance auf eins mehr (1 x 1,25 gibt
## in einem von vier Fällen 2). So stimmt der Durchschnitt, auch wenn die Menge meist 1 ist.
## `fraction_roll` (0 bis 1) entscheidet über den Rest; ein Wurf unter dem Rest trifft.
static func scale_quantity(quantity: int, multiplier: float, fraction_roll: float) -> int:
	var scaled := float(quantity) * multiplier
	var whole := floori(scaled)
	return whole + (1 if fraction_roll < scaled - float(whole) else 0)


## Der Wurf für den Rest, nur wenn es einen gibt (sonst bleibt der Generator unberührt).
static func roll_fraction(quantity: int, multiplier: float, rng: RandomNumberGenerator) -> float:
	var scaled := float(quantity) * multiplier
	if scaled - floorf(scaled) <= 0.0:
		return 1.0
	return rng.randf()


## Der reine Kern: `rolls` hat zwei Einträge je Drop (Index 2 * i = Dropchance-Wurf,
## 2 * i + 1 = Mengen-Wurf, beide 0 bis 1). Die Liste muss lang genug sein.
static func roll_from_rolls(
	drops: Array[ItemDropDef], rolls: PackedFloat64Array, chance_bonus_points: float = 0.0
) -> Array[RolledItemDrop]:
	assert(rolls.size() >= drops.size() * 2, "Zwei Würfe je Drop: %d Würfe" % rolls.size())
	var rolled_drops: Array[RolledItemDrop] = []
	for drop_index in drops.size():
		var drop := drops[drop_index]
		var chance_roll := rolls[drop_index * 2]
		if not is_dropped(drop, chance_roll, chance_bonus_points):
			continue
		var quantity := pick_quantity(drop, rolls[drop_index * 2 + 1])
		rolled_drops.append(RolledItemDrop.create(drop.item_id, quantity))
	return rolled_drops


## Fällt der Drop bei diesem Wurf? Ein Wurf unter der Chance trifft (`random() * 100 <
## dropChancePercent`). `randf()` liefert Werte in [0, 1] und damit auch genau 1,0; bei 100 %
## zählt deshalb jeder Wurf, sonst wäre ein Wurf von 1,0 ein Fehlschlag. Bei 0 % trifft keiner.
static func is_dropped(
	drop: ItemDropDef, chance_roll: float, chance_bonus_points: float = 0.0
) -> bool:
	var chance_percent := get_chance_percent(drop, chance_bonus_points)
	return chance_percent >= 100.0 or chance_roll * 100.0 < chance_percent


## Die Chance in Prozent mit dem Zuschlag der Stufe (PRD Balancing-Leiter 6): eingestellte Chance
## plus Zuschlag, höchstens 100. Ein Drop mit 0 % bleibt aus (er ist bewusst abgeschaltet), ein Drop
## ohne `gets_tier_bonus` behält seine Chance auf jeder Stufe (Glutkohle).
static func get_chance_percent(drop: ItemDropDef, chance_bonus_points: float = 0.0) -> float:
	if drop.drop_chance_percent <= 0.0:
		return 0.0
	if not drop.gets_tier_bonus:
		return minf(drop.drop_chance_percent, 100.0)
	return minf(drop.drop_chance_percent + chance_bonus_points, 100.0)


## Die Menge bei diesem Wurf: `min + floor(Wurf * (max - min + 1))`, höchstens `max` (ein Wurf von
## genau 1,0 läge sonst eine Menge darüber).
static func pick_quantity(drop: ItemDropDef, quantity_roll: float) -> int:
	var quantity_range := drop.quantity_max - drop.quantity_min + 1
	return mini(drop.quantity_min + floori(quantity_roll * quantity_range), drop.quantity_max)
