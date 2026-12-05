extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.1, Etappe 1): die Frostlanze als Start-Zauber im Dungeon.
# Sie fliegt mit den Geschossen des Feuerballs (`DungeonFireballShots`), langsam und mit
# Durchschlag; ihre Treffer gehören ihr, sind Frost, füllen doppelt Kälte, und nur ihr direkter
# Treffer kann zersplittern. Werte aus der echten Config nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const WORLD: Vector2 = Vector2(4000.0, 2000.0)
const FRAME_MS: float = 16.0
const MAX_FRAMES: int = 300

var _config: FrostLanceConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as FrostLanceConfig


func _stats() -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect]
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


## Gegner in einer Reihe rechts der Stabspitze, je `gap` auseinander.
func _row(count: int, gap: float) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(200.0 + index * gap, 500.0)))
	return enemies


## Schießt einmal nach rechts und lässt die Geschosse fliegen, bis keins mehr fliegt (Obergrenze).
func _fire(
	spell: StartSpell, shots: DungeonFireballShots, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var stats := spell.adapt(_stats(), 1.0)
	shots.launch_volley(FireballVolley.launch(stats, 0.0, Vector2(100.0, 500.0), _rng()))
	var hits: Array[AbilityHit] = []
	for frame in MAX_FRAMES:
		hits.append_array(shots.advance(FRAME_MS, enemies, WORLD).hits)
		if shots.get_flights().is_empty():
			break
	return hits


func test_it_is_the_frost_lance() -> void:
	var spell := FrostLanceStartSpell.create(
		DungeonFireballShots.create(FireballConfig.new()), _config
	)
	var abilities := DungeonAbilitiesConfig.new()
	abilities.frost_lance = _config

	assert_eq(spell.get_ability_id(), DungeonAbility.Id.FROST_LANCE)
	assert_eq(spell.get_source_id(), AbilityHit.SOURCE_FROST_LANCE)
	assert_same(spell.get_ability_def(abilities), _config)
	assert_true(DungeonAbility.can_be_start_spell(DungeonAbility.Id.FROST_LANCE))
	assert_eq(
		DungeonAbility.get_source_id(DungeonAbility.Id.FROST_LANCE), AbilityHit.SOURCE_FROST_LANCE
	)


func test_its_values_are_slow_strong_frost_with_pierce() -> void:
	var spell := FrostLanceStartSpell.create(
		DungeonFireballShots.create(FireballConfig.new()), _config
	)
	var base := _stats()

	var stats := spell.adapt(base, 1.0)

	assert_eq(stats.element, Element.Kind.FROST)
	assert_eq(stats.projectile_speed_px, 420.0)
	assert_almost_eq(stats.damage_per_hit, base.damage_per_hit, 0.0001)
	assert_almost_eq(stats.damage_per_hit, 10.0 * 2.2, 0.0001, "2,2 × Angriffsschaden")
	assert_eq(stats.cooldown_ms, 1400.0)
	assert_eq(stats.pierce_hit_limit, base.pierce_hit_limit + _config.pierce_count)


func test_the_lance_pierces_two_enemies_and_hits_the_third() -> void:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	var spell := FrostLanceStartSpell.create(shots, _config)

	var hits := _fire(spell, shots, _row(4, 80.0))

	var struck: Array[String] = []
	for hit in hits:
		struck.append(hit.target_id)
	assert_eq(struck, ["e0", "e1", "e2"] as Array[String])


func test_its_hits_belong_to_it_are_frost_and_chill_twice() -> void:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	var spell := FrostLanceStartSpell.create(shots, _config)

	var hits := _fire(spell, shots, _row(1, 80.0))

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_FROST_LANCE)
	assert_eq(hits[0].element, Element.Kind.FROST)
	assert_eq(hits[0].chill_factor, _config.chill_factor)
	assert_almost_eq(hits[0].shatter_share, _config.shatter_damage_percent / 100.0, 0.0001)
	assert_eq(hits[0].shatter_radius_px, _config.shatter_radius_px)


func test_only_the_direct_hit_can_shatter_not_the_explosion() -> void:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	var spell := FrostLanceStartSpell.create(shots, _config)
	var stats := spell.adapt(_stats(), 1.0)
	stats.explosion_radius_px = 200.0
	var enemies := _row(2, 40.0)
	shots.launch_volley(FireballVolley.launch(stats, 0.0, Vector2(100.0, 500.0), _rng()))

	var hits: Array[AbilityHit] = []
	for frame in MAX_FRAMES:
		hits.append_array(shots.advance(FRAME_MS, enemies, WORLD).hits)
		if not hits.is_empty():
			break

	assert_eq(hits.size(), 2, "direkter Treffer und Explosion")
	assert_gt(hits[0].shatter_share, 0.0)
	assert_eq(hits[1].shatter_share, 0.0, "die Explosion zersplittert nicht")
	assert_eq(hits[1].chill_factor, _config.chill_factor, "füllt aber doppelt")


func test_the_fireball_takes_the_shots_back_without_marks() -> void:
	var shots := DungeonFireballShots.create(FireballConfig.new())
	FrostLanceStartSpell.create(shots, _config)
	var fireball := FireballStartSpell.create(shots)

	var hits := _fire(fireball, shots, _row(1, 80.0))

	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_FIREBALL)
	assert_eq(hits[0].chill_factor, 1.0)
	assert_eq(hits[0].shatter_share, 0.0)


func test_the_info_names_the_frost_lance() -> void:
	var spell := FrostLanceStartSpell.create(
		DungeonFireballShots.create(FireballConfig.new()), _config
	)

	var info := spell.build_info(spell.adapt(_stats(), 1.0))

	assert_eq(info.ability_id, DungeonAbility.Id.FROST_LANCE)
