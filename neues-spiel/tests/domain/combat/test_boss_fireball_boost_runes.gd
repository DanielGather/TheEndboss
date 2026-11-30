extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 5.6, Etappe 3): Jede Unterstützungs-Rune wirkt auch in der
# Boss-Arena (`BossFireballBoost` versteht ihre Effekte samt Preis). Erwartet aus PRD 5.4.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


## Was vom Schaden bleibt, wenn diese Rune auf dieser Stufe ihren Schadens-Preis nimmt; der Preis
## kommt aus der Config (Etappe 9 hat ihn in der Simulation eingestellt).
func _after_price(rune_id: StringName, level: int) -> float:
	return 1.0 - _content.runes.get_support_rune(rune_id).get_damage_cost_percent(level) / 100.0


func _boost(rune_id: StringName, level: int) -> BossFireballBoost:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(rune_id, level)}
	var staff := _content.get_item("novice_staff") as StaffItemDef
	var loadout := (
		StaffLoadout.build(
			staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
		)
		as StaffLoadout
	)
	return BossFireballBoost.from_effects(
		loadout.effects, _content.dungeon.dungeon_config.upgrade_limits
	)


func test_multi_projectile_shoots_a_fan_with_less_damage() -> void:
	var boost := _boost(&"multi_projectile", 1)

	assert_eq(boost.projectile_plans.size(), 3)
	assert_almost_eq(boost.damage_factor, _after_price(&"multi_projectile", 1), 0.000001)
	assert_lt(boost.damage_factor, 1.0)


func test_pierce_goes_through_targets() -> void:
	assert_eq(_boost(&"pierce", 3).pierce_hits, 3)


func test_fire_ring_shoots_in_all_eight_directions_with_less_damage() -> void:
	var boost := _boost(&"fire_ring", 3)

	assert_eq(boost.projectile_plans.size(), 8)
	assert_almost_eq(boost.damage_factor, _after_price(&"fire_ring", 3), 0.000001)
	assert_lt(boost.damage_factor, 1.0)


func test_burst_explodes_on_impact() -> void:
	var boost := _boost(&"burst", 1)

	assert_almost_eq(boost.explosion_radius, 60.0, 0.000001)
	assert_almost_eq(boost.explosion_damage_multiplier, 0.5, 0.000001)


func test_swift_projectiles_fly_faster_and_hit_harder() -> void:
	var boost := _boost(&"swift_projectiles", 2)

	assert_almost_eq(boost.speed_factor, 1.45, 0.000001)
	assert_almost_eq(boost.damage_factor, 1.14, 0.000001)


func test_heavy_ember_hits_harder_and_reloads_longer() -> void:
	var boost := _boost(&"heavy_ember", 2)

	assert_almost_eq(boost.damage_factor, 1.45, 0.000001)
	assert_almost_eq(boost.cooldown_multiplier, 1.2, 0.000001)


func test_rapid_fire_reloads_faster_and_hits_weaker() -> void:
	var boost := _boost(&"rapid_fire", 3)

	assert_almost_eq(boost.cooldown_multiplier, 0.6, 0.000001)
	assert_almost_eq(boost.damage_factor, _after_price(&"rapid_fire", 3), 0.000001)
	assert_lt(boost.damage_factor, 1.0)


func test_the_prices_never_push_the_damage_below_the_limit() -> void:
	var penalties: Array[AbilityUpgradeEffect] = []
	for penalty_index in 3:
		var penalty := DamageBonusEffect.new()
		penalty.percent = -45.0
		penalties.append(penalty)
	var limits := _content.dungeon.dungeon_config.upgrade_limits

	var boost := BossFireballBoost.from_effects(penalties, limits)

	assert_almost_eq(boost.damage_factor, limits.min_damage_factor, 0.000001)
