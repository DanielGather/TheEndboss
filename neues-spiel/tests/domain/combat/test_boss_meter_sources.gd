extends GutTest

# Neu (PRD Damage-Meter, Etappe 4, Anhang A.3): Im Boss-Kampf trägt jeder Wurf die Zeile seiner
# Quelle im Damage-Meter (`DamageRoll.meter_source`): Feuerball und Frostlanze samt Kopien, die
# Zauber der Arena, Phönixfeder, die Takte (Brand unter dem Entzünder, Zersplittern als Teil des
# Treffers). Nur Statistik: Schaden und Krit bleiben gleich.

const BOSS_ID: int = 0
const STATUS_CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"
const CHAIN_CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const PULSE_CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const FRAME_MS: float = 16.0
const MAX_FRAMES: int = 200


func _source(owner_id: StringName, part_id: StringName) -> DamageMeterSource:
	return DamageMeterSource.create(owner_id, part_id)


func _assert_source(roll: DamageRoll, owner_id: StringName, part_id: StringName) -> void:
	assert_not_null(roll.meter_source, "%s/%s" % [owner_id, part_id])
	if roll.meter_source == null:
		return
	assert_eq(roll.meter_source.owner_id, owner_id)
	assert_eq(roll.meter_source.part_id, part_id)


func _boss_at(center: Vector2, radius: float = 40.0) -> CombatTarget:
	return CombatTarget.create(BOSS_ID, CircleHitbox.create(center, radius), CombatTarget.Kind.BOSS)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func test_burn_ticks_carry_the_row_of_the_spell_that_lit_the_fire() -> void:
	var conditions := BossConditions.create(load(STATUS_CONFIG_PATH) as StatusEffectConfig)
	var frost_lance := _source(DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_DIRECT)
	conditions.apply(BOSS_ID, Element.Kind.FIRE, 0.0, 100.0, 1000.0, 1.0, 1.0, 0.0, frost_lance)

	var ticks: Array[BossConditions.BurnTick] = []
	for step in 50:
		ticks.append_array(conditions.advance(100.0))
		if not ticks.is_empty():
			break

	assert_false(ticks.is_empty())
	var roll := ticks[0].to_roll()
	_assert_source(roll, DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_BURN)
	assert_eq(roll.damage, ticks[0].damage)
	assert_false(roll.is_crit, "Takte sind nie kritisch")


func test_shatter_ticks_carry_the_source_they_are_given() -> void:
	var shatter := _source(DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_SHATTER)
	var targets: Array[CombatTarget] = [_boss_at(Vector2(100.0, 0.0))]

	var ticks := FrostShatter.ticks_in_arena(BOSS_ID, 20.0, 80.0, targets, shatter)

	assert_false(ticks.is_empty())
	for tick in ticks:
		assert_same(tick.meter_source, shatter)


func test_a_fireball_of_the_arena_hits_in_the_fireball_row() -> void:
	var volley := BossFireballVolley.create(load(FIREBALL_CONFIG_PATH))
	volley.launch(Vector2(300.0, 400.0), 0.0, SpellCombatStats.create(10.0, 0.0, 2.0, 0.0), _rng())
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, 400.0), 10.0)]

	var hits: Array[DamageRoll] = []
	for frame in MAX_FRAMES:
		for event in volley.advance(FRAME_MS, ARENA, targets).events:
			if event.kind == BossFireballVolleyStep.Kind.HIT:
				hits.append(event.damage_roll)
		if volley.get_flights().is_empty():
			break

	assert_eq(hits.size(), 1)
	_assert_source(hits[0], DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_DIRECT)
	assert_eq(hits[0].damage, 10.0, "der Schaden bleibt gleich")


func test_every_link_of_the_chain_lightning_is_in_its_row() -> void:
	var spell := ChainLightningArenaSpell.create(
		load(CHAIN_CONFIG_PATH) as ChainLightningConfig,
		BossFireballBoost.from_effects([], null, 0.0, Element.Kind.LIGHTNING)
	)
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, 0.0))]

	var links := spell.strike(
		Vector2.ZERO,
		Vector2(900.0, 0.0),
		targets,
		SpellCombatStats.create(100.0, 0.0, 2.0, 0.0),
		_rng()
	)

	assert_false(links.is_empty())
	for link in links:
		_assert_source(
			link.damage_roll, DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_DIRECT
		)


func test_the_pulse_of_the_arena_is_in_its_row() -> void:
	var spell := PulseArenaSpell.create(
		load(PULSE_CONFIG_PATH) as PulseConfig,
		BossFireballBoost.from_effects([], null, 0.0, Element.Kind.FIRE)
	)
	var targets: Array[CombatTarget] = [_boss_at(Vector2(20.0, 0.0))]

	var impacts := spell.strike(
		Vector2.ZERO,
		Vector2(900.0, 0.0),
		targets,
		SpellCombatStats.create(100.0, 0.0, 2.0, 0.0),
		_rng()
	)

	assert_eq(impacts.size(), 1)
	_assert_source(
		impacts[0].damage_roll, DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_DIRECT
	)


func test_claiming_impacts_keeps_their_own_part() -> void:
	var ball := DamageRoll.create(5.0, false)
	ball.meter_source = _source(
		DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_BALL_LIGHTNING
	)
	var impacts: Array[SpellImpact] = [
		SpellImpact.create(0, Vector2.ZERO, DamageRoll.create(10.0, false)),
		SpellImpact.create(0, Vector2.ZERO, ball, true),
	]
	var direct := _source(DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_DIRECT)

	SpellImpact.claim_meter_all(impacts, direct)

	assert_same(impacts[0].damage_roll.meter_source, direct)
	_assert_source(
		impacts[1].damage_roll,
		DamageMeterSource.OWNER_CHAIN_LIGHTNING,
		DamageMeterSource.PART_BALL_LIGHTNING
	)


func test_the_explosion_of_the_phoenix_feather_is_in_its_row() -> void:
	var revive := PhoenixFeatherRevive.create_feather(100.0, 40.0, 0.5)

	var roll := revive.create_roll()

	_assert_source(roll, DamageMeterSource.OWNER_PHOENIX_FEATHER, DamageMeterSource.PART_DIRECT)
	assert_eq(roll.damage, 40.0)
	assert_false(roll.is_crit)
