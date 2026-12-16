class_name UniqueFind
extends RefCounted
## Der Fund eines Unikats nach einem Boss-Sieg (PRD Boss-Ressourcen und Unikate 5.5): Jedes Unikat
## des Bosses hat ab seiner Stufe (`UniqueItemDef.source_tier`) je Sieg `drop_chance`, dazu den
## Pech-Ausgleich mit der Item-ID als Schlüssel (`PityState`, Regel in `pity_rules.tres`): Ist er
## fällig, kommt es sicher. Auf einer niedrigeren Stufe wird nicht gewürfelt und nicht gezählt. Das
## Stück würfelt `UniqueRoll` wie beim Dev-Werkzeug. Reine Funktionen (Regel 5).


## Die Funde dieses Sieges (leer ohne Fund). Zählt im `pity` mit. `chance_multiplier`: Beute-Bonus
## der Bedingungen.
static func roll(
	boss_id: String,
	tier: int,
	content: GameContent,
	pity: PityState,
	rng: RandomNumberGenerator,
	chance_multiplier: float = 1.0
) -> Array[GearDrop]:
	var drops: Array[GearDrop] = []
	for equipment in list_for_boss(boss_id, content):
		var drop := roll_one(equipment, tier, content, pity, rng, chance_multiplier)
		if drop != null:
			drops.append(drop)
	return drops


## Ein Versuch für dieses Unikat: `null` ohne Fund oder unter seiner Stufe (dann ohne Wurf).
static func roll_one(
	equipment: GridEquipmentItemDef,
	tier: int,
	content: GameContent,
	pity: PityState,
	rng: RandomNumberGenerator,
	chance_multiplier: float = 1.0
) -> GearDrop:
	if tier < equipment.unique.source_tier:
		return null
	var chance := equipment.unique.drop_chance * chance_multiplier
	var is_hit := rng.randf() < chance or pity.is_due(equipment.id)
	pity.record_attempt(equipment.id, is_hit)
	if not is_hit:
		return null
	return UniqueRoll.roll_piece(equipment.id, content, rng)


## Die Unikate, die dieser Boss fallen lassen kann, in der Reihenfolge des Inhalts.
static func list_for_boss(boss_id: String, content: GameContent) -> Array[GridEquipmentItemDef]:
	var uniques: Array[GridEquipmentItemDef] = []
	for item in content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment != null and equipment.is_unique() and equipment.unique.boss_id == boss_id:
			uniques.append(equipment)
	return uniques
