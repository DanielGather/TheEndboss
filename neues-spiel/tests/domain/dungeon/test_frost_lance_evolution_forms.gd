extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4 und 15, Etappe B2): Die Entwicklungen der Frostlanze
# mit jeder ihrer drei Formen (Eisspeer-Fächer, Gletscher, Frostkern). Träger-Würfe (Eisspiegel,
# Eisregen) und gesammelte Würfe (Kältestau) tragen die volle Gestalt der Talente; die Obergrenzen
# der Formen gelten weiter (höchstens 3 Eiswände, höchstens 15 Lanzen je Wurf). Gerüst wie in
# test_frost_lance_forms.gd.

const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const FIREBALL_PATH: String = "res://src/config/fireball_config.tres"
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const ATTACK_DAMAGE: float = 10.0
const MUZZLE: Vector2 = Vector2(100.0, 1000.0)

var _lance: FrostLanceConfig
var _fireball: FireballConfig
var _horde: EnemyHorde
var _rng: RandomNumberGenerator
var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_lance = load(LANCE_PATH) as FrostLanceConfig
	_fireball = load(FIREBALL_PATH) as FireballConfig
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func before_each() -> void:
	_horde = EnemyHorde.new()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _character() -> AbilityCharacterStats:
	return AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)


## Geschosse der Frostlanze mit ihrem Start-Zauber.
func _shots() -> DungeonFireballShots:
	var shots := DungeonFireballShots.create(_fireball)
	FrostLanceStartSpell.create(shots, _lance)
	return shots


func _spawn(position: Vector2) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 10000.0
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


## Geschosse und Start-Zauber der Frostlanze.
func _spell(shots: DungeonFireballShots) -> FrostLanceStartSpell:
	return FrostLanceStartSpell.create(shots, _lance)


func _fan(count: int = 3, max_lances: int = 15) -> LanceFanEffect:
	var fan := LanceFanEffect.new()
	fan.lance_count = count
	fan.damage_percent = 45.0
	fan.delay_ms = 100.0
	fan.max_lances = max_lances
	return fan


func _glacier() -> GlacierEffect:
	return GlacierEffect.new()


func _core() -> FrostCoreEffect:
	var core := FrostCoreEffect.new()
	core.radius_px = 110.0
	return core


## Ein Wurf mit `count` Geschossen (wie Mehrfachprojektile).
func _with_projectiles(stats: EffectiveAbilityStats, count: int) -> EffectiveAbilityStats:
	var plans: Array[AbilityProjectilePlan] = []
	for index in count:
		plans.append(AbilityProjectilePlan.create(index * 5.0, 1.0, 0.0, false))
	stats.projectiles = plans
	return stats


func _forms() -> Array[AbilityUpgradeEffect]:
	return [_fan(), _glacier(), _core()] as Array[AbilityUpgradeEffect]


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


## Die Werte eines Wurfs mit Form und Entwicklung, wie der Start-Zauber sie anpasst.
func _evolved_stats(
	shots: DungeonFireballShots, form: AbilityUpgradeEffect, evolution_id: String
) -> EffectiveAbilityStats:
	var stats := AbilityStats.compute(
		_lance,
		_character(),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect],
		null,
		[form] as Array[AbilityUpgradeEffect]
	)
	return _spell(shots).adapt(stats, 1.0)


## Ein eigener Wurf nach rechts und, was die Träger dabei werfen; die Träger-Würfe fliegen mit den
## Geschossen der Lanze (wie im Spellcaster).
func _throw_with_carriers(
	shots: DungeonFireballShots, stats: EffectiveAbilityStats, enemies: Array[TargetCandidate]
) -> Array[FireballFlight]:
	shots.launch_shot(stats, 0.0, MUZZLE, _rng)
	var carriers := FireballCarriers.new()
	var flights := carriers.on_throw(stats, MUZZLE, enemies, _rng, Rect2(), enemies[0])
	shots.launch_volley(flights)
	return flights


func test_carrier_lances_carry_the_full_form_of_every_lance_form() -> void:
	for form in _forms():
		for evolution_id: String in ["lance_ice_mirror", "lance_blizzard"]:
			var shots := _shots()
			var stats := _evolved_stats(shots, form, evolution_id)
			var enemy := _spawn(MUZZLE + Vector2(300.0, 0.0))
			var enemies: Array[TargetCandidate] = _horde.get_targets()

			var flights := _throw_with_carriers(shots, stats, enemies)

			var label := "%s %s" % [form.get_script().get_global_name(), evolution_id]
			assert_false(flights.is_empty(), label)
			var own := shots.get_flights()[0]
			for flight in flights:
				assert_not_null(flight.lance, label)
				assert_eq(flight.lance.talents, own.lance.talents, label)
				assert_eq(flight.lance.talents.form, stats.lance_talents.form, label)
			enemy.hp = 0.0


func test_stored_lances_fly_as_own_throws_with_the_full_form() -> void:
	for form in _forms():
		var shots := _shots()
		var stats := _evolved_stats(shots, form, "lance_cold_store")
		var store := stats.spell_evolution
		var stored_stats := stats.with_damage_factor(store.get_damage_factor())

		shots.launch_shot(stored_stats, 0.0, MUZZLE, _rng)

		var flights := shots.get_flights()
		assert_false(flights.is_empty())
		for flight in flights:
			assert_not_null(flight.lance)
			assert_eq(flight.lance.talents.form, stats.lance_talents.form)


func test_cold_store_with_glacier_keeps_at_most_three_walls() -> void:
	var glacier := _glacier()
	var shots := _shots()
	var stats := _evolved_stats(shots, glacier, "lance_lance_wall")
	var stored_stats := stats.with_damage_factor(stats.spell_evolution.get_damage_factor())
	for index in stats.spell_evolution.count:
		shots.launch_shot(stored_stats, index * 0.2 - 1.0, MUZZLE, _rng)
		var lance := shots.get_flights()[shots.get_flights().size() - 1]
		shots.lance_ground.add_wall(lance, MUZZLE + Vector2(200.0 + index * 80.0, 0.0))

	assert_eq(shots.lance_ground.get_walls().size(), glacier.max_walls, "die älteste schmilzt")


func test_every_carrier_throw_keeps_the_fan_limit_of_fifteen_lances() -> void:
	var fan := _fan(5, 15)
	var shots := _shots()
	var stats := _with_projectiles(_evolved_stats(shots, fan, "lance_mirror_hall"), 4)
	stats.projectiles = FrostLanceForms.fan_plans(stats.projectiles, stats.lance_talents)
	_spawn(MUZZLE + Vector2(300.0, 0.0))
	var enemies: Array[TargetCandidate] = _horde.get_targets()

	var flights := FireballCarriers.new().on_throw(
		stats, MUZZLE, enemies, _rng, Rect2(), enemies[0]
	)

	var mirror := stats.spell_evolution
	assert_eq(stats.projectiles.size(), 15, "der eigene Wurf hat höchstens 15 Lanzen")
	assert_eq(flights.size(), mirror.count * 15, "jeder Spiegel-Wurf auch")
