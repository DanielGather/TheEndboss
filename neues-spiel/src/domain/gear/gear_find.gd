class_name GearFind
extends RefCounted
## Würfelt einen Fund (PRD Item-Affixe 4.6 bis 4.8): welches Teil oder welcher Stab, mit welchen
## Affixen, Sockeln, welcher Qualität und, bei einem Kunstwerk, welchem Effekt. Reine Funktionen
## (Regel 5): Inhalt und Zufall kommen als Parameter.


## Die Qualität eines Funds nach `QualityTierDef.find_chance`; Normal ist der Rest.
static func roll_quality(
	quality_config: QualityConfig, rng: RandomNumberGenerator
) -> ItemQuality.Tier:
	var pick := rng.randf()
	for tier: ItemQuality.Tier in [
		ItemQuality.Tier.ARTWORK,
		ItemQuality.Tier.MASTERWORK,
		ItemQuality.Tier.FINE,
		ItemQuality.Tier.GOOD
	]:
		pick -= quality_config.get_find_chance(tier)
		if pick < 0.0:
			return tier
	return ItemQuality.Tier.NORMAL


## Welches Item fällt: mit `staff_share_percent` ein Stab, der auf dieser Stufe fallen kann, sonst
## ein Teil, je nach Gewicht.
static func roll_item_id(gear: GearDropConfig, tier: int, rng: RandomNumberGenerator) -> String:
	var staffs := gear.get_staffs_for_tier(tier)
	if not staffs.is_empty() and rng.randf() * 100.0 < gear.staff_share_percent:
		var staff_total := 0.0
		for staff in staffs:
			staff_total += staff.weight
		var staff_pick := rng.randf() * staff_total
		for staff in staffs:
			staff_pick -= staff.weight
			if staff_pick < 0.0:
				return staff.item_id
		return staffs[staffs.size() - 1].item_id
	var piece_total := 0.0
	for piece in gear.pieces:
		piece_total += piece.weight
	var piece_pick := rng.randf() * piece_total
	for piece in gear.pieces:
		piece_pick -= piece.weight
		if piece_pick < 0.0:
			return piece.item_id
	return gear.pieces[gear.pieces.size() - 1].item_id


## Ein Fund dieses Items aus dieser Quelle: Sockel und Affixe (nur Rüstung und Schmuck), Qualität
## und, bei einem Kunstwerk, ein Effekt aus dem Pool seiner Art. `null` für ein unbekanntes Item.
static func roll_piece(
	item_id: String,
	source: GearSourceDef,
	source_tier: int,
	origin_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> GearDrop:
	var equipment := content.get_item(item_id) as GridEquipmentItemDef
	if equipment == null:
		return null
	var rolled: ItemAffixes = null
	if GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
		var socket_count := GearRoll.roll_socket_count(
			equipment.equipment_slot, content.socket_config, rng
		)
		rolled = GearRoll.roll(
			equipment.equipment_slot,
			source,
			source_tier,
			origin_id,
			socket_count,
			content.gear_affixes,
			rng
		)
	var quality := roll_quality(content.quality_config, rng)
	return GearDrop.create(
		item_id, quality, roll_artwork_effect(equipment, quality, content, rng), rolled
	)


## Ein sicheres Start-Teil (PRD 4.6): Qualität Normal, alle Plätze im schlechtesten Tier, kein
## Sockel, der Grundwert aus der Config, die zwei Affixe zufällig. `null` für ein unbekanntes Item.
static func roll_starter_piece(
	starter: GearStarterPieceDef,
	origin_id: String,
	content: GameContent,
	rng: RandomNumberGenerator
) -> GearDrop:
	var equipment := content.get_item(starter.item_id) as GridEquipmentItemDef
	if equipment == null:
		return null
	var worst_only := GearTierWindowDef.new()
	var simple_source := GearSourceDef.new()
	simple_source.windows = [worst_only]
	var rolled := GearRoll.roll(
		equipment.equipment_slot,
		simple_source,
		1,
		origin_id,
		0,
		content.gear_affixes,
		rng,
		starter.base_affix_id
	)
	if rolled == null:
		return null
	return GearDrop.create(starter.item_id, ItemQuality.Tier.NORMAL, "", rolled, true)


## Der Effekt eines Kunstwerks: Schmuck zieht aus dem Pool des Juweliers, alles andere aus dem der
## Schmiede (wie beim Herstellen bisher); ohne Pool keiner. Auch für den Qualitäts-Wurf der
## Werkbank (PRD Item-Umschmieden 5.2). Ein Unikat bekommt nie einen: Seine Qualität wirkt nur auf
## den Grundwert (PRD Boss-Ressourcen und Unikate 5.1).
static func roll_artwork_effect(
	equipment: GridEquipmentItemDef,
	quality: ItemQuality.Tier,
	content: GameContent,
	rng: RandomNumberGenerator
) -> String:
	if quality != ItemQuality.Tier.ARTWORK or equipment.is_unique():
		return ""
	var is_jewellery := (
		equipment.equipment_slot
		in [GridEquipmentItemDef.EquipmentSlot.NECK, GridEquipmentItemDef.EquipmentSlot.RING]
	)
	var pool := content.artwork_effect_pool if is_jewellery else content.forge_artwork_effect_pool
	if pool == null or pool.entries.is_empty():
		return ""
	return QualityRoll.draw_effect(pool, rng.randf())
