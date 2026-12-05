extends GutTest

# Neu (PRD Talentbäume der Zauber 7.1, Etappe 9 Teil 1): die Frostlanzen-Talente der Ränge 1 bis 3
# im Dungeon. Je Talent ein Test; die erwarteten Werte kommen aus den Feldern der Effekte und der
# echten Config der Frostlanze, nicht aus dem Code des Zaubers.

const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const FIREBALL_PATH: String = "res://src/config/fireball_config.tres"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ATTACK_DAMAGE: float = 10.0
const ENEMY_HP: float = 10000.0
const TOLERANCE: float = 0.0001
const MAX_FRAMES: int = 400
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


func _ice_nail() -> IceNailEffect:
	var nail := IceNailEffect.new()
	nail.hold_ms = 800.0
	nail.elite_hold_ms = 400.0
	nail.lockout_ms = 3000.0
	return nail


## Eisdorn (Rang 1): +10 % Schaden der Lanze.
func test_ice_thorn_raises_the_damage_of_the_lance() -> void:
	var thorn := DamageBonusEffect.new()
	thorn.percent = 10.0

	assert_almost_eq(
		_stats([thorn] as Array[AbilityUpgradeEffect]).damage_per_hit,
		_stats([] as Array[AbilityUpgradeEffect]).damage_per_hit * 1.1,
		TOLERANCE
	)


## Klirrkälte (Rang 1): Faktor der Kälte 2,0 → 2,5 an jedem Geschoss der Lanze.
func test_biting_cold_raises_the_cold_of_every_lance() -> void:
	var biting := LanceChillEffect.new()
	biting.chill_percent = 25.0
	var shots := _shots()

	shots.launch_shot(_stats([biting] as Array[AbilityUpgradeEffect]), 0.0, MUZZLE, _rng)

	assert_almost_eq(shots.get_flights()[0].chill_factor, _lance.chill_factor * 1.25, TOLERANCE)


## Reifbahn (Rang 2): Wer bis 40 px neben der Bahn steht, bekommt einmal 25 % der Kälte eines
## Lanzentreffers, ohne Schaden; wer weiter weg steht oder getroffen wird, nicht.
func test_frost_path_chills_enemies_beside_the_path_once() -> void:
	var path := FrostPathEffect.new()
	path.distance_px = 40.0
	path.chill_percent = 25.0
	var stats := _stats([path] as Array[AbilityUpgradeEffect])
	var edge := _fireball.hit_radius + 20.0
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("beside", MUZZLE + Vector2(300.0, edge + 30.0), 20.0),
		TargetCandidate.create("far", MUZZLE + Vector2(400.0, edge + 50.0), 20.0),
		TargetCandidate.create("struck", MUZZLE + Vector2(600.0, 0.0), 20.0),
	]

	var cold: Array[AbilityHit] = []
	for hit in _throw(_shots(), stats, enemies):
		if hit.cold_only_amount > 0.0:
			cold.append(hit)

	assert_eq(cold.size(), 1)
	assert_eq(cold[0].target_id, "beside")
	assert_eq(cold[0].amount, 0.0)
	assert_almost_eq(cold[0].cold_only_amount, stats.damage_per_hit * 0.25, TOLERANCE)
	assert_eq(cold[0].element, Element.Kind.FROST)
	assert_true(cold[0].is_minor_tick, "zählt nicht als Treffer")
	assert_eq(cold[0].source_ability_id, AbilityHit.SOURCE_FROST_LANCE)


## Die Kälte ohne Schaden füllt so viel wie ein Treffer mit diesem Schaden; das Leben bleibt.
func test_cold_without_damage_fills_cold_but_does_no_damage() -> void:
	var enemy := _spawn(Vector2(500.0, 500.0))
	var cold := AbilityHit.create(str(enemy.id), 0.0)
	cold.cold_only_amount = 100.0
	cold.element = Element.Kind.FROST
	cold.chill_factor = _lance.chill_factor
	cold.is_minor_tick = true

	_apply(cold)

	assert_eq(enemy.hp, ENEMY_HP)
	assert_almost_eq(
		enemy.conditions.chill.chill,
		100.0 / ENEMY_HP * _content.status_effects.chill_buildup_factor * _lance.chill_factor,
		TOLERANCE
	)


## Mit Blitzwechsel ist die Lanze nicht Frost: Reifbahn kühlt niemanden, Klirrkälte wirkt nicht; die
## Frost-Talente verlangen Frost (der Talente-Screen zeigt „Wirkt nicht“).
func test_with_lightning_the_frost_talents_do_nothing() -> void:
	var path := FrostPathEffect.new()
	var biting := LanceChillEffect.new()
	var stats := _stats([path, biting] as Array[AbilityUpgradeEffect])
	stats.element = Element.Kind.LIGHTNING
	var edge := _fireball.hit_radius + 20.0
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("beside", MUZZLE + Vector2(300.0, edge + 30.0), 20.0)
	]
	var shots := _shots()

	shots.launch_shot(stats, 0.0, MUZZLE, _rng)
	assert_eq(shots.get_flights()[0].chill_factor, _lance.chill_factor)
	var hits := _throw(shots, stats, enemies)

	assert_eq(hits.filter(func(hit: AbilityHit) -> bool: return hit.cold_only_amount > 0.0), [])
	var frost_effects: Array[AbilityUpgradeEffect] = [
		biting, path, GlassIceEffect.new(), FlashFreezeEffect.new(), ShatterChainEffect.new()
	]
	for effect in frost_effects:
		assert_eq(effect.get_required_element(), Element.Kind.FROST, str(effect))
	assert_eq(_ice_nail().get_required_element(), Element.Kind.NONE)
	assert_eq(FollowUpEffect.new().get_required_element(), Element.Kind.NONE)


## Glaseis (Rang 2): Ein von der Lanze Eingefrorener zersplittert am nächsten Treffer einer anderen
## Quelle mit 60 % dieses Treffers im Umkreis des Zersplitterns.
func test_glass_ice_shatters_on_the_next_hit_of_another_source() -> void:
	var glass := GlassIceEffect.new()
	glass.damage_percent = 60.0
	var frozen := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(560.0, 500.0))
	_freeze_with(frozen, _mark([glass] as Array[AbilityUpgradeEffect]))
	var card := AbilityHit.create(str(frozen.id), 100.0)
	card.element = Element.Kind.FIRE

	_apply(card)

	assert_false(frozen.conditions.chill.is_frozen(), "zersplittert")
	assert_almost_eq(near.hp, ENEMY_HP - 60.0, TOLERANCE)
	assert_almost_eq(frozen.hp, ENEMY_HP - 100.0 - 60.0, TOLERANCE)


## Ohne Glaseis, mit einem Nebentakt oder bei einem anders Eingefrorenen zersplittert nichts.
func test_glass_ice_needs_the_talent_a_full_hit_and_the_lance() -> void:
	var glass := GlassIceEffect.new()
	var plain := _spawn(Vector2(500.0, 500.0))
	var ticked := _spawn(Vector2(1500.0, 500.0))
	_freeze_with(plain, _mark([] as Array[AbilityUpgradeEffect]))
	_freeze_with(ticked, _mark([glass] as Array[AbilityUpgradeEffect]))
	var card := AbilityHit.create(str(plain.id), 100.0)
	var tick := AbilityHit.create(str(ticked.id), 100.0)
	tick.is_minor_tick = true

	_apply(card)
	_apply(tick)

	assert_true(plain.conditions.chill.is_frozen())
	assert_true(ticked.conditions.chill.is_frozen())


## Eisnagel (Rang 2): Das erste Ziel steht 0,8 s still, Elite 0,4 s; ein zweiter Nagel innerhalb der
## Sperre hält nicht noch einmal.
func test_ice_nail_holds_the_first_target_with_a_lockout() -> void:
	var nail := _ice_nail()
	var mark := _mark([nail] as Array[AbilityUpgradeEffect])
	var normal := _spawn(Vector2(500.0, 500.0))
	var elite := _spawn(Vector2(1500.0, 500.0), true)
	var first := _lance_hit(normal, 1.0, mark)
	first.is_lance_first_target = true
	var elite_hit := _lance_hit(elite, 1.0, mark)
	elite_hit.is_lance_first_target = true
	var later := _lance_hit(normal, 1.0, mark)
	later.is_lance_first_target = true

	_apply(first)
	_apply(elite_hit)

	assert_eq(normal.marks.hold_remaining_ms, nail.hold_ms)
	assert_eq(elite.marks.hold_remaining_ms, nail.elite_hold_ms)
	normal.marks.advance(nail.hold_ms + 100.0)
	_apply(later)
	assert_false(normal.marks.is_held(), "Sperre von 3 s")
	normal.marks.advance(nail.lockout_ms)
	_apply(later)
	assert_true(normal.marks.is_held())


## Nur das erste Ziel einer durchschlagenden Lanze trägt den Nagel.
func test_only_the_first_target_of_a_lance_is_nailed() -> void:
	var stats := _stats([_ice_nail()] as Array[AbilityUpgradeEffect])
	stats.pierce_hit_limit = _lance.pierce_count
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("first", MUZZLE + Vector2(200.0, 0.0), 20.0),
		TargetCandidate.create("second", MUZZLE + Vector2(400.0, 0.0), 20.0),
	]

	var hits := _throw(_shots(), stats, enemies)

	assert_eq(hits.size(), 2)
	assert_true(hits[0].is_lance_first_target)
	assert_false(hits[1].is_lance_first_target)


## Schockfrost (Rang 3): Friert die Lanze einen ein, frieren Nachbarn im Umkreis 90 mit mindestens
## 50 % Kälte mit ein; weniger Kälte, weiter weg oder ein Nachbar eines Mitgefrorenen nicht.
func test_flash_freeze_freezes_chilled_neighbours_without_spreading() -> void:
	var flash := FlashFreezeEffect.new()
	flash.radius_px = 90.0
	flash.min_chill_percent = 50.0
	var target := _spawn(Vector2(500.0, 500.0))
	var chilled := _spawn(Vector2(560.0, 500.0))
	var cool := _spawn(Vector2(500.0, 560.0))
	var beyond := _spawn(Vector2(640.0, 500.0))
	chilled.conditions.chill.chill = 50.0
	cool.conditions.chill.chill = 40.0
	beyond.conditions.chill.chill = 80.0

	_apply(_lance_hit(target, _freezing_amount(), _mark([flash] as Array[AbilityUpgradeEffect])))

	assert_true(target.conditions.chill.is_frozen())
	assert_true(chilled.conditions.chill.is_frozen(), "50 % Kälte im Umkreis")
	assert_false(cool.conditions.chill.is_frozen(), "nur 40 % Kälte")
	assert_false(beyond.conditions.chill.is_frozen(), "Mitgefrorene lösen keinen Schockfrost aus")


## Splitterkette (Rang 3): Scherben zersplittern weitere Eingefrorene mit demselben Schaden,
## höchstens so viele je Lanze.
func test_shatter_chain_shatters_further_frozen_enemies_up_to_its_limit() -> void:
	var chain := ShatterChainEffect.new()
	chain.max_extra_shatters = 1
	var mark := _mark([chain] as Array[AbilityUpgradeEffect])
	var target := _spawn(Vector2(500.0, 500.0))
	var second := _spawn(Vector2(560.0, 500.0))
	var third := _spawn(Vector2(440.0, 500.0))
	_freeze_with(target, mark)
	_freeze_with(second, mark)
	_freeze_with(third, mark)

	_apply(_lance_hit(target, 100.0, mark))

	var shatters := 0
	for enemy: DungeonEnemy in [second, third]:
		if not enemy.conditions.chill.is_frozen():
			shatters += 1
	assert_eq(shatters, 1, "höchstens einer mehr je Lanze")
	assert_false(target.conditions.chill.is_frozen())
	var shard := 100.0 * _lance.shatter_damage_percent / 100.0
	assert_almost_eq(
		target.hp, ENEMY_HP - 100.0 - 2.0 * shard, TOLERANCE, "eigene und fremde Scherbe"
	)


## Ohne Splitterkette zersplittern Scherben niemanden (wie bisher).
func test_without_shatter_chain_shards_do_not_shatter() -> void:
	var mark := _mark([] as Array[AbilityUpgradeEffect])
	var target := _spawn(Vector2(500.0, 500.0))
	var second := _spawn(Vector2(560.0, 500.0))
	_freeze_with(target, mark)
	_freeze_with(second, mark)

	_apply(_lance_hit(target, 100.0, mark))

	assert_true(second.conditions.chill.is_frozen())


## Nachsetzen (Rang 3): Stirbt das erste Ziel innerhalb von 1 s, wird die laufende Abklingzeit um
## die Hälfte kürzer, einmal je Wurf; später nicht mehr.
func test_follow_up_halves_the_cooldown_when_the_first_target_dies_fast() -> void:
	var follow := FollowUpEffect.new()
	follow.window_ms = 1000.0
	follow.cooldown_percent = 50.0
	var stats := _stats([follow] as Array[AbilityUpgradeEffect])
	var shots := DungeonFireballShots.create(_fireball)
	var spell := FrostLanceStartSpell.create(shots, _lance)
	var target := TargetCandidate.create("target", MUZZLE + Vector2(200.0, 0.0), 20.0)
	_throw(shots, stats, [target] as Array[TargetCandidate])
	spell.get_cooldown().start_ms(4000.0)
	var none: Array[TargetCandidate] = []

	spell.plan_cast(0.0, MUZZLE, none, stats, DungeonConfig.NoTargetCooldown.PAUSE)

	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), 2000.0, TOLERANCE)
	spell.plan_cast(0.0, MUZZLE, none, stats, DungeonConfig.NoTargetCooldown.PAUSE)
	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), 2000.0, TOLERANCE, "einmal je Wurf")


func test_follow_up_watches_only_for_its_window() -> void:
	var follow_up := FrostLanceFollowUp.new()
	var target: Array[TargetCandidate] = [TargetCandidate.create("target", Vector2.ZERO)]
	follow_up.note_first_target("target", 1, 1000.0)

	assert_false(follow_up.advance(1100.0, target))
	assert_false(follow_up.advance(16.0, [] as Array[TargetCandidate]), "zu spät gestorben")
