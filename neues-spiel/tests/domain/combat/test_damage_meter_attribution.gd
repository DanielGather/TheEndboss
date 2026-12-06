extends GutTest

# Neu (PRD Damage-Meter, Etappe 3): Jede Trefferstelle im Dungeon gibt ihrem Treffer die Zeile und
# den Teil aus Anhang A des PRD mit (`AbilityHit.meter_source`). Nur Statistik: Schaden und
# `source_ability_id` bleiben, wie sie waren.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const PLAYER: Vector2 = Vector2(1500, 1000)
const MAX_STEPS: int = 1500

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _source(owner_id: StringName, part_id: StringName) -> DamageMeterSource:
	return DamageMeterSource.create(owner_id, part_id)


func _assert_source(hit: AbilityHit, owner_id: StringName, part_id: StringName) -> void:
	assert_not_null(hit.meter_source, "Treffer ohne Quelle")
	if hit.meter_source == null:
		return
	assert_eq(hit.meter_source.owner_id, owner_id)
	assert_eq(hit.meter_source.part_id, part_id)


func _crowd() -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for ring in 6:
		for slot in 8:
			var offset := Vector2.RIGHT.rotated(TAU * slot / 8.0) * (30.0 + ring * 60.0)
			enemies.append(TargetCandidate.create("e%d_%d" % [ring, slot], PLAYER + offset, 20.0))
	return enemies


func _frame() -> AbilityFrame:
	return AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return [],
		AbilityEffectTally.new(),
		PLAYER,
		Vector2(3000, 2000),
		RandomNumberGenerator.new()
	)


## Die Treffer mit Schaden einer Karten-Fähigkeit, bis welche kommen (höchstens `MAX_STEPS` Bilder).
func _card_hits(ability_id: DungeonAbility.Id) -> Array[AbilityHit]:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([ability_id] as Array[DungeonAbility.Id])
	var frame := _frame()
	var enemies := _crowd()
	var landed: Array[AbilityHit] = []
	for step in MAX_STEPS:
		for hit in unlocked.advance(16.0, enemies, frame):
			if hit.amount > 0.0:
				landed.append(hit)
		if landed.size() >= 20:
			break
	return landed


func _assert_card_row(ability_id: DungeonAbility.Id, parts: Array[StringName]) -> void:
	var hits := _card_hits(ability_id)
	assert_gt(hits.size(), 0, "die Fähigkeit trifft")
	var owner_id := DamageMeterSource.owner_of_ability(ability_id)
	for hit in hits:
		assert_not_null(hit.meter_source)
		if hit.meter_source == null:
			return
		assert_eq(hit.meter_source.owner_id, owner_id)
		assert_has(parts, hit.meter_source.part_id)


func test_a_triggered_hit_takes_the_row_of_its_trigger_with_its_own_part() -> void:
	var trigger := _source(DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_IMPLOSION)

	var reverb := DamageMeterSource.part_of(trigger, DamageMeterSource.PART_REVERB)

	assert_eq(reverb.owner_id, DamageMeterSource.OWNER_PULSE)
	assert_eq(reverb.part_id, DamageMeterSource.PART_REVERB)
	assert_null(DamageMeterSource.part_of(null, DamageMeterSource.PART_REVERB))


func test_claiming_keeps_parts_that_are_already_set() -> void:
	var splash := AbilityHit.create("a", 5.0)
	splash.meter_source = _source(DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_SPLASH)
	var plain := AbilityHit.create("b", 5.0)

	AbilityHit.claim_meter_all(
		[splash, plain] as Array[AbilityHit],
		_source(DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_DIRECT)
	)

	assert_eq(splash.meter_source.part_id, DamageMeterSource.PART_SPLASH)
	assert_eq(plain.meter_source.part_id, DamageMeterSource.PART_DIRECT)


func test_puddle_ticks_and_afterglow_belong_to_the_owner_of_the_field() -> void:
	var field := EmberPuddleField.new()
	field.meter_source = _source(DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_GROUND)
	var spec := FirePuddleParams.new()
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2.ZERO, 10.0)]
	field.spawn_sized(Vector2.ZERO, 50.0, 100.0, spec)

	var ticks := field.advance(spec.tick_ms, enemies)

	assert_gt(ticks.size(), 0)
	for tick in ticks:
		_assert_source(tick, DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_GROUND)


func test_shards_reverb_impact_and_chain_take_the_row_of_their_trigger() -> void:
	var hit := AbilityHit.create("a", 40.0, true)
	hit.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
	hit.meter_source = _source(DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_DIRECT)
	hit.shatter_share = 0.5
	hit.shatter_radius_px = 100.0
	var crowd: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2.ZERO, 10.0),
		TargetCandidate.create("b", Vector2(30, 0), 10.0)
	]

	var shards := FrostShatter.shards_in_crowd(hit, Vector2.ZERO, crowd)
	var reverb := SupportTriggerHits.reverb_of(hit, 50.0)
	var jumps := SparkChain.chain([hit] as Array[AbilityHit], crowd, 0.5, 100.0)

	assert_gt(shards.size(), 0)
	for shard in shards:
		_assert_source(shard, DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_SHATTER)
		assert_eq(shard.source_ability_id, AbilityHit.SOURCE_FROST_LANCE, "Mechanik unverändert")
	_assert_source(reverb, DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_REVERB)
	assert_eq(reverb.source_ability_id, AbilityHit.SOURCE_REVERB, "Mechanik unverändert")
	assert_eq(jumps.size(), 1)
	_assert_source(jumps[0], DamageMeterSource.OWNER_FROST_LANCE, DamageMeterSource.PART_CHAIN)


func test_independent_sources_have_their_own_row() -> void:
	var crowd: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2.ZERO, 10.0)]
	var feather := PhoenixFeatherRevive.create_feather(100.0, 10.0, 0.0)

	var feather_hits := feather.create_hits(Vector2.ZERO, crowd)

	assert_eq(feather_hits.size(), 1)
	_assert_source(
		feather_hits[0], DamageMeterSource.OWNER_PHOENIX_FEATHER, DamageMeterSource.PART_DIRECT
	)


func test_the_firewave_lands_in_its_row() -> void:
	_assert_card_row(
		DungeonAbility.Id.FIREWAVE,
		[DamageMeterSource.PART_DIRECT, DamageMeterSource.PART_ECHO] as Array[StringName]
	)


func test_the_flame_cloak_lands_in_its_row() -> void:
	_assert_card_row(
		DungeonAbility.Id.FLAME_CLOAK, [DamageMeterSource.PART_DIRECT] as Array[StringName]
	)


func test_the_meteor_shower_lands_in_its_row() -> void:
	_assert_card_row(
		DungeonAbility.Id.METEOR_SHOWER,
		[DamageMeterSource.PART_DIRECT, DamageMeterSource.PART_CRATER] as Array[StringName]
	)


func test_the_firestorm_lands_in_its_row() -> void:
	_assert_card_row(
		DungeonAbility.Id.FIRESTORM,
		[DamageMeterSource.PART_VORTEX, DamageMeterSource.PART_PULSE] as Array[StringName]
	)


func test_the_ember_quake_lands_in_its_row() -> void:
	_assert_card_row(
		DungeonAbility.Id.EMBER_QUAKE,
		(
			[
				DamageMeterSource.PART_METEOR,
				DamageMeterSource.PART_RING,
				DamageMeterSource.PART_CRATER
			]
			as Array[StringName]
		)
	)


func test_the_world_blaze_lands_in_its_row() -> void:
	_assert_card_row(
		DungeonAbility.Id.WORLD_BLAZE,
		(
			[
				DamageMeterSource.PART_VORTEX,
				DamageMeterSource.PART_PULSE,
				DamageMeterSource.PART_METEOR,
				DamageMeterSource.PART_CRATER
			]
			as Array[StringName]
		)
	)
