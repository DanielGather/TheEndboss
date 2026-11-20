class_name DungeonRunLoot
extends RefCounted
## Die Beute eines Dungeon-Laufs: EXP-Orbs und Item-Drops der Toten, die Magnete und die Ansichten
## dazu. Aus der Welt herausgelöst, damit die Welt Platz behält und weitere Beute (Truhen,
## Schatz-Goblin, PRD_Beute_Fortschrittskette) hier andockt statt in der Welt. Die Welt meldet die
## Toten (`drop_from`) und lässt im laufenden Lauf einsammeln (`collect`); gebucht wird weiter erst
## am Ende des Laufs. Zustand eines Laufs.
##
## Ein Elite würfelt zusätzlich den Elite-Zusatz seines Dungeons (`DungeonLootConfig`, Eisen-Teaser
## der Krypta) mit dem Pech-Ausgleich des Laufs (`get_pity`, am Ende gebucht), der Schatz-Goblin
## seinen Jackpot und seine Spritzer. Dafür gibt es einen eigenen Zufall (Seed des Laufs + 3, wie
## Elites + 1 und Magnete + 2), damit diese Beute die Würfe der Gegner-Drops nicht verschiebt.

## Abstand des Seeds der Magnet-Spawnpunkte zum Seed des Laufs.
const MAGNET_SEED_OFFSET: int = 2
## Abstand des Seeds des Elite-Zusatzes zum Seed des Laufs.
const BONUS_SEED_OFFSET: int = 3

var _config: DungeonConfig
var _pity_rules: PityRulesConfig
var _goblin_spill_table: LootTableDef
var _orbs: ExpOrbField = ExpOrbField.new()
var _drops: ItemDropField = ItemDropField.new()
var _orbs_view: ExpOrbsView
var _drops_view: ItemDropsView
var _magnets: DungeonMagnets
var _bonus_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dungeon_loot: DungeonLootConfig = null
var _tier: int = 1
var _loot_multiplier: float = 1.0
var _chance_bonus_points: float = 0.0
var _pity: PityState


## Die Felder, Ansichten und eigenen Zufälle eines Laufs, gesät aus `run_seed`.
static func create(
	content: DungeonContent,
	game_content: GameContent,
	orbs_view: ExpOrbsView,
	drops_view: ItemDropsView,
	magnets: DungeonMagnets,
	numbers: DungeonDamageNumbers,
	run_seed: int
) -> DungeonRunLoot:
	var loot := DungeonRunLoot.new()
	var config := content.dungeon_config
	loot._config = config
	loot._pity_rules = content.pity_rules
	loot._goblin_spill_table = content.treasure_goblin.spill_table
	loot._pity = PityState.create(content.pity_rules)
	loot._orbs_view = orbs_view
	loot._drops_view = drops_view
	loot._magnets = magnets
	loot._bonus_rng.seed = run_seed + BONUS_SEED_OFFSET
	magnets.setup(
		config.magnet,
		config.world_size,
		run_seed + MAGNET_SEED_OFFSET,
		loot._orbs,
		loot._drops,
		numbers
	)
	orbs_view.config = config.exp_orb
	drops_view.config = config.item_drop
	drops_view.game_content = game_content
	return loot


## Stellt die Beute auf den Lauf ein: Dungeon (seine Zusatzbeute und der Stufen-Zuschlag der
## Gegner-Drops), Stufe, Mengen-Faktor der Modifikatoren und der gespeicherte Pech-Ausgleich.
func set_run(
	dungeon: DungeonDef,
	tier: int,
	modifiers: ActiveModifiers,
	saved_pity_misses: Dictionary[String, int]
) -> void:
	_dungeon_loot = dungeon.loot
	_tier = tier
	_loot_multiplier = modifiers.get_loot_multiplier()
	_chance_bonus_points = dungeon.get_drop_chance_bonus_points(tier)
	_pity = PityState.create(_pity_rules, saved_pity_misses)


## Jeder Tote lässt einen EXP-Orb (seine `xp_reward`) und seine ausgewürfelten Drops fallen
## (`EnemyDrops`, zwei Würfe je Eintrag), alles mit dem Zufall des Laufs; ein Elite dazu den
## Elite-Zusatz, der Schatz-Goblin seinen Jackpot. Dazu die Beute-Spritzer des Goblins aus diesem
## Schritt (`HordeStep.spills`).
func drop_from(step: HordeStep, rng: RandomNumberGenerator) -> void:
	for death in step.deaths:
		_orbs.spawn(death.position, death.enemy_def.xp_reward, _config.exp_orb, rng)
		for rolled_drop in EnemyDrops.roll(
			death.enemy_def.drops, rng, _loot_multiplier, _chance_bonus_points
		):
			_drops.spawn(death.position, rolled_drop, _config.item_drop, rng)
		if death.is_elite:
			_drop_table(_get_elite_bonus_table(), death.position)
		if death.enemy_def is TreasureGoblinDef:
			_drop_table(_get_goblin_jackpot_table(), death.position)
	for spill_position in step.spills:
		_drop_table(_goblin_spill_table, spill_position)


## Der Pech-Ausgleich dieses Laufs (am Ende gebucht: `PityState.get_persistent_misses`).
func get_pity() -> PityState:
	return _pity


func _get_elite_bonus_table() -> LootTableDef:
	return _dungeon_loot.elite_bonus_table if _dungeon_loot != null else null


func _get_goblin_jackpot_table() -> LootTableDef:
	return _dungeon_loot.treasure_goblin_table if _dungeon_loot != null else null


## Eine Beute-Tabelle (Stufen und Pech-Ausgleich in `LootRoller`), fällt wie ein Drop ins Feld;
## ohne Tabelle nichts.
func _drop_table(table: LootTableDef, drop_position: Vector2) -> void:
	if table == null:
		return
	for rolled_drop in LootRoller.roll(table, _tier, _loot_multiplier, _pity, _bonus_rng):
		_drops.spawn(drop_position, rolled_drop, _config.item_drop, _bonus_rng)


## Erst die Magnete (ziehen Beute an), dann Orbs und Items, die die Figur erreicht haben: Items in
## die Beute des Laufs (gebucht erst am Ende). Gibt die eingesammelte EXP zurück.
func collect(
	delta_ms: float,
	elapsed_s: float,
	player_position: Vector2,
	pickup_radius_factor: float,
	run: DungeonRun
) -> int:
	_magnets.advance(delta_ms, elapsed_s, player_position, pickup_radius_factor)
	var collected_xp := _orbs.advance(
		delta_ms, player_position, _config.exp_orb, pickup_radius_factor
	)
	for collected_drop in _drops.advance(delta_ms, player_position, _config.item_drop):
		run.collect_loot(collected_drop.item_id, collected_drop.quantity)
	return collected_xp


## Die Ansichten folgen dem Stand der Felder.
func sync_views(player_position: Vector2) -> void:
	_orbs_view.sync(_orbs, player_position)
	_drops_view.sync(_drops, player_position)


func get_exp_orbs() -> ExpOrbField:
	return _orbs


func get_item_drops() -> ItemDropField:
	return _drops
