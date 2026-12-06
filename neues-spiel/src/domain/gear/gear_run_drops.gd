class_name GearRunDrops
extends RefCounted
## Die Ausrüstungs-Funde eines Dungeon-Laufs (PRD Item-Affixe 4.6): würfelt für jeden Toten und jede
## Truhe, ob und was fällt, mit einem eigenen Zufall (damit diese Würfe die übrige Beute nicht
## verschieben). Die ersten Toten einer neuen Figur geben die sicheren Start-Teile. Ohne
## `DungeonLootConfig.gear` oder ohne Affixe im Inhalt fällt nichts. Zustand eines Laufs.

const PERCENT: float = 100.0

var _gear: GearDropConfig = null
var _content: GameContent = null
var _origin_id: String = ""
var _tier: int = 1
var _starter_owed: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Die Funde dieses Laufs. `starter_owed`: wie viele Start-Teile die Figur noch bekommt.
static func create(
	dungeon: DungeonDef, tier: int, content: GameContent, starter_owed: int, gear_seed: int
) -> GearRunDrops:
	var drops := GearRunDrops.new()
	drops._rng.seed = gear_seed
	if dungeon == null or dungeon.loot == null or dungeon.loot.gear == null:
		return drops
	if content == null or content.gear_affixes == null:
		return drops
	drops._gear = dungeon.loot.gear
	drops._content = content
	drops._origin_id = dungeon.id
	drops._tier = tier
	drops._starter_owed = starter_owed
	return drops


## Fällt in diesem Lauf überhaupt Ausrüstung?
func is_active() -> bool:
	return _gear != null


## Was dieser Tote fallen lässt: ein noch offenes Start-Teil, dazu mit der Chance seiner Art ein
## Fund (normaler Gegner, Elite) oder die Stücke des Schatz-Goblins.
func roll_for_death(is_elite: bool, is_goblin: bool) -> Array[GearDrop]:
	var found: Array[GearDrop] = []
	if not is_active():
		return found
	if _starter_owed > 0:
		var starters := _content.gear_affixes.starter_pieces
		var starter := starters[starters.size() - _starter_owed]
		_starter_owed -= 1
		_append(found, GearFind.roll_starter_piece(starter, _origin_id, _content, _rng))
	if is_goblin:
		for piece_index in _gear.goblin_count:
			_append(found, _roll_find())
		return found
	var chance_percent := _gear.elite_chance_percent if is_elite else _gear.normal_chance_percent
	if _rng.randf() * PERCENT < chance_percent:
		_append(found, _roll_find())
	return found


## Was eine Truhe dieser Stufe an Ausrüstung enthält.
func roll_for_chest(chest_tier: ChestTier.Tier) -> Array[GearDrop]:
	var found: Array[GearDrop] = []
	if not is_active():
		return found
	var count := _gear.silver_chest_count
	if chest_tier == ChestTier.Tier.GOLD:
		count = _gear.gold_chest_count
	elif chest_tier == ChestTier.Tier.BRONZE:
		var has_gear := _rng.randf() * PERCENT < _gear.bronze_chest_chance_percent
		count = _gear.bronze_chest_count if has_gear else 0
	for piece_index in count:
		_append(found, _roll_find())
	return found


## Ein Fund dieses Dungeons und dieser Stufe, ohne Chance davor (Dev-Werkzeug); `null`, wenn hier
## keine Ausrüstung fällt.
func roll_find() -> GearDrop:
	return _roll_find() if is_active() else null


func _roll_find() -> GearDrop:
	var item_id := GearFind.roll_item_id(_gear, _tier, _rng)
	return GearFind.roll_piece(item_id, _gear.source, _tier, _origin_id, _content, _rng)


func _append(found: Array[GearDrop], drop: GearDrop) -> void:
	if drop != null:
		found.append(drop)
