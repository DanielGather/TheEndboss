extends GutTest

# Neu (PRD Talentbäume der Zauber 7.1, Etappe 9 Teil 2): die Frostlanzen-Talente der Ränge 4 bis 8
# und ihre Meisterkarten im Dungeon: die drei Formen (Eisspeer-Fächer, Gletscher, Frostkern), ihre
# Vertiefungen, Ewiges Eis, Dampfstoß, Frostsaat, Eisgeburt, Notfrost, Polarwind, Eiskerker und
# Frostkaskade. Die erwarteten Werte kommen aus den Feldern der Effekte und der echten Config der
# Frostlanze, nicht aus dem Code des Zaubers.

const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const FIREBALL_PATH: String = "res://src/config/fireball_config.tres"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ATTACK_DAMAGE: float = 10.0
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001
const MAX_FRAMES: int = 400
const ALMOST_FROZEN: float = EnemyChill.MAX_CHILL - 0.0001
const FRAME_MS: float = 16.0
const WORLD: Vector2 = Vector2(4000.0, 4000.0)
const MUZZLE: Vector2 = Vector2(100.0, 1000.0)


class SilentNumbers:
	extends HitNumberDisplay

	func show_number(_at: Vector2, _amount: float, _kind: DamageNumberKind.Kind) -> void:
		pass


var _lance: FrostLanceConfig
var _fireball: FireballConfig
var _content: DungeonContent
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_lance = load(LANCE_PATH) as FrostLanceConfig
	_fireball = load(FIREBALL_PATH) as FireballConfig
	_content = load(CONTENT_PATH) as DungeonContent


func before_each() -> void:
	_horde = EnemyHorde.new()
	_applier = DungeonHitApplier.create(
		_horde, SilentNumbers.new(), LifestealBudget.new(), _content
	)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _character() -> AbilityCharacterStats:
	return AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_lance, _character(), [] as Array[AbilityUpgradeEffect], null, talents
	)


func _talents(effects: Array[AbilityUpgradeEffect]) -> FrostLanceTalents:
	return AbilityEffectTally.from_effects(effects).lance_talents


## Geschosse der Frostlanze mit ihrem Start-Zauber.
func _shots() -> DungeonFireballShots:
	var shots := DungeonFireballShots.create(_fireball)
	FrostLanceStartSpell.create(shots, _lance)
	return shots


## Wirft eine Lanze nach rechts und sammelt alle Treffer, bis keine Lanze mehr fliegt.
func _throw(
	shots: DungeonFireballShots, stats: EffectiveAbilityStats, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	shots.launch_shot(stats, 0.0, MUZZLE, _rng)
	var hits: Array[AbilityHit] = []
	for _frame in MAX_FRAMES:
		hits.append_array(shots.advance(FRAME_MS, enemies, WORLD).hits)
		if shots.get_flights().is_empty():
			break
	return hits


func _spawn(position: Vector2, is_elite: bool = false) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	if is_elite:
		enemy.elite = EliteInfo.new()
	return enemy


func _apply(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


## Eine Marke der Lanze mit diesen Talenten (Frost), wie die Geschosse sie tragen.
func _mark(effects: Array[AbilityUpgradeEffect]) -> FrostLanceMark:
	var mark := FrostLanceMark.create(_talents(effects), true)
	mark.shatter_radius_px = _lance.shatter_radius_px
	mark.shatter_share = _lance.shatter_damage_percent / 100.0
	return mark


## Ein direkter Treffer der Lanze mit der Marke `mark`.
func _lance_hit(enemy: DungeonEnemy, amount: float, mark: FrostLanceMark) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = Element.Kind.FROST
	hit.source_ability_id = AbilityHit.SOURCE_FROST_LANCE
	hit.chill_factor = _lance.chill_factor
	hit.shatter_share = _lance.shatter_damage_percent / 100.0
	hit.shatter_radius_px = _lance.shatter_radius_px
	hit.lance = mark
	return hit


## So viel Schaden friert einen Gegner mit einem Lanzentreffer ein.
func _freezing_amount() -> float:
	return (
		EnemyChill.MAX_CHILL
		/ (_content.status_effects.chill_buildup_factor * _lance.chill_factor)
		* ENEMY_HP
	)


func _freeze_with(enemy: DungeonEnemy, mark: FrostLanceMark) -> void:
	_apply(_lance_hit(enemy, _freezing_amount(), mark))
	enemy.hp = ENEMY_HP
	assert_true(enemy.conditions.chill.is_frozen())


## Geschosse und Start-Zauber der Frostlanze.
func _spell(shots: DungeonFireballShots) -> FrostLanceStartSpell:
	return FrostLanceStartSpell.create(shots, _lance)


## Die Werte eines Wurfs mit diesen Talenten, wie der Start-Zauber sie anpasst (`hp_fraction`).
func _cast_stats(
	shots: DungeonFireballShots, talents: Array[AbilityUpgradeEffect], hp_fraction: float = 1.0
) -> EffectiveAbilityStats:
	return _spell(shots).adapt(_stats(talents), hp_fraction)


## Wirft die Lanze nach rechts; jedes Bild trifft sie die Horde (der Applier wendet die Treffer an).
## Gibt alle Treffer zurück, bis keine Lanze mehr fliegt (höchstens `MAX_FRAMES` Bilder).
func _fight(shots: DungeonFireballShots, stats: EffectiveAbilityStats) -> Array[AbilityHit]:
	shots.launch_shot(stats, 0.0, MUZZLE, _rng)
	return _run_frames(shots, MAX_FRAMES, true)


func _run_frames(shots: DungeonFireballShots, frames: int, until_landed: bool) -> Array[AbilityHit]:
	var all_hits: Array[AbilityHit] = []
	for frame in frames:
		var step := shots.advance(FRAME_MS, _horde.get_targets(), WORLD)
		for hit in step.hits:
			all_hits.append(hit)
			_apply(hit)
		if until_landed and frame > 30 and shots.get_flights().is_empty():
			break
	return all_hits


## Die direkten Treffer der Lanzen (mit Schaden, keine Scherben, keine Takte) in ihrer Reihenfolge.
func _direct(hits: Array[AbilityHit]) -> Array[AbilityHit]:
	var direct: Array[AbilityHit] = []
	for hit in hits:
		if _is_direct(hit):
			direct.append(hit)
	return direct


func _is_direct(hit: AbilityHit) -> bool:
	return (
		hit.amount > 0.0 and hit.shard_amount <= 0.0 and not hit.is_minor_tick and not hit.is_burn
	)


func _fan(count: int = 3, max_lances: int = 15) -> LanceFanEffect:
	var fan := LanceFanEffect.new()
	fan.lance_count = count
	fan.damage_percent = 45.0
	fan.delay_ms = 100.0
	fan.max_lances = max_lances
	return fan


func _star() -> StarFanEffect:
	var star := StarFanEffect.new()
	star.lance_count = 5
	star.max_lances = 25
	return star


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


## Eisspeer-Fächer (Rang 4): drei Lanzen je Geschoss im Abstand von 0,1 s, je 45 %, ohne
## Durchschlag (auch nicht mit dem der Config); zwei Würfe nacheinander haben je drei.
func test_the_fan_throws_three_thin_lances_one_after_another() -> void:
	var fan := _fan()
	var shots := _shots()
	var spell := _spell(shots)
	var base := _stats([fan] as Array[AbilityUpgradeEffect])

	var first := spell.adapt(base, 1.0)
	var second := spell.adapt(base, 1.0)

	assert_eq(first.projectiles.size(), fan.lance_count)
	assert_eq(second.projectiles.size(), fan.lance_count, "kein Fächer im Fächer")
	assert_eq(first.pierce_hit_limit, 0)
	for index in first.projectiles.size():
		var plan := first.projectiles[index]
		assert_almost_eq(plan.damage_multiplier, fan.damage_percent / 100.0, TOLERANCE)
		assert_almost_eq(plan.delay_ms, index * fan.delay_ms, TOLERANCE)
		assert_eq(plan.angle_offset_deg, 0.0)


## Mit Mehrfachprojektilen wird jedes Geschoss ein Fächer, höchstens 15 Lanzen je Wurf; mit
## Sternfächer fünf je Geschoss, höchstens 25.
func test_the_fan_has_its_limits_per_throw() -> void:
	var shots := _shots()
	var spell := _spell(shots)
	var fan := _fan()
	var star := _star()

	var two := spell.adapt(_with_projectiles(_stats([fan] as Array[AbilityUpgradeEffect]), 2), 1.0)
	var many := spell.adapt(_with_projectiles(_stats([fan] as Array[AbilityUpgradeEffect]), 7), 1.0)
	var stars := spell.adapt(
		_with_projectiles(_stats([fan, star] as Array[AbilityUpgradeEffect]), 7), 1.0
	)

	assert_eq(two.projectiles.size(), 2 * fan.lance_count)
	assert_eq(many.projectiles.size(), fan.max_lances)
	assert_eq(stars.projectiles.size(), star.max_lances)
	assert_eq(stars.projectiles[star.lance_count].delay_ms, 0.0, "der zweite Fächer beginnt neu")


## Die Lanzen des Fächers treffen dasselbe Ziel; friert die erste es ein, zersplittert es an der
## zweiten.
func test_the_fan_hits_the_same_target_and_shatters_at_the_second_lance() -> void:
	var enemy := _spawn(MUZZLE + Vector2(300.0, 0.0))
	enemy.conditions.chill.chill = ALMOST_FROZEN
	var shots := _shots()
	var stats := _cast_stats(shots, [_fan()] as Array[AbilityUpgradeEffect])
	shots.launch_shot(stats, 0.0, MUZZLE, _rng)

	var shatters_at_hit: Array[int] = []
	var frozen_at_hit: Array[bool] = []
	for _frame in MAX_FRAMES:
		for hit in shots.advance(FRAME_MS, _horde.get_targets(), WORLD).hits:
			_apply(hit)
			if _is_direct(hit):
				assert_eq(hit.target_id, str(enemy.id))
				shatters_at_hit.append(enemy.conditions.chill.shatter_count)
				frozen_at_hit.append(enemy.conditions.chill.is_frozen())
		if shatters_at_hit.size() >= 3:
			break

	assert_eq(shatters_at_hit, [0, 1, 1] as Array[int])
	assert_eq(frozen_at_hit[0], true, "die erste Lanze friert ein")


## Gletscher (Rang 4): Am Ende der Bahn steht eine Eiswand quer zur Flugrichtung; wer sie berührt,
## steht still und nimmt im Takt 15 % des Treffers als Nebentakt mit Kälte. Nach 3 s schmilzt sie.
func test_the_glacier_wall_holds_ticks_and_melts() -> void:
	var glacier := _glacier()
	var shots := _shots()
	var stats := _cast_stats(shots, [glacier] as Array[AbilityUpgradeEffect])
	_fight(shots, stats)
	var walls := shots.lance_ground.get_walls()
	assert_eq(walls.size(), 1)
	assert_almost_eq(walls[0].center, MUZZLE + Vector2(stats.range_px, 0.0), Vector2(20.0, 1.0))
	var beside := _spawn(walls[0].center + Vector2(0.0, glacier.length_px / 2.0 - 1.0), true)

	var hits := _run_frames(shots, 3, false)
	var ticks: Array[AbilityHit] = []
	for hit in hits:
		if hit.amount > 0.0:
			ticks.append(hit)

	assert_true(beside.marks.is_held(), "auch Elite steht still")
	beside.marks.advance(FRAME_MS * 3.0)
	assert_true(beside.marks.is_held(), "auch nach einem langen Bild, bevor die Wand wieder hält")
	assert_eq(ticks.size(), 1)
	assert_almost_eq(
		ticks[0].amount, stats.damage_per_hit * glacier.tick_percent / 100.0, TOLERANCE
	)
	assert_true(ticks[0].is_minor_tick)
	assert_false(ticks[0].is_crit)
	assert_eq(ticks[0].element, Element.Kind.FROST)
	assert_gt(beside.conditions.chill.chill, 0.0, "der Takt legt Kälte auf")
	var frames_to_melt := int(ceil(glacier.duration_ms / FRAME_MS)) + 1
	_run_frames(shots, frames_to_melt, false)
	assert_true(shots.lance_ground.get_walls().is_empty())


## Höchstens drei Wände: Die vierte lässt die älteste schmelzen.
func test_at_most_three_walls_stand() -> void:
	var glacier := _glacier()
	var shots := _shots()
	shots.launch_shot(
		_cast_stats(shots, [glacier] as Array[AbilityUpgradeEffect]), 0.0, MUZZLE, _rng
	)
	var lance := shots.get_flights()[0]

	for index in 4:
		shots.lance_ground.add_wall(lance, Vector2(500.0 + index * 300.0, 500.0))
	var walls := shots.lance_ground.get_walls()

	assert_eq(walls.size(), glacier.max_walls)
	assert_eq(walls[0].center, Vector2(800.0, 500.0), "die älteste ist geschmolzen")


## Bruchkante (Rang 5): Schmilzt die Wand, zersplittert jeder, den sie hält, mit dem Anteil des
## Zersplitterns der Config am Lanzentreffer.
func test_breaking_edge_shatters_the_held_when_the_wall_melts() -> void:
	var glacier := _glacier()
	var shots := _shots()
	var stats := _cast_stats(
		shots, [glacier, BreakingEdgeEffect.new()] as Array[AbilityUpgradeEffect]
	)
	_fight(shots, stats)
	var held := _spawn(shots.lance_ground.get_walls()[0].center)

	var hits := _run_frames(shots, int(ceil(glacier.duration_ms / FRAME_MS)) + 2, false)
	var shards: Array[AbilityHit] = []
	for hit in hits:
		if hit.shard_amount > 0.0:
			shards.append(hit)

	assert_eq(shards.size(), 1)
	assert_eq(shards[0].target_id, str(held.id))
	assert_almost_eq(
		shards[0].amount, stats.damage_per_hit * _lance.shatter_damage_percent / 100.0, TOLERANCE
	)


## Eiskerker (Meisterkarte): Statt einer Wand ein Ring; wer in ihm steht, steht still. Stufe 2 macht
## 30 % je Takt.
func test_the_ice_prison_holds_everyone_inside_the_ring() -> void:
	var prison := IcePrisonEffect.new()
	prison.ring_radius_px = 90.0
	prison.tick_percent = 30.0
	var talents := _talents([_glacier(), prison] as Array[AbilityUpgradeEffect])
	var center := Vector2(1000.0, 1000.0)

	assert_true(FrostLanceForms.touches_wall(center, Vector2.RIGHT, talents, center, 10.0))
	assert_true(
		FrostLanceForms.touches_wall(center, Vector2.RIGHT, talents, center + Vector2(95, 0), 10.0)
	)
	assert_false(
		FrostLanceForms.touches_wall(center, Vector2.RIGHT, talents, center + Vector2(110, 0), 10.0)
	)
	assert_eq(talents.wall_tick_percent, 30.0)


## Frostkern (Rang 4): kein Durchschlag; beim ersten Treffer bekommen alle anderen im Umkreis 110
## die volle Kälte des Treffers ohne Schaden, wer weiter weg steht nicht.
func test_the_frost_core_chills_the_others_around_without_damage() -> void:
	var core := _core()
	var target := _spawn(MUZZLE + Vector2(300.0, 0.0))
	var near := _spawn(target.position + Vector2(0.0, 80.0))
	var far := _spawn(target.position + Vector2(0.0, -core.radius_px - 100.0))
	var shots := _shots()
	var stats := _cast_stats(shots, [core] as Array[AbilityUpgradeEffect])

	var hits := _fight(shots, stats)
	var cold: Array[AbilityHit] = []
	for hit in hits:
		if hit.cold_only_amount > 0.0:
			cold.append(hit)

	assert_eq(stats.pierce_hit_limit, 0)
	assert_eq(_direct(hits).size(), 1)
	assert_eq(cold.size(), 1)
	assert_eq(cold[0].target_id, str(near.id))
	assert_eq(cold[0].amount, 0.0)
	assert_almost_eq(cold[0].cold_only_amount, _direct(hits)[0].amount, TOLERANCE)
	assert_eq(near.hp, ENEMY_HP, "kein Schaden")
	assert_gt(near.conditions.chill.chill, 0.0)
	assert_eq(far.conditions.chill.chill, 0.0)


## Mit Blitzwechsel ist die Lanze kein Frost: Der Frostkern platzt nicht.
func test_the_frost_core_does_nothing_as_lightning() -> void:
	var target := _spawn(MUZZLE + Vector2(300.0, 0.0))
	_spawn(target.position + Vector2(0.0, 80.0))
	var shots := _shots()
	var stats := _cast_stats(shots, [_core()] as Array[AbilityUpgradeEffect])
	stats.element = Element.Kind.LIGHTNING

	for hit in _fight(shots, stats):
		assert_eq(hit.cold_only_amount, 0.0)


## Kernsplitter (Rang 5): Eingefrorene im Umkreis des Frostkerns zersplittern, höchstens 6 je Wurf.
func test_core_splinter_shatters_at_most_six_frozen_per_throw() -> void:
	var splinter := CoreSplinterEffect.new()
	var target := _spawn(MUZZLE + Vector2(300.0, 0.0))
	var frozen: Array[DungeonEnemy] = []
	var freezer := _mark([] as Array[AbilityUpgradeEffect])
	for index in 8:
		var angle := deg_to_rad(-80.0 + index * 160.0 / 7.0)
		var enemy := _spawn(target.position + Vector2.from_angle(angle) * 90.0)
		_freeze_with(enemy, freezer)
		frozen.append(enemy)
	var shots := _shots()
	var stats := _cast_stats(shots, [_core(), splinter] as Array[AbilityUpgradeEffect])

	_fight(shots, stats)
	var shattered := 0
	for enemy in frozen:
		shattered += enemy.conditions.chill.shatter_count

	assert_eq(shattered, splinter.max_shatters)


## Frostkaskade (Meisterkarte): Friert die Kälte des Frostkerns einen ein, platzt er ein Bild später
## wie ein kleiner Frostkern (Umkreis 70); höchstens 4 je Wurf.
func test_the_frost_cascade_bursts_a_frame_later_at_most_four_times() -> void:
	var cascade := FrostCascadeEffect.new()
	var ground := FrostLanceGround.new()
	var mark := _mark([_core(), cascade] as Array[AbilityUpgradeEffect])
	mark.ground = ground
	mark.cast.cascades_left = cascade.max_count
	var chilled: Array[DungeonEnemy] = []
	for index in 6:
		var enemy := _spawn(Vector2(500.0 + index * 400.0, 500.0))
		enemy.conditions.chill.chill = ALMOST_FROZEN
		chilled.append(enemy)
	var neighbor := _spawn(chilled[0].position + Vector2(0.0, 60.0))

	for enemy in chilled:
		var cold := FrostLanceGround.cold_hit_of(str(enemy.id), 1.0, mark, _lance.chill_factor, 0.0)
		cold.is_core_cold = true
		_apply(cold)
	var bursts := ground.advance(FRAME_MS, _horde.get_targets())

	var burst_targets: Dictionary[String, bool] = {}
	for hit in bursts:
		assert_true(hit.is_core_cold)
		assert_eq(hit.amount, 0.0)
		burst_targets[hit.target_id] = true
	assert_true(burst_targets.has(str(neighbor.id)))
	assert_eq(mark.cast.cascades_left, 0)
	assert_true(ground.advance(FRAME_MS, _horde.get_targets()).is_empty(), "einmal")


## Ewiges Eis (Rang 6): Wen die Lanze eingefroren hat, ist nach dem Auftauen nur 2 s geschützt.
func test_eternal_ice_shortens_the_protection_after_thawing() -> void:
	var eternal := EternalIceEffect.new()
	var enemy := _spawn(Vector2(500.0, 500.0))
	var plain := _spawn(Vector2(900.0, 500.0))
	_freeze_with(enemy, _mark([eternal] as Array[AbilityUpgradeEffect]))
	_freeze_with(plain, _mark([] as Array[AbilityUpgradeEffect]))

	enemy.conditions.chill.shatter()
	plain.conditions.chill.shatter()

	assert_eq(enemy.conditions.chill.immunity_remaining_ms, eternal.immunity_ms)
	assert_eq(
		plain.conditions.chill.immunity_remaining_ms, _content.status_effects.freeze_immunity_ms
	)


## Dampfstoß (Rang 6): Die Lanze als Frost löscht einen Brand; der ganze restliche Brandschaden
## kommt sofort mit +50 % als Treffer der Frostlanze.
func test_steam_blast_puts_out_the_burn_and_deals_the_rest_at_once() -> void:
	var steam := SteamBlastEffect.new()
	var enemy := _spawn(Vector2(500.0, 500.0))
	var fire := StatusParams.for_element(_content.status_effects, Element.Kind.FIRE, 0.0)
	enemy.conditions.burn.ignite(fire, 100.0, AbilityHit.SOURCE_FIREBALL)
	var rest := enemy.conditions.burn.get_remaining_damage()
	var lance_damage := 10.0

	_apply(_lance_hit(enemy, lance_damage, _mark([steam] as Array[AbilityUpgradeEffect])))

	assert_false(enemy.conditions.burn.is_burning())
	assert_gt(rest, 0.0)
	assert_almost_eq(
		ENEMY_HP - enemy.hp, lance_damage + rest * (1.0 + steam.bonus_percent / 100.0), 0.01
	)


## Frostsaat (Rang 6): Ein Zersplittern lässt einen Kristall liegen; der erste andere, der ihn
## berührt, friert ein (Elite halb so lang). Höchstens 3 Kristalle.
func test_frost_seed_leaves_crystals_that_freeze_the_next_one() -> void:
	var seed := FrostSeedEffect.new()
	var ground := FrostLanceGround.new()
	var mark := _mark([seed] as Array[AbilityUpgradeEffect])
	mark.ground = ground
	var shattered := _spawn(Vector2(500.0, 500.0))
	_freeze_with(shattered, mark)
	_apply(_lance_hit(shattered, 1.0, mark))
	assert_eq(ground.get_crystals().size(), 1)
	var elite := _spawn(Vector2(500.0, 505.0), true)

	for hit in ground.advance(FRAME_MS, _horde.get_targets()):
		_apply(hit)

	assert_true(elite.conditions.chill.is_frozen())
	assert_almost_eq(
		elite.conditions.chill.freeze_remaining_ms,
		(
			_content.status_effects.freeze_duration_ms
			* _content.status_effects.freeze_elite_duration_factor
		),
		0.001
	)
	assert_false(shattered.conditions.chill.is_frozen(), "nicht am eigenen Kristall")
	assert_true(ground.get_crystals().is_empty())
	for index in 5:
		ground.add_crystal(Vector2(2000.0 + index * 100.0, 2000.0), mark, "")
	assert_eq(ground.get_crystals().size(), seed.max_crystals)


## Eisgeburt (Rang 8): Stirbt ein Eingefrorener, fliegt eine Lanze mit 50 % zum nächsten Gegner,
## ohne Form, höchstens 2 je Sekunde; aus einem Toten der Eisgeburt keine.
func test_ice_birth_throws_at_most_two_lances_per_second() -> void:
	var birth := IceBirthEffect.new()
	var stats := _stats([birth, _fan()] as Array[AbilityUpgradeEffect])
	var ground := FrostLanceGround.new()
	ground.note_launch(stats, _rng, _lance)
	var frozen: Array[TargetCandidate] = []
	for index in 4:
		var candidate := TargetCandidate.create(str(index), Vector2(100.0 * index, 0.0), 10.0)
		candidate.is_frozen = true
		frozen.append(candidate)
	var living := TargetCandidate.create("9", Vector2(900.0, 0.0), 10.0)
	var all: Array[TargetCandidate] = frozen.duplicate()
	all.append(living)
	ground.advance(FRAME_MS, all)

	ground.note_birth_kill("3")
	ground.note_deaths(_deaths_of(frozen))
	ground.advance(FRAME_MS, [living] as Array[TargetCandidate])
	var births := ground.take_births()

	assert_eq(births.size(), birth.max_per_s)
	for lance in births:
		assert_almost_eq(
			lance.damage_roll.damage, stats.damage_per_hit * birth.damage_percent / 100.0, TOLERANCE
		)
		assert_true(lance.lance.is_birth)
		assert_eq(lance.lance.get_form(), FrostLanceTalents.Form.NONE)
		assert_gt(lance.velocity.x, 0.0, "zum nächsten Gegner")


## Die Grenze gilt je Sekunde: Eine Sekunde später darf wieder eine Lanze fliegen.
func test_ice_birth_may_throw_again_a_second_later() -> void:
	var stats := _stats([IceBirthEffect.new()] as Array[AbilityUpgradeEffect])
	var ground := FrostLanceGround.new()
	ground.note_launch(stats, _rng, _lance)
	var living := TargetCandidate.create("9", Vector2(900.0, 0.0), 10.0)
	for wave in 2:
		var frozen := TargetCandidate.create(str(wave), Vector2.ZERO, 10.0)
		frozen.is_frozen = true
		for _frame in 3:
			ground.advance(FRAME_MS, [frozen, living] as Array[TargetCandidate])
		ground.note_deaths(_deaths_of([frozen] as Array[TargetCandidate]))
		ground.advance(FRAME_MS, [living] as Array[TargetCandidate])
		assert_eq(ground.take_births().size(), 1, "Welle %d" % wave)
		ground.advance(1000.0, [living] as Array[TargetCandidate])


## Nachtrag zu Etappe 9: Ein Eingefrorener, der verschwindet, ohne zu sterben (ein Schatz-Goblin
## flieht), gebiert keine Lanze; nur ein Tod der Horde (`EnemyDeath`) zählt.
func test_ice_birth_needs_a_real_death_not_a_fled_goblin() -> void:
	var ground := FrostLanceGround.new()
	ground.note_launch(_stats([IceBirthEffect.new()] as Array[AbilityUpgradeEffect]), _rng, _lance)
	var goblin := TargetCandidate.create("1", Vector2.ZERO, 10.0)
	goblin.is_frozen = true
	var living := TargetCandidate.create("9", Vector2(900.0, 0.0), 10.0)
	ground.advance(FRAME_MS, [goblin, living] as Array[TargetCandidate])

	ground.advance(FRAME_MS, [living] as Array[TargetCandidate])
	ground.note_deaths([] as Array[EnemyDeath])
	ground.advance(FRAME_MS, [living] as Array[TargetCandidate])

	assert_true(ground.take_births().is_empty())


## Die Tode dieser Gegner, wie die Horde sie meldet.
func _deaths_of(candidates: Array[TargetCandidate]) -> Array[EnemyDeath]:
	var deaths: Array[EnemyDeath] = []
	for candidate in candidates:
		var death := EnemyDeath.create(candidate.position, EnemyFixture.build_melee())
		death.enemy_id = candidate.id
		deaths.append(death)
	return deaths


## Notfrost (Rang 8): Unter 35 % Leben friert jede Lanze ihr erstes Ziel sofort ein; mit vollem
## Leben nicht.
func test_last_frost_freezes_the_first_target_below_the_threshold() -> void:
	var last := LastFrostEffect.new()
	var low := _spawn(MUZZLE + Vector2(300.0, 0.0))
	var shots := _shots()
	_fight(shots, _cast_stats(shots, [last] as Array[AbilityUpgradeEffect], 0.3))
	assert_true(low.conditions.chill.is_frozen())

	_horde = EnemyHorde.new()
	_applier = DungeonHitApplier.create(
		_horde, SilentNumbers.new(), LifestealBudget.new(), _content
	)
	var full := _spawn(MUZZLE + Vector2(300.0, 0.0))
	var other_shots := _shots()
	_fight(other_shots, _cast_stats(other_shots, [last] as Array[AbilityUpgradeEffect], 1.0))
	assert_eq(full.conditions.chill.freeze_count, 0)


## Polarwind (Meisterkarte): Zersplittert das Ziel des Fächers, fliegt die übrige Lanze zum nächsten
## Gegner weiter. Stufe 2: 60 % je Lanze.
func test_polar_wind_steers_the_rest_of_the_fan_to_the_next_enemy() -> void:
	var polar := PolarWindEffect.new()
	polar.damage_percent = 60.0
	var target := _spawn(MUZZLE + Vector2(300.0, 0.0))
	target.conditions.chill.chill = ALMOST_FROZEN
	var next := _spawn(MUZZLE + Vector2(600.0, 120.0))
	var shots := _shots()
	var stats := _cast_stats(shots, [_fan(), polar] as Array[AbilityUpgradeEffect])

	var direct := _direct(_fight(shots, stats))

	assert_almost_eq(stats.projectiles[0].damage_multiplier, 0.6, TOLERANCE)
	assert_eq(direct.size(), 3)
	assert_eq(direct[0].target_id, str(target.id))
	assert_eq(direct[1].target_id, str(target.id))
	assert_eq(direct[2].target_id, str(next.id), "die dritte Lanze lenkt um")
