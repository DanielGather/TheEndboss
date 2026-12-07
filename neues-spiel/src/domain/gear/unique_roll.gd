class_name UniqueRoll
extends RefCounted
## Würfelt den Fund eines Unikats (PRD Boss-Ressourcen und Unikate 5.1): Sockel wie bei jedem Stück,
## nur einen Grundwert aus dem Pool seiner Item-Art im Tier-Fenster seines Bosses auf
## `UniqueItemDef.source_tier`, die Qualität wie bei Boss-Beute (Fund-Wurf, mindestens die Qualität
## der Boss-Stufe) und nie einen Kunstwerk-Effekt. Der Fund nach einem Sieg (Etappe 7) und das
## Dev-Werkzeug nutzen dieselbe Funktion. Reine Funktionen (Regel 5).


## Ein Fund dieses Unikats, oder `null` (kein Unikat, Boss ohne Ausrüstungs-Quelle, Item-Art ohne
## Pool). Reihenfolge des Zufalls wie `GearFind.roll_piece`: Sockel, Grundwert, Qualität.
static func roll_piece(
	item_id: String, content: GameContent, rng: RandomNumberGenerator
) -> GearDrop:
	var equipment := content.get_item(item_id) as GridEquipmentItemDef
	if equipment == null or not equipment.is_unique() or content.gear_affixes == null:
		return null
	var unique := equipment.unique
	var table := content.get_boss_loot_table(unique.boss_id)
	if table == null or table.gear_source == null:
		return null
	var socket_count := GearRoll.roll_socket_count(
		equipment.equipment_slot, content.socket_config, rng
	)
	var rolled := GearRoll.roll_base_only(
		equipment.equipment_slot,
		table.gear_source,
		unique.source_tier,
		unique.boss_id,
		socket_count,
		content.gear_affixes,
		rng
	)
	if rolled == null:
		return null
	var quality := maxi(
		GearFind.roll_quality(content.quality_config, rng), get_min_quality(unique, content)
	)
	return GearDrop.create(item_id, quality as ItemQuality.Tier, "", rolled)


## Die Qualität, die Boss-Beute auf der Stufe des Unikats mindestens hat
## (`BossTierDef.loot_quality`); Normal ohne Stufen.
static func get_min_quality(unique: UniqueItemDef, content: GameContent) -> ItemQuality.Tier:
	var encounter := content.get_boss_encounter(unique.boss_id)
	if encounter == null or encounter.tiers == null:
		return ItemQuality.Tier.NORMAL
	var tier_def := encounter.tiers.get_tier(unique.source_tier)
	return tier_def.loot_quality if tier_def != null else ItemQuality.Tier.NORMAL
