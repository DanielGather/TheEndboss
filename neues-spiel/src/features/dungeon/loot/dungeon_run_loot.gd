class_name DungeonRunLoot
extends RefCounted
## Die Beute eines Dungeon-Laufs: EXP-Orbs und Item-Drops der Toten, die Magnete und die Ansichten
## dazu. Aus der Welt herausgelöst, damit die Welt Platz behält und weitere Beute (Truhen,
## Schatz-Goblin, PRD_Beute_Fortschrittskette) hier andockt statt in der Welt. Die Welt meldet die
## Toten (`drop_from`) und lässt im laufenden Lauf einsammeln (`collect`); gebucht wird weiter erst
## am Ende des Laufs. Zustand eines Laufs.

var _config: DungeonConfig
var _orbs: ExpOrbField = ExpOrbField.new()
var _drops: ItemDropField = ItemDropField.new()
var _orbs_view: ExpOrbsView
var _drops_view: ItemDropsView
var _magnets: DungeonMagnets


## `magnet_rng_seed` sät den eigenen Zufall der Magnet-Spawnpunkte.
static func create(
	config: DungeonConfig,
	game_content: GameContent,
	orbs_view: ExpOrbsView,
	drops_view: ItemDropsView,
	magnets: DungeonMagnets,
	magnet_rng_seed: int,
	numbers: DungeonDamageNumbers
) -> DungeonRunLoot:
	var loot := DungeonRunLoot.new()
	loot._config = config
	loot._orbs_view = orbs_view
	loot._drops_view = drops_view
	loot._magnets = magnets
	magnets.setup(
		config.magnet, config.world_size, magnet_rng_seed, loot._orbs, loot._drops, numbers
	)
	orbs_view.config = config.exp_orb
	drops_view.config = config.item_drop
	drops_view.game_content = game_content
	return loot


## Jeder Tote lässt einen EXP-Orb (seine `xp_reward`) und seine ausgewürfelten Drops fallen
## (`EnemyDrops`, zwei Würfe je Eintrag), alles mit dem Zufall des Laufs.
func drop_from(
	deaths: Array[EnemyDeath],
	loot_multiplier: float,
	chance_bonus_points: float,
	rng: RandomNumberGenerator
) -> void:
	for death in deaths:
		_orbs.spawn(death.position, death.enemy_def.xp_reward, _config.exp_orb, rng)
		for rolled_drop in EnemyDrops.roll(
			death.enemy_def.drops, rng, loot_multiplier, chance_bonus_points
		):
			_drops.spawn(death.position, rolled_drop, _config.item_drop, rng)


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
