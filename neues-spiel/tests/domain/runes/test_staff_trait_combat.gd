extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 4.4, Etappe 3b): die beiden Stabeigenschaften mit Kampfcode, im
# Dungeon und in der Boss-Arena. Salve (Eisenstab): 3 Schüsse im Abstand von 120 ms, danach lädt
# der Stab für die ganze Salve; jeder Schuss +15 % Schaden. Brennglas (Stab des Hexers):
# zusätzliche Geschosse fliegen nicht im Fächer oder Ring, sondern nacheinander (alle 80 ms) in
# dieselbe Richtung wie das erste. Feuerball der Tests: Schaden 10, Abklingzeit 500 ms.

const STEP_MS: float = 10.0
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


func _loadout(staff_id: String, runes: Array) -> StaffLoadout:
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var staff := _content.get_item(staff_id) as StaffItemDef
	return (
		StaffLoadout.build(
			staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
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


## Die Zeitpunkte (ms) der Schüsse in 30 Sekunden mit einem Ziel in Reichweite.
func _shot_times(stats: EffectiveAbilityStats) -> Array[float]:
	var auto_cast := FireballAutoCast.new()
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("enemy", Vector2(100.0, 0.0), 10.0)
	]
	var times: Array[float] = []
	var elapsed_ms := 0.0
	while elapsed_ms < 30000.0:
		var target := auto_cast.advance(
			STEP_MS, Vector2.ZERO, enemies, stats, DungeonConfig.NoTargetCooldown.CONTINUE
		)
		if target != null:
			times.append(elapsed_ms)
		elapsed_ms += STEP_MS
	return times


# Salve


func test_the_volley_staff_carries_its_rhythm_and_damage_into_the_skill() -> void:
	var stats := _stats(_loadout("iron_staff_volley", []))

	assert_eq(stats.volley_shots, 3)
	assert_almost_eq(stats.volley_interval_ms, 120.0, 0.000001)
	assert_almost_eq(stats.damage_per_hit, 11.5, 0.000001, "10 × 1,15")
	assert_almost_eq(stats.cooldown_ms, 500.0, 0.000001)


func test_other_staffs_shoot_in_an_even_rhythm() -> void:
	var stats := _stats(_loadout("novice_staff", []))

	assert_eq(stats.volley_shots, 1)
	assert_almost_eq(stats.damage_per_hit, 10.0, 0.000001)


func test_the_volley_shoots_as_often_as_an_even_rhythm_over_thirty_seconds() -> void:
	var even := _shot_times(_stats(_loadout("novice_staff", [])))
	var volley := _shot_times(_stats(_loadout("iron_staff_volley", [])))

	# 30 s bei 500 ms: 60 Schüsse, mit und ohne Salve. Der Schaden je Schuss ist mit der Salve
	# um 15 % höher, der Schaden pro Sekunde also auch.
	assert_eq(even.size(), 60)
	assert_eq(volley.size(), even.size())
	assert_almost_eq(volley[1] - volley[0], 120.0, STEP_MS)
	assert_almost_eq(volley[2] - volley[1], 120.0, STEP_MS)
	assert_almost_eq(volley[3] - volley[2], 1260.0, STEP_MS)


func test_the_volley_keeps_its_rhythm_with_the_price_of_a_rune() -> void:
	# Schwere Glut 1: +15 % Abklingzeit, also 575 ms Basis; die Salve lädt 3 × 575 − 240 = 1485.
	var times := _shot_times(_stats(_loadout("iron_staff_volley", [["heavy_ember", 1]])))

	assert_almost_eq(times[3] - times[2], 1485.0, STEP_MS)


func test_the_volley_sets_the_rhythm_in_the_boss_arena() -> void:
	var config := _fireball_config
	var volley := BossFireballVolley.create(config)
	volley.boost = BossFireballBoost.from_effects(
		_loadout("iron_staff_volley", []).effects, _content.dungeon.dungeon_config.upgrade_limits
	)
	var base_ms := config.base_cooldown_s * 1000.0
	var cooldowns: Array[float] = []
	for shot_index in 3:
		volley.start_cooldown(0.0)
		cooldowns.append(volley.get_cooldown().get_remaining_ms())

	assert_almost_eq(volley.boost.damage_factor, 1.15, 0.000001)
	assert_almost_eq(cooldowns[0], 120.0, 0.0001)
	assert_almost_eq(cooldowns[1], 120.0, 0.0001)
	assert_almost_eq(cooldowns[2], 3.0 * base_ms - 240.0, 0.0001)


# Brennglas


func test_the_burning_glass_lines_additional_projectiles_up_behind_the_first() -> void:
	# Mehrfachprojektile 1: +2 Geschosse, sonst bei ±30°; mit dem Brennglas bei 0° nach 80 und
	# 160 ms. Der Preis der Rune bleibt.
	var stats := _stats(_loadout("warlock_staff", [["multi_projectile", 1]]))

	var angles: Array[float] = []
	var delays: Array[float] = []
	for plan in stats.projectiles:
		angles.append(plan.angle_offset_deg)
		delays.append(plan.delay_ms)
	assert_eq(angles, [0.0, 0.0, 0.0] as Array[float])
	assert_eq(delays, [0.0, 80.0, 160.0] as Array[float])
	var price := _content.runes.get_support_rune(&"multi_projectile").get_damage_cost_percent(1)
	assert_almost_eq(stats.damage_per_hit, 10.0 * (1.0 - price / 100.0), 0.000001)


func test_a_bundled_extra_projectile_deals_its_share_of_the_damage() -> void:
	# Etappe 9: Weil jedes gebündelte Geschoss dasselbe Ziel trifft, macht jedes zusätzliche nur den
	# Anteil der Eigenschaft; das erste bleibt voll.
	var focus := (_content.get_item("warlock_staff") as StaffItemDef).staff_trait
	var share := (focus as StaffTraitFocusedProjectiles).extra_damage_percent / 100.0
	var stats := _stats(_loadout("warlock_staff", [["multi_projectile", 1]]))
	var plain := _stats(_loadout("novice_staff", [["multi_projectile", 1]]))

	assert_lt(share, 1.0)
	assert_eq(stats.projectiles[0].damage_multiplier, 1.0)
	for plan_index in range(1, stats.projectiles.size()):
		assert_almost_eq(
			stats.projectiles[plan_index].damage_multiplier,
			plain.projectiles[plan_index].damage_multiplier * share,
			0.000001
		)


func test_the_burning_glass_also_bundles_the_ring() -> void:
	var stats := _stats(_loadout("warlock_staff", [["fire_ring", 2], ["multi_projectile", 1]]))

	assert_eq(stats.projectiles.size(), 7)
	for plan_index in stats.projectiles.size():
		assert_eq(stats.projectiles[plan_index].angle_offset_deg, 0.0)
		assert_almost_eq(stats.projectiles[plan_index].delay_ms, 80.0 * plan_index, 0.000001)


func test_without_the_burning_glass_the_projectiles_spread_at_once() -> void:
	var stats := _stats(_loadout("novice_staff", [["multi_projectile", 1]]))

	for plan in stats.projectiles:
		assert_eq(plan.delay_ms, 0.0)
	assert_eq(stats.projectiles[1].angle_offset_deg, -30.0)


func test_in_the_dungeon_the_bundled_projectiles_start_one_after_another() -> void:
	var stats := _stats(_loadout("warlock_staff", [["multi_projectile", 1]]))
	var shots := DungeonFireballShots.create(_fireball_config)
	var no_enemies: Array[TargetCandidate] = []
	var world := Vector2(4000.0, 4000.0)
	var muzzle := Vector2(2000.0, 2000.0)

	var first := shots.launch_shot(stats, 0.0, muzzle, _rng)
	var after_79_ms := shots.advance(79.0, no_enemies, world, muzzle)
	var after_80_ms := shots.advance(1.0, no_enemies, world, muzzle)
	var after_160_ms := shots.advance(80.0, no_enemies, world, muzzle)

	assert_eq(first.size(), 1, "sofort fliegt nur das erste")
	assert_eq(after_79_ms.launched_flights.size(), 0)
	assert_eq(after_80_ms.launched_flights.size(), 1)
	assert_eq(after_160_ms.launched_flights.size(), 1)
	assert_eq(shots.get_flights().size(), 3)
	for flight in shots.get_flights():
		assert_almost_eq(flight.velocity.angle(), 0.0, 0.000001, "dieselbe Richtung")
		assert_almost_eq(flight.position.y, muzzle.y, 0.0001, "dieselbe Bahn")


func test_in_the_arena_the_bundled_projectiles_fly_the_same_way_and_hit_the_same_target() -> void:
	var volley := BossFireballVolley.create(_fireball_config)
	volley.boost = BossFireballBoost.from_effects(
		_loadout("warlock_staff", [["multi_projectile", 1]]).effects,
		_content.dungeon.dungeon_config.upgrade_limits
	)
	var boss := CombatTarget.create(
		1, CircleHitbox.create(Vector2(900.0, 400.0), 20.0), CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [boss]

	var launched := volley.launch(
		Vector2(300.0, 400.0), 0.0, FireballCombatStats.create(10.0, 0.0, 2.0, 0.0), _rng
	)
	var hits := 0
	var misses := 0
	for frame in 400:
		var step := volley.advance(16.0, ARENA, targets)
		for event in step.events:
			if event.kind == BossFireballVolleyStep.Kind.HIT:
				hits += 1
			if event.kind == BossFireballVolleyStep.Kind.MISS:
				misses += 1

	assert_eq(launched.size(), 1, "sofort fliegt nur das erste")
	assert_eq(hits, 3, "alle drei treffen den Boss")
	assert_eq(misses, 0)
