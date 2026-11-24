class_name ChestRoller
extends RefCounted
## Das Würfeln der Truhen (PRD_Beute_Fortschrittskette 8.1 und 8.2): ob ein Elite eine hinterlässt,
## welche Stufe sie hat und was darin ist. Alles beim Erscheinen; das Öffnen am Ende ist nur
## Darstellung. Rein: Config, Pech-Ausgleich und Zufall kommen als Parameter.
##
## Jede erschienene Truhe ist ein Versuch für den Pech-Ausgleich von Gold (`ChestConfig.pity_key`),
## auch die des Schatz-Goblins; Gold setzt ihn zurück.


## Lässt dieser Elite eine Truhe fallen? Ein Wurf je Elite, auch wenn die Grenze je Lauf
## (`max_elite_chests_per_run`, gezählt in `chests_so_far`) erreicht ist, damit die Würfe danach
## nicht davon abhängen.
static func rolls_elite_chest(
	config: ChestConfig,
	chests_so_far: int,
	rng: RandomNumberGenerator,
	chance_mult: float = 1.0,
	extra_cap: int = 0
) -> bool:
	var roll := rng.randf()
	if not config.enabled or chests_so_far >= config.max_elite_chests_per_run + extra_cap:
		return false
	return roll < config.elite_chest_chance * chance_mult


## Die Gewichte von Bronze, Silber und Gold auf dieser Dungeon-Stufe: Je Stufe über 1 wandert
## `gold_shift_per_tier` von Bronze zu Gold, Bronze höchstens bis 0.
static func get_tier_weights(config: ChestConfig, dungeon_tier: int) -> PackedFloat64Array:
	var shift := minf(config.weight_bronze, config.gold_shift_per_tier * maxi(0, dungeon_tier - 1))
	return PackedFloat64Array(
		[config.weight_bronze - shift, config.weight_silver, config.weight_gold + shift]
	)


## Die Stufe der Truhe eines Elites: nach Gewicht, Gold sicher, wenn der Pech-Ausgleich fällig ist.
## Ein Wurf, auch wenn der Ausgleich greift.
static func roll_elite_tier(
	config: ChestConfig, dungeon_tier: int, pity: PityState, rng: RandomNumberGenerator
) -> ChestTier.Tier:
	var roll := rng.randf()
	var tier := ChestTier.Tier.GOLD
	if not pity.is_due(config.pity_key):
		var weights := get_tier_weights(config, dungeon_tier)
		tier = LootRoller.pick_weighted_index(weights, roll) as ChestTier.Tier
	pity.record_attempt(config.pity_key, tier == ChestTier.Tier.GOLD)
	return tier


## Die Stufe der Truhe des Schatz-Goblins: Silber, mit `goblin_gold_chance` Gold (oder wenn der
## Pech-Ausgleich fällig ist). Ein Wurf.
static func roll_goblin_tier(
	config: ChestConfig, pity: PityState, rng: RandomNumberGenerator
) -> ChestTier.Tier:
	var roll := rng.randf()
	var is_gold := pity.is_due(config.pity_key) or roll < config.goblin_gold_chance
	pity.record_attempt(config.pity_key, is_gold)
	return ChestTier.Tier.GOLD if is_gold else ChestTier.Tier.SILVER


## Der Inhalt: jede Tabelle der Stufe (`LootRoller`, mit Stufe, Mengen-Faktor, Pech-Ausgleich und
## Schwelle für Seltenes), gleiche Items zusammengefasst (selten, wenn eins davon selten war), in
## der Reihenfolge ihres ersten Auftretens.
static func roll_contents(
	tables: Array[LootTableDef],
	dungeon_tier: int,
	loot_multiplier: float,
	pity: PityState,
	rng: RandomNumberGenerator,
	rare_threshold_percent: float = 0.0
) -> Array[RolledItemDrop]:
	var quantities: Dictionary[String, int] = {}
	var rare_ids: Dictionary[String, bool] = {}
	for table in tables:
		for rolled_drop in LootRoller.roll(
			table, dungeon_tier, loot_multiplier, pity, rng, rare_threshold_percent
		):
			quantities[rolled_drop.item_id] = (
				quantities.get(rolled_drop.item_id, 0) + rolled_drop.quantity
			)
			if rolled_drop.is_rare:
				rare_ids[rolled_drop.item_id] = true
	var contents: Array[RolledItemDrop] = []
	for item_id in quantities:
		contents.append(RolledItemDrop.create(item_id, quantities[item_id], rare_ids.has(item_id)))
	return contents


## Das Relikt einer Truhe dieser Stufe (PRD_Sockel_Praegen 9), oder leer: erst die Chance der Stufe,
## bei Gold dann der Pool (Gold-Pool zu `gold_pool_share`), dann gewichtet ein Relikt daraus.
static func roll_relic(
	tier: ChestTier.Tier, drops: RelicDropConfig, rng: RandomNumberGenerator
) -> String:
	if drops == null or rng.randf() >= drops.get_chance(tier):
		return ""
	var pool := drops.rare_pool
	if tier == ChestTier.Tier.GOLD and rng.randf() < drops.gold_pool_share:
		pool = drops.gold_pool
	var total := 0.0
	for entry in pool.weighted:
		total += entry.weight
	var pick := rng.randf() * total
	for entry in pool.weighted:
		pick -= entry.weight
		if pick < 0.0:
			return entry.item_id
	return pool.weighted[pool.weighted.size() - 1].item_id if not pool.weighted.is_empty() else ""


## Das Gold einer Truhe dieser Stufe (PRD Gold 3.1), oder 0. Ein Wurf.
static func roll_gold(
	tier: ChestTier.Tier, config: ChestGoldConfig, rng: RandomNumberGenerator
) -> int:
	var roll := rng.randf()
	if config == null or roll >= config.get_chance(tier):
		return 0
	return config.gold_amount
