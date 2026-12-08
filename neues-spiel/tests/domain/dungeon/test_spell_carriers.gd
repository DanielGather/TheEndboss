extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4, Etappe A4): die Träger der Entwicklungen. Jeder
# Träger-Wurf hat die volle Gestalt der Talente; nur Ort, Ziel und Schaden sind anders. Je
# Talent-Form (Sonnenfeuer, Splitterglut, Glutsamen; Wanderfunke, Donnerkeil, Gewitterwand) und
# Entwicklung ein Test. Werte aus der echten Config.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const CHAIN_CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const FIREBALL_FORMS: Array[String] = ["sunfire", "shatter", "ember_seed"]
const CHAIN_FORMS: Array[String] = ["wandering_spark", "thunderbolt", "thunder_wall"]

var _abilities: DungeonAbilitiesConfig
var _chain_config: ChainLightningConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_chain_config = load(CHAIN_CONFIG_PATH) as ChainLightningConfig


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _fireball_form(form: String) -> AbilityUpgradeEffect:
	match form:
		"sunfire":
			return SunfireEffect.new()
		"shatter":
			return ShatterEffect.new()
	return _ember_seed()


## Glutsamen mit einer Pfütze (die Werte zählen hier nicht, nur die Gestalt).
static func _ember_seed() -> EmberSeedEffect:
	var seed_effect := EmberSeedEffect.new()
	seed_effect.puddle = FirePuddleParams.new()
	seed_effect.puddle.duration_ms = 2000.0
	seed_effect.puddle.radius_px = 50.0
	seed_effect.puddle.damage_percent = 20.0
	seed_effect.puddle.tick_ms = 500.0
	seed_effect.puddle.max_puddles = 2
	return seed_effect


## Die Gestalt der Feuerball-Talente: Größe, Durchschlag, Splitter, Pfützen.
static func _fireball_shape(talents: FireballTalents) -> Array:
	return [
		talents.size_multiplier,
		talents.pierces_all,
		talents.shatter != null,
		talents.ember_seed != null,
	]


func _chain_form(form: String) -> AbilityUpgradeEffect:
	match form:
		"wandering_spark":
			return WanderingSparkEffect.new()
		"thunderbolt":
			return ThunderboltEffect.new()
	return ThunderWallEffect.new()


func _fireball_stats(form: String, evolution_id: String) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect],
		null,
		[_fireball_form(form)] as Array[AbilityUpgradeEffect]
	)


func _chain_stats(form: String, evolution_id: String) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_chain_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect],
		null,
		[_chain_form(form)] as Array[AbilityUpgradeEffect]
	)


func _row(count: int, start: Vector2) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, start + Vector2(index * 50.0, 0.0)))
	return enemies


# --- Feuerball ---------------------------------------------------------------------------------


func test_fire_ring_orbs_circle_and_throw_with_half_damage_and_the_full_form() -> void:
	for form in FIREBALL_FORMS:
		var stats := _fireball_stats(form, "fireball_fire_ring")
		var ring := stats.spell_evolution
		var carriers := FireballCarriers.new()
		var enemies := _row(3, Vector2(200.0, 0.0))

		var flights := carriers.on_throw(stats, Vector2.ZERO, enemies, _rng())

		assert_eq(flights.size(), ring.count * stats.projectiles.size(), form)
		for flight in flights:
			assert_eq(flight.talents, stats.talents, form)
			assert_almost_eq(
				flight.damage_roll.damage, stats.damage_per_hit * ring.get_damage_factor(), 0.001
			)
			assert_almost_eq(flight.position.length(), ring.radius_px, 0.001, form)


func test_fire_ring_orbs_turn_over_time() -> void:
	var ring := _evolution("fireball_fire_ring")
	var carriers := FireballCarriers.new()
	var before := carriers.get_orb_positions(Vector2.ZERO, ring)

	carriers.advance(500.0, ring)

	var after := carriers.get_orb_positions(Vector2.ZERO, ring)
	assert_almost_eq(before[0].angle_to(after[0]), deg_to_rad(ring.turn_deg_per_s * 0.5), 0.001)


func test_salvo_keeps_the_full_form_on_every_shot() -> void:
	for form in FIREBALL_FORMS:
		var plain := AbilityStats.compute(
			AbilityStatsFixture.build_fireball(),
			AbilityStatsFixture.build_baseline_stats(),
			[],
			null,
			[_fireball_form(form)] as Array[AbilityUpgradeEffect]
		)

		var stats := _fireball_stats(form, "fireball_salvo")

		assert_eq(stats.volley_shots, stats.spell_evolution.count, form)
		assert_eq(_fireball_shape(stats.talents), _fireball_shape(plain.talents), form)
		assert_almost_eq(
			stats.cooldown_ms, plain.cooldown_ms / stats.spell_evolution.rate_factor, 0.001, form
		)


func test_sky_fire_falls_every_nth_throw_on_the_strongest_enemy_with_the_full_form() -> void:
	for form in FIREBALL_FORMS:
		var stats := _fireball_stats(form, "fireball_sky_fire")
		var sky := stats.spell_evolution
		var weak := TargetCandidate.create("weak", Vector2(100.0, 0.0))
		var strong := TargetCandidate.create("strong", Vector2(-100.0, 50.0))
		strong.hp = 500.0
		weak.hp = 50.0
		var enemies: Array[TargetCandidate] = [weak, strong]
		var carriers := FireballCarriers.new()

		for throw in sky.every_nth - 1:
			assert_eq(carriers.on_throw(stats, Vector2.ZERO, enemies, _rng()).size(), 0, form)
		var flights := carriers.on_throw(stats, Vector2.ZERO, enemies, _rng())

		assert_eq(flights.size(), stats.projectiles.size(), form)
		assert_eq(flights[0].talents, stats.talents, form)
		assert_eq(flights[0].position, strong.position + Vector2.UP * sky.height_px, form)


func test_fire_rain_falls_on_every_throw() -> void:
	var stats := _fireball_stats("sunfire", "fireball_fire_rain")
	var enemies := _row(1, Vector2(100.0, 0.0))
	var carriers := FireballCarriers.new()

	for throw in 3:
		assert_false(carriers.on_throw(stats, Vector2.ZERO, enemies, _rng()).is_empty())


# --- Kettenblitz -------------------------------------------------------------------------------


## Ein eigener Wurf und ein Träger-Wurf derselben Gestalt von `origin` aus: gleich viele Treffer,
## der erste mit dem Anteil des Trägers.
func _assert_carrier_strike_keeps_the_form(form: String, evolution_id: String) -> void:
	var stats := _chain_stats(form, evolution_id)
	var factor := stats.spell_evolution.get_damage_factor()
	var enemies := _row(5, Vector2(100.0, 0.0))
	var own_spell := ChainLightningStartSpell.create(_chain_config, 0)
	var carrier_spell := ChainLightningStartSpell.create(_chain_config, 0)
	carrier_spell.is_carrier_strike = true

	var own := own_spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())
	var carried := carrier_spell.strike(
		stats.with_damage_factor(factor), Vector2.ZERO, "e0", enemies, _rng()
	)

	var label := "%s × %s" % [form, evolution_id]
	assert_eq(carried.size(), own.size(), label)
	assert_almost_eq(carried[0].amount, own[0].amount * factor, 0.001, label)


func test_ball_lightning_strikes_keep_every_form() -> void:
	for form in CHAIN_FORMS:
		_assert_carrier_strike_keeps_the_form(form, "chain_ball_lightning")


func test_conductor_strikes_keep_every_form() -> void:
	for form in CHAIN_FORMS:
		_assert_carrier_strike_keeps_the_form(form, "chain_conductor")


func test_steady_discharge_keeps_every_form_and_comes_more_often() -> void:
	for form in CHAIN_FORMS:
		var plain := AbilityStats.compute(
			_chain_config,
			AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
			[],
			null,
			[_chain_form(form)] as Array[AbilityUpgradeEffect]
		)

		var stats := _chain_stats(form, "chain_steady_discharge")

		assert_eq(stats.chain_talents.form, plain.chain_talents.form, form)
		var rate := stats.spell_evolution.rate_factor
		assert_almost_eq(stats.cooldown_ms, plain.cooldown_ms / rate, 0.001, form)


func test_ball_lightning_wanders_to_the_biggest_group_and_strikes_from_there() -> void:
	var stats := _chain_stats("thunderbolt", "chain_ball_lightning")
	var ball := stats.spell_evolution
	var lonely := TargetCandidate.create("lonely", Vector2(-200.0, 0.0))
	var enemies: Array[TargetCandidate] = [lonely]
	enemies.append_array(_row(4, Vector2(300.0, 0.0)))
	var carriers := ChainCarriers.new()

	for frame in 200:
		carriers.advance(50.0, Vector2.ZERO, enemies, ball)

	var position := carriers.get_ball_positions()[0]
	assert_gt(position.x, 250.0)
	var strikes := carriers.on_throw(stats, enemies)
	assert_eq(strikes.size(), ball.count)
	assert_eq(strikes[0].origin, position)
	assert_almost_eq(strikes[0].damage_factor, ball.get_damage_factor(), 0.001)


func test_plasma_balls_bring_three_balls() -> void:
	var plasma := _evolution("chain_plasma_balls")
	var carriers := ChainCarriers.new()

	carriers.advance(16.0, Vector2.ZERO, _row(3, Vector2(100.0, 0.0)), plasma)

	assert_eq(carriers.get_ball_positions().size(), plasma.count)


func test_thunderstorm_starts_each_throw_at_another_target() -> void:
	var stats := _chain_stats("wandering_spark", "chain_thunderstorm")
	var enemies := _row(3, Vector2(100.0, 0.0))
	var carriers := ChainCarriers.new()
	var starts: Array[String] = []

	for throw in 3:
		starts.append(carriers.choose_start_target(enemies[0], Vector2.ZERO, enemies, stats).id)

	assert_eq(starts, ["e0", "e1", "e2"] as Array[String])


func test_branch_finds_the_next_targets_besides_the_planned_one() -> void:
	var stats := _chain_stats("thunderbolt", "chain_ball_lightning")
	stats.chain_shape.extra_start_targets = 2
	var enemies := _row(4, Vector2(100.0, 0.0))

	var extra := ChainCarriers.find_extra_start_targets(enemies[0], Vector2.ZERO, enemies, stats)

	assert_eq(extra.map(func(enemy: TargetCandidate) -> String: return enemy.id), ["e1", "e2"])


func _death(enemy_id: String, position: Vector2) -> EnemyDeath:
	var death := EnemyDeath.create(position, EnemyFixture.build_melee())
	death.enemy_id = enemy_id
	return death


func test_conductor_strikes_from_enemies_that_die_soon_after_the_hit() -> void:
	var stats := _chain_stats("thunderbolt", "chain_conductor")
	var conductor := stats.spell_evolution
	var enemies := _row(3, Vector2(100.0, 0.0))
	var carriers := ChainCarriers.new()
	carriers.note_struck(["e0"] as Array[String], conductor, false)

	var strikes := carriers.on_deaths(
		[_death("e0", enemies[0].position)] as Array[EnemyDeath], enemies, stats
	)

	assert_eq(strikes.size(), 1)
	assert_eq(strikes[0].target_id, "e1")
	assert_true(strikes[0].is_conductor)
	carriers.note_struck(["e1"] as Array[String], conductor, false)
	carriers.advance(conductor.window_ms + 1.0, Vector2.ZERO, enemies, conductor)
	var late := carriers.on_deaths(
		[_death("e1", enemies[1].position)] as Array[EnemyDeath], enemies, stats
	)
	assert_eq(late.size(), 0)


func test_conductor_stops_at_its_limit_per_second() -> void:
	var stats := _chain_stats("thunderbolt", "chain_conductor")
	var conductor := stats.spell_evolution
	var enemies := _row(conductor.max_per_second + 3, Vector2(100.0, 0.0))
	var carriers := ChainCarriers.new()
	var deaths: Array[EnemyDeath] = []
	for enemy in enemies:
		carriers.note_struck([enemy.id] as Array[String], conductor, false)
		deaths.append(_death(enemy.id, enemy.position))

	var strikes := carriers.on_deaths(deaths, enemies, stats)

	assert_eq(strikes.size(), conductor.max_per_second)


func test_only_the_cascade_lets_conductor_hits_start_new_conductors() -> void:
	var enemies := _row(3, Vector2(100.0, 0.0))
	for evolution_id: String in ["chain_conductor", "chain_cascade"]:
		var stats := _chain_stats("thunderbolt", evolution_id)
		var carriers := ChainCarriers.new()
		carriers.note_struck(["e0"] as Array[String], stats.spell_evolution, true)

		var strikes := carriers.on_deaths(
			[_death("e0", enemies[0].position)] as Array[EnemyDeath], enemies, stats
		)

		assert_eq(strikes.size(), 1 if stats.spell_evolution.cascades else 0, evolution_id)


func test_carrier_strikes_leave_the_static_charge_to_the_own_throw() -> void:
	var stats := _chain_stats("thunderbolt", "chain_ball_lightning")
	var static_charge := StaticChargeEffect.new()
	var charged := AbilityStats.compute(
		_chain_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[_evolution("chain_ball_lightning")] as Array[AbilityUpgradeEffect],
		null,
		[ThunderboltEffect.new(), static_charge] as Array[AbilityUpgradeEffect]
	)
	var enemies := _row(3, Vector2(100.0, 0.0))
	var spell := ChainLightningStartSpell.create(_chain_config, 0)
	spell.note_figure_position(Vector2.ZERO)
	spell.note_figure_position(Vector2(5000.0, 0.0))
	var fresh := ChainLightningStartSpell.create(_chain_config, 0)
	var uncharged := fresh.strike(charged, Vector2.ZERO, "e0", enemies, _rng())

	spell.is_carrier_strike = true
	var carried := spell.strike(charged, Vector2.ZERO, "e0", enemies, _rng())
	spell.is_carrier_strike = false
	var own := spell.strike(charged, Vector2.ZERO, "e0", enemies, _rng())

	assert_almost_eq(carried[0].amount, uncharged[0].amount, 0.001)
	assert_gt(own[0].amount, uncharged[0].amount)
	assert_not_null(stats)


# --- Grenzen der Feuerball-Träger ---------------------------------------------------------------


func test_sky_fire_never_starts_above_the_arena() -> void:
	var stats := _fireball_stats("sunfire", "fireball_fire_rain")
	var near_top := TargetCandidate.create("top", Vector2(200.0, 50.0))
	var world := Rect2(0.0, 0.0, 800.0, 600.0)

	var flights := FireballCarriers.new().on_throw(
		stats, Vector2(200.0, 300.0), [near_top] as Array[TargetCandidate], _rng(), world
	)

	assert_eq(flights[0].position, Vector2(200.0, 0.0))


func test_missed_carrier_flights_are_no_misses_of_the_own_throw() -> void:
	var stats := _fireball_stats("shatter", "fireball_fire_ring")
	var far := TargetCandidate.create("far", Vector2(300.0, 0.0))
	var flights := FireballCarriers.new().on_throw(
		stats, Vector2(200.0, 150.0), [far] as Array[TargetCandidate], _rng()
	)
	var shots := DungeonFireballShots.create(
		load("res://src/config/fireball_config.tres") as FireballConfig
	)
	shots.launch_volley(flights)

	for step in 2000:
		if shots.get_flights().is_empty():
			break
		shots.advance(16.0, [] as Array[TargetCandidate], Vector2(400.0, 300.0), Vector2.ZERO)

	assert_true(shots.get_flights().is_empty())
	assert_true(flights.all(func(flight: FireballFlight) -> bool: return flight.is_carrier))
	assert_eq(shots.take_miss_count(), 0)
