class_name GearOrigin
extends RefCounted
## Woher ein Rüstungs- oder Schmuckstück stammt (PRD Item-Affixe 4.5): die Quelle mit ihren
## Tier-Fenstern und ihre ID (Boss oder Dungeon). Ein Set-Teil gehört zum Boss, dessen Beute-Tabelle
## es führt, ein neutrales Teil zum ersten Dungeon, in dem es fällt. Damit geben auch die
## Entwickler-Werkzeuge kein Stück ohne gewürfelte Werte aus. Reine Funktionen (Regel 5).

## Auf dieser Stufe der Quelle würfeln die Entwickler-Werkzeuge.
const DEV_SOURCE_TIER: int = 1

## Die Quelle mit ihren Tier-Fenstern.
var source: GearSourceDef = null
## Die ID des Bosses oder des Dungeons.
var origin_id: String = ""


## Die Herkunft dieses Items, oder `null` (kein Boss und kein Dungeon gibt es mit Werten).
static func find_for_item(item_id: String, content: GameContent) -> GearOrigin:
	for loot_table in content.boss_loot_tables:
		if loot_table == null or loot_table.gear_source == null:
			continue
		if loot_table.has_drop(item_id):
			return _create(loot_table.gear_source, loot_table.boss_id)
	if content.dungeon == null:
		return null
	for dungeon_def in content.dungeon.dungeons:
		if dungeon_def == null or dungeon_def.loot == null or dungeon_def.loot.gear == null:
			continue
		var gear := dungeon_def.loot.gear
		if gear.source == null:
			continue
		for piece in gear.pieces:
			if piece != null and piece.item_id == item_id:
				return _create(gear.source, dungeon_def.id)
	return null


## Die Quelle der Herkunft mit dieser ID (`ItemAffixes.origin_id`: Boss oder Dungeon), oder `null`.
## Ihr bestes Tier ist die Herkunfts-Grenze beim Umschmieden (PRD Item-Umschmieden 4.2).
static func find_source(origin_id: String, content: GameContent) -> GearSourceDef:
	for loot_table in content.boss_loot_tables:
		if loot_table != null and loot_table.boss_id == origin_id:
			return loot_table.gear_source
	if content.dungeon == null:
		return null
	for dungeon_def in content.dungeon.dungeons:
		if dungeon_def == null or dungeon_def.id != origin_id or dungeon_def.loot == null:
			continue
		return dungeon_def.loot.gear.source if dungeon_def.loot.gear != null else null
	return null


## Würfelt die Werte eines Stücks dieses Items aus seiner Herkunft auf Stufe 1 (Grundwert, Affixe,
## Sockel). Ein Unikat würfelt wie sein Fund (`UniqueRoll`: nur der Grundwert, auf seiner Stufe).
## `null` für alles, was keine Werte würfelt: Stäbe, Rahmen, Taschen, unbekannte Items und Teile
## ohne Herkunft.
static func roll_affixes(
	item_id: String, content: GameContent, rng: RandomNumberGenerator
) -> ItemAffixes:
	var equipment := content.get_item(item_id) as GridEquipmentItemDef
	if equipment == null or not GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
		return null
	if content.gear_affixes == null:
		return null
	if equipment.is_unique():
		var unique_drop := UniqueRoll.roll_piece(item_id, content, rng)
		return unique_drop.affixes if unique_drop != null else null
	var origin := find_for_item(item_id, content)
	if origin == null:
		return null
	var socket_count := GearRoll.roll_socket_count(
		equipment.equipment_slot, content.socket_config, rng
	)
	return GearRoll.roll(
		equipment.equipment_slot,
		origin.source,
		DEV_SOURCE_TIER,
		origin.origin_id,
		socket_count,
		content.gear_affixes,
		rng
	)


static func _create(gear_source: GearSourceDef, id: String) -> GearOrigin:
	var origin := GearOrigin.new()
	origin.source = gear_source
	origin.origin_id = id
	return origin
