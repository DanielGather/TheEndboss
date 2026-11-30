extends GutTest

# Neu (Wunsch von Daniel, 30.11.2026), ohne TS-Vorlage: die Stabeigenschaft Seelenernte des
# Hirtenstabs. Jeder Kill im Dungeon gibt für 4 Sekunden +2 % Schaden, bis zu 10-mal gestapelt;
# jeder Stapel läuft für sich ab. Im Boss-Kampf zählt stattdessen jeder Treffer der Fertigkeit.
# Feuerball der Tests: Schaden 10.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"

var _content: GameContent
var _fireball_config: FireballConfig
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = SaveFixture.load_content()
	_fireball_config = load(FIREBALL_CONFIG_PATH) as FireballConfig


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _trait() -> StaffTraitSoulHarvest:
	return (_content.get_item("soul_shepherd_staff") as StaffItemDef).staff_trait


func _loadout(staff_id: String = "soul_shepherd_staff") -> StaffLoadout:
	return (
		StaffLoadout.build(
			_content.get_item(staff_id) as StaffItemDef,
			ItemQuality.Tier.NORMAL,
			StaffRuneSet.create(&"fireball", {}),
			_content
		)
		as StaffLoadout
	)


func _stats(loadout: StaffLoadout) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		loadout.effects
	)


func _enemies(ids: Array[String]) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for enemy_id in ids:
		enemies.append(TargetCandidate.create(enemy_id, Vector2(5000.0, 5000.0), 10.0))
	return enemies


## Der Schaden des nächsten Schusses (ohne Krit: der Wurf des ersten Feuerballs).
func _shot_damage(shots: DungeonFireballShots, stats: EffectiveAbilityStats) -> float:
	var flights := shots.launch_shot(stats, 0.0, Vector2.ZERO, _rng)
	var roll := flights[0].damage_roll
	return roll.damage / (stats.crit_damage if roll.is_crit else 1.0)


func test_the_shepherd_staff_has_the_trait_with_its_numbers() -> void:
	var harvest := _trait()

	assert_not_null(harvest)
	assert_eq(harvest.validate(), [] as Array[String])
	assert_eq(
		harvest.describe(),
		(
			"Jeder Kill gibt für 4 Sekunden +2 % Schaden, bis zu 10-mal gestapelt."
			+ " Im Boss-Kampf zählt stattdessen jeder Treffer."
		)
	)
	assert_same(_stats(_loadout()).talents.soul_harvest, harvest)
	assert_null(_stats(_loadout("novice_staff")).talents.soul_harvest)


func test_stacks_give_damage_expire_one_by_one_and_stop_at_the_cap() -> void:
	var stacks := SoulHarvestStacks.create(_trait())

	stacks.add(3)
	assert_almost_eq(stacks.get_damage_factor(), 1.06, 0.000001)
	stacks.advance(3000.0)
	stacks.add()
	stacks.advance(1500.0)
	assert_eq(stacks.get_count(), 1, "die drei ersten sind nach 4 s weg")
	stacks.add(25)
	assert_eq(stacks.get_count(), 10)
	assert_almost_eq(stacks.get_damage_factor(), 1.2, 0.000001)
	stacks.advance(4000.0)
	assert_almost_eq(stacks.get_damage_factor(), 1.0, 0.000001)


func test_without_the_trait_there_are_never_stacks() -> void:
	var stacks := SoulHarvestStacks.create(null)

	stacks.add(5)

	assert_eq(stacks.get_count(), 0)
	assert_almost_eq(stacks.get_damage_factor(), 1.0, 0.000001)


func test_in_the_dungeon_every_kill_gives_the_next_shot_more_damage() -> void:
	var shots := DungeonFireballShots.create(_fireball_config)
	var stats := _stats(_loadout())
	var plain := _shot_damage(shots, stats)

	shots.advance(16.0, _enemies(["a", "b", "c"]), ARENA)
	shots.advance(16.0, _enemies(["c"]), ARENA)

	assert_eq(shots.get_soul_harvest_count(), 2, "a und b sind gestorben")
	assert_almost_eq(_shot_damage(shots, stats), plain * 1.04, 0.0001)
	shots.advance(4000.0, _enemies(["c"]), ARENA)
	assert_eq(shots.get_soul_harvest_count(), 0, "nach 4 s abgelaufen")


func test_new_enemies_are_no_kills_and_another_staff_harvests_nothing() -> void:
	var shots := DungeonFireballShots.create(_fireball_config)
	var stats := _stats(_loadout("novice_staff"))
	_shot_damage(shots, stats)

	shots.advance(16.0, _enemies(["a"]), ARENA)
	shots.advance(16.0, _enemies(["a", "b"]), ARENA)
	assert_eq(shots.get_soul_harvest_count(), 0)
	shots.advance(16.0, _enemies([]), ARENA)

	assert_eq(shots.get_soul_harvest_count(), 0, "ohne die Eigenschaft keine Stapel")


func test_in_the_boss_fight_every_hit_gives_the_next_shot_more_damage() -> void:
	var volley := BossFireballVolley.create(_fireball_config)
	volley.boost = BossFireballBoost.from_effects(_loadout().effects)
	var combat_stats := FireballCombatStats.create(10.0, 0.0, 2.0, 0.0)
	var boss := CombatTarget.create(
		1, CircleHitbox.create(Vector2(300.0, 500.0), 40.0), CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [boss]

	var first := volley.launch(Vector2(100.0, 500.0), 0.0, combat_stats, _rng)
	for _step in 200:
		volley.advance(16.0, ARENA, targets)
		if volley.get_soul_harvest_count() > 0:
			break
	var second := volley.launch(Vector2(100.0, 500.0), 0.0, combat_stats, _rng)

	assert_almost_eq(first[0].damage_roll.damage, 10.0, 0.0001)
	assert_eq(volley.get_soul_harvest_count(), 1)
	assert_almost_eq(second[0].damage_roll.damage, 10.2, 0.0001)
