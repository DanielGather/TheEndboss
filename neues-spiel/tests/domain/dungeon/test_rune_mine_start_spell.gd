extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.4, Etappe 4): die Runenmine als Start-Zauber im
# Dungeon. Sie legt im Takt eine Mine an die Figur, solange es Gegner gibt (gleich wie weit weg);
# die Mine wird scharf, explodiert bei Berührung und trifft jeden Gegner im Umkreis mit dem beim
# Legen gewürfelten Schaden. Höchstzahl, Kettenzündung und Flächen-Runen. Werte aus der echten
# Config nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const CATALOG_PATH: String = "res://src/config/runes/rune_catalog.tres"
## Angriffsschaden und Basiswert: eine Explosion macht `base_damage_factor` mal 10.
const ATTACK_DAMAGE: float = 10.0

var _config: RuneMineConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as RuneMineConfig


func _stats(
	crit_chance: float = 0.0, area_of_effect: float = 0.0, effects: Array[AbilityUpgradeEffect] = []
) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(
		ATTACK_DAMAGE, crit_chance, 2.0, 0.0, 0.0, ATTACK_DAMAGE
	)
	character.area_of_effect = area_of_effect
	return AbilityStats.compute(_config, character, effects)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return rng


func _lay(
	spell: RuneMineStartSpell,
	at: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats = _stats()
) -> Array[AbilityHit]:
	return spell.strike(stats, at, "", enemies, _rng())


func _chain_fuse(radius: float, bonus_percent: float) -> Array[AbilityUpgradeEffect]:
	var chain := ChainFuseEffect.new()
	chain.radius_px = radius
	chain.bonus_percent = bonus_percent
	return [chain] as Array[AbilityUpgradeEffect]


func test_it_is_the_rune_mine() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)
	var abilities := DungeonAbilitiesConfig.new()
	abilities.rune_mine = _config

	assert_eq(spell.get_ability_id(), DungeonAbility.Id.RUNE_MINE)
	assert_eq(spell.get_source_id(), AbilityHit.SOURCE_RUNE_MINE)
	assert_same(spell.get_ability_def(abilities), _config)
	assert_true(DungeonAbility.can_be_start_spell(DungeonAbility.Id.RUNE_MINE))


func test_it_lays_on_its_cooldown_while_there_are_enemies_however_far() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)
	var far: Array[TargetCandidate] = [TargetCandidate.create("far", Vector2(5000.0, 0.0))]

	assert_null(
		spell.plan_cast(
			16.0,
			Vector2.ZERO,
			[] as Array[TargetCandidate],
			_stats(),
			DungeonConfig.NoTargetCooldown.CONTINUE
		)
	)
	var target := spell.plan_cast(
		16.0, Vector2.ZERO, far, _stats(), DungeonConfig.NoTargetCooldown.CONTINUE
	)

	assert_not_null(target)
	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), _config.base_cooldown_ms, 0.001)


func test_a_mine_lies_still_until_it_is_armed_and_touched() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("toucher", Vector2(25.0, 0.0), 10.0),
		TargetCandidate.create("near", Vector2(_config.explosion_radius_px + 5.0, 0.0), 10.0),
		TargetCandidate.create("outside", Vector2(0.0, _config.explosion_radius_px + 11.0), 10.0),
	]

	assert_true(_lay(spell, Vector2.ZERO, enemies).is_empty(), "Legen trifft nicht")
	assert_eq(spell.get_mines().size(), 1)
	assert_eq(spell.get_mines()[0].position, Vector2.ZERO)
	assert_true(spell.advance_ground(_config.arm_ms - 1.0, enemies).is_empty())

	var hits := spell.advance_ground(1.0, enemies)

	assert_eq(hits.size(), 2)
	assert_eq(hits[0].target_id, "toucher")
	assert_eq(hits[1].target_id, "near", "sein Rand ragt in den Umkreis")
	for hit in hits:
		assert_almost_eq(hit.amount, ATTACK_DAMAGE * _config.base_damage_factor, 0.0001)
		assert_eq(hit.source_ability_id, AbilityHit.SOURCE_RUNE_MINE)
		assert_eq(hit.element, Element.Kind.FIRE)
	assert_true(spell.get_mines().is_empty())
	assert_eq(spell.take_explosions().size(), 1)
	assert_true(spell.take_explosions().is_empty())


func test_the_crit_is_rolled_when_laying() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("e", Vector2(20.0, 0.0), 10.0)]
	_lay(spell, Vector2.ZERO, enemies, _stats(1.0))

	var hits := spell.advance_ground(_config.arm_ms, enemies)

	assert_true(hits[0].is_crit)
	assert_almost_eq(hits[0].amount, ATTACK_DAMAGE * _config.base_damage_factor * 2.0, 0.0001)


func test_one_more_than_the_maximum_sets_off_the_oldest() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)
	var bystander: Array[TargetCandidate] = [TargetCandidate.create("b", Vector2(0.0, 60.0), 10.0)]
	_lay(spell, Vector2.ZERO, bystander)
	for index in _config.max_mines - 1:
		assert_true(_lay(spell, Vector2(1000.0 + 300.0 * index, 0.0), bystander).is_empty())

	var hits := _lay(spell, Vector2(0.0, 3000.0), bystander)

	assert_eq(hits.size(), 1, "die älteste explodiert und trifft den Gegner neben ihr")
	assert_eq(hits[0].target_id, "b")
	assert_eq(spell.get_mines().size(), _config.max_mines)


func test_the_radius_grows_with_the_area_of_effect() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)

	assert_almost_eq(spell.get_radius(_stats(0.0, 0.2)), _config.explosion_radius_px * 1.2, 0.001)
	_lay(spell, Vector2.ZERO, [] as Array[TargetCandidate], _stats(0.0, 0.2))
	assert_almost_eq(spell.get_mines()[0].radius_px, _config.explosion_radius_px * 1.2, 0.001)


func test_a_chain_fuse_sets_off_the_neighbour_with_its_bonus() -> void:
	var spell := RuneMineStartSpell.create(_config, 0)
	var stats := _stats(0.0, 0.0, _chain_fuse(150.0, 10.0))
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("toucher", Vector2(-25.0, 0.0), 10.0),
		TargetCandidate.create("beside_second", Vector2(200.0, 0.0), 10.0),
	]
	_lay(spell, Vector2.ZERO, enemies, stats)
	_lay(spell, Vector2(140.0, 0.0), enemies, stats)

	var hits := spell.advance_ground(_config.arm_ms, enemies)

	var full := ATTACK_DAMAGE * _config.base_damage_factor
	assert_eq(hits.size(), 2)
	assert_eq(hits[0].target_id, "toucher")
	assert_almost_eq(hits[0].amount, full, 0.0001)
	assert_eq(hits[1].target_id, "beside_second")
	assert_almost_eq(hits[1].amount, full * 1.1, 0.0001, "die gezündete Mine macht 10 % mehr")
	assert_true(spell.get_mines().is_empty())


func test_lingering_leaves_burning_ground_at_the_explosion() -> void:
	var catalog := load(CATALOG_PATH) as RuneCatalog
	var effects: Array[AbilityUpgradeEffect] = [
		catalog.get_support_rune(&"lingering").get_effect(1)
	]
	var spell := RuneMineStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("e", Vector2(20.0, 0.0), 10.0)]
	_lay(spell, Vector2.ZERO, enemies, _stats(0.0, 0.0, effects))

	spell.advance_ground(_config.arm_ms, enemies)

	assert_eq(spell.get_ground().size(), 1)
	assert_eq(spell.get_ground()[0].position, Vector2.ZERO)
