extends GutTest

# Neu (PRD Talentbäume der Zauber 7.4, Etappe 12): die Formen der Runenmine (Springmine,
# Glyphenkreis, Zeitbombe), ihre Vertiefungen (Doppelsprung, Runenzirkel, Pechfalle) und
# Meisterkarten (Bombardement, Glyphenbann, Zweitzündung). Die erwarteten Werte kommen aus den
# Feldern der Effekte (Startwerte des PRD) und der echten Config der Runenmine.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const ATTACK_DAMAGE: float = 10.0
const ENEMY_RADIUS: float = 10.0
const FRAME_MS: float = 50.0
const TOLERANCE: float = 0.0001

var _config: RuneMineConfig
var _spell: RuneMineStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as RuneMineConfig


func before_each() -> void:
	_spell = RuneMineStartSpell.create(_config, 0)
	_spell.is_main = true
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE)
	return AbilityStats.compute(
		_config, character, [] as Array[AbilityUpgradeEffect], null, talents
	)


func _enemy(id: String, at: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, at, ENEMY_RADIUS)


func _full() -> float:
	return ATTACK_DAMAGE * _config.base_damage_factor


func _lay(
	at: Vector2, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	return _spell.strike(stats, at, "", enemies, _rng)


## Bilder, bis die Runenmine trifft (höchstens `max_frames`); alle Treffer mit Schaden.
func _run_until_hit(enemies: Array[TargetCandidate], max_frames: int = 200) -> Array[AbilityHit]:
	for _frame in max_frames:
		var hits: Array[AbilityHit] = []
		for hit in _spell.advance_ground(FRAME_MS, enemies):
			if hit.amount > 0.0:
				hits.append(hit)
		if not hits.is_empty():
			return hits
	return [] as Array[AbilityHit]


func _amount_on(hits: Array[AbilityHit], target_id: String) -> float:
	var total := 0.0
	for hit in hits:
		if hit.target_id == target_id:
			total += hit.amount
	return total


## Springmine: Eine scharfe Mine springt (ab dem Bild nach dem Scharfwerden) den nächsten Gegner im
## Umkreis 160 an (300 px/s) und explodiert an ihm; einen Gegner weiter weg springt sie nicht an.
func test_a_leaping_mine_jumps_at_the_nearest_enemy() -> void:
	var leaping := LeapingMineEffect.new()
	var stats := _stats([leaping] as Array[AbilityUpgradeEffect])
	var far: Array[TargetCandidate] = [_enemy("far", Vector2(leaping.radius_px + 20.0, 0))]
	_lay(Vector2.ZERO, far, stats)
	_spell.advance_ground(_config.arm_ms + 500.0, far)
	assert_eq(_spell.get_mines()[0].position, Vector2.ZERO, "zu weit: sie bleibt liegen")
	before_each()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(150, 0))]
	_lay(Vector2.ZERO, enemies, stats)
	_spell.advance_ground(_config.arm_ms, enemies)
	_spell.advance_ground(100.0, enemies)
	assert_almost_eq(_spell.get_mines()[0].position.x, leaping.speed_px * 0.1, TOLERANCE)

	var hits := _run_until_hit(enemies)

	assert_almost_eq(_amount_on(hits, "a"), _full(), TOLERANCE)


## Glyphenkreis: Jedes fünfte Legen des Hauptzaubers legt vier kleine Minen im Abstand 70 mit 40 %
## und Umkreis 60; sie zählen nicht zur Höchstzahl, haben aber eine eigene Grenze von 8.
func test_the_glyph_ring_lays_small_mines_every_fifth_time() -> void:
	var ring := GlyphRingEffect.new()
	var stats := _stats([ring] as Array[AbilityUpgradeEffect])
	var none: Array[TargetCandidate] = []
	for index in ring.every_nth - 1:
		_lay(Vector2(1000.0 * index, 0.0), none, stats)
	assert_eq(_spell.get_mines().size(), ring.every_nth - 1)

	_lay(Vector2(0, 2000), none, stats)

	var mines := _spell.get_mines()
	assert_eq(mines.size(), ring.every_nth + ring.count)
	var small := mines[-1]
	assert_eq(small.group, RuneMineTalentState.GROUP_RING)
	assert_almost_eq(small.position.distance_to(Vector2(0, 2000)), ring.distance_px, TOLERANCE)
	assert_almost_eq(small.radius_px, ring.radius_px, TOLERANCE)
	assert_almost_eq(small.damage_roll.damage, _full() * ring.damage_percent / 100.0, TOLERANCE)
	for index in ring.every_nth * 2:
		_lay(Vector2(5000.0 + 1000.0 * index, 0.0), none, stats)
	var smalls := 0
	for mine in _spell.get_mines():
		if mine.group == RuneMineTalentState.GROUP_RING:
			smalls += 1
	assert_eq(smalls, ring.max_mines, "höchstens 8 kleine Minen")


## Der ausgelöste Zweitzauber legt nur eine Mine, ohne Ring; Runenzirkel legt den Ring jedes dritte
## Mal.
func test_the_bound_mine_lays_no_ring_and_the_rune_circle_lays_it_more_often() -> void:
	var ring := GlyphRingEffect.new()
	var circle := RuneCircleEffect.new()
	var none: Array[TargetCandidate] = []
	_spell.is_main = false
	for index in ring.every_nth:
		_lay(Vector2(1000.0 * index, 0.0), none, _stats([ring] as Array[AbilityUpgradeEffect]))
	assert_eq(_spell.get_mines().size(), ring.every_nth)
	before_each()
	var stats := _stats([ring, circle] as Array[AbilityUpgradeEffect])
	for index in circle.every_nth:
		_lay(Vector2(1000.0 * index, 0.0), none, stats)
	assert_eq(_spell.get_mines().size(), circle.every_nth + ring.count)


## Zeitbombe: Berührung zündet nicht; nach 3 s zündet sie mit 250 %. Die Kettenzündung einer anderen
## Mine zündet sie früher.
func test_a_time_bomb_ignores_touch_and_goes_off_after_its_fuse() -> void:
	var bomb := TimeBombEffect.new()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(10, 0))]
	_lay(Vector2.ZERO, enemies, _stats([bomb] as Array[AbilityUpgradeEffect]))
	assert_true(
		_spell.advance_ground(bomb.fuse_ms - 1.0, enemies).is_empty(), "Berührung zündet nicht"
	)

	var hits := _spell.advance_ground(1.0, enemies)

	assert_almost_eq(_amount_on(hits, "a"), _full() * bomb.damage_percent / 100.0, TOLERANCE)


func test_a_chain_fuse_sets_a_time_bomb_off_early() -> void:
	var bomb := TimeBombEffect.new()
	var chain := ChainFuseEffect.new()
	chain.radius_px = 150.0
	chain.bonus_percent = 0.0
	var stats := _stats([bomb, chain] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(0, 50))]
	_lay(Vector2.ZERO, enemies, stats)
	_spell.advance_ground(1000.0, enemies)
	_lay(Vector2(100, 0), enemies, stats)

	var hits := _spell.advance_ground(bomb.fuse_ms - 1000.0, enemies)

	assert_true(_spell.get_mines().is_empty(), "die zweite ging mit der ersten hoch")
	assert_eq(hits.size(), 2)


## Doppelsprung: Nach der Explosion springt die Mine zum nächsten anderen Gegner im Umkreis 160 und
## explodiert dort mit 60 %, nach der Zeit des Sprungs (Abstand / 300 px/s); nur einmal.
func test_double_leap_jumps_on_to_the_next_enemy() -> void:
	var leaping := LeapingMineEffect.new()
	var double_leap := DoubleLeapEffect.new()
	var stats := _stats([leaping, double_leap] as Array[AbilityUpgradeEffect])
	var next_at := Vector2(_config.explosion_radius_px + 40.0, 0)
	var enemies: Array[TargetCandidate] = [
		_enemy("toucher", Vector2(10, 0)), _enemy("next", next_at)
	]
	_lay(Vector2.ZERO, enemies, stats)
	var first := _spell.advance_ground(_config.arm_ms, enemies)
	assert_almost_eq(_amount_on(first, "toucher"), _full(), TOLERANCE)
	assert_eq(_amount_on(first, "next"), 0.0)

	var jump_ms := next_at.length() / leaping.speed_px * 1000.0
	assert_eq(_amount_on(_spell.advance_ground(jump_ms - 10.0, enemies), "next"), 0.0)
	var second := _spell.advance_ground(10.0, enemies)

	var expected := _full() * double_leap.damage_percent / 100.0
	assert_almost_eq(_amount_on(second, "next"), expected, TOLERANCE)
	assert_true(_run_until_hit(enemies, 40).is_empty(), "kein dritter Sprung")


## Pechfalle: Gegner im Umkreis einer tickenden Zeitbombe sind 30 % langsamer (Treffer ohne
## Schaden); weiter weg nicht.
func test_tar_trap_slows_enemies_around_a_ticking_bomb() -> void:
	var bomb := TimeBombEffect.new()
	var tar := TarTrapEffect.new()
	var enemies: Array[TargetCandidate] = [
		_enemy("in", Vector2(80, 0)), _enemy("out", Vector2(_config.explosion_radius_px + 30.0, 0))
	]
	_lay(Vector2.ZERO, enemies, _stats([bomb, tar] as Array[AbilityUpgradeEffect]))

	var hits := _spell.advance_ground(FRAME_MS, enemies)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "in")
	assert_eq(
		[hits[0].amount, hits[0].slow_percent, hits[0].slow_ms],
		[0.0, tar.slow_percent, tar.memory_ms]
	)


## Bombardement: Beim ersten Sprung teilt sich die Mine in zwei, die verschiedene Gegner anspringen,
## je mit 60 % (Stufe 2: 80 %); mit nur einem Gegner springt sie ungeteilt.
func test_bombardment_splits_a_leaping_mine_between_two_enemies() -> void:
	var leaping := LeapingMineEffect.new()
	var bombardment := BombardmentEffect.new()
	var stats := _stats([leaping, bombardment] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(100, 0)), _enemy("b", Vector2(-120, 0))
	]
	_lay(Vector2.ZERO, enemies, stats)
	_spell.advance_ground(_config.arm_ms, enemies)
	_spell.advance_ground(FRAME_MS, enemies)
	assert_eq(_spell.get_mines().size(), 2, "sie hat sich geteilt")

	var hits: Array[AbilityHit] = []
	for _frame in 40:
		hits.append_array(_spell.advance_ground(FRAME_MS, enemies))
	var expected := _full() * bombardment.damage_percent / 100.0
	assert_almost_eq(_amount_on(hits, "a"), expected, TOLERANCE)
	assert_almost_eq(_amount_on(hits, "b"), expected, TOLERANCE)
	before_each()
	var alone: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_lay(Vector2.ZERO, alone, stats)
	_spell.advance_ground(_config.arm_ms, alone)
	_spell.advance_ground(FRAME_MS, alone)
	assert_eq(_spell.get_mines().size(), 1)
	assert_almost_eq(_amount_on(_run_until_hit(alone), "a"), _full(), TOLERANCE)


## Glyphenbann: Gegner im Inneren eines ganzen Rings stehen still (Treffer ohne Schaden), bis eine
## Mine des Rings zündet, höchstens 2 s. Stufe 2: Die kleinen Minen machen 60 %.
func test_glyph_ban_holds_enemies_inside_a_whole_ring() -> void:
	var ring := GlyphRingEffect.new()
	var ban := GlyphBanEffect.new()
	var stats := _stats([ring, ban] as Array[AbilityUpgradeEffect])
	var center := Vector2(0, 2000)
	var inside: Array[TargetCandidate] = [_enemy("in", center + Vector2(0, 0))]
	for index in ring.every_nth - 1:
		_lay(Vector2(1000.0 * index, 0.0), inside, stats)
	_lay(center, inside, stats)

	var hits := _spell.advance_ground(FRAME_MS, inside)
	assert_eq(hits.size(), 1)
	assert_eq([hits[0].amount, hits[0].hold_ms], [0.0, ban.step_ms])
	assert_true(_spell.advance_ground(ban.max_hold_ms, inside).size() > 0)
	assert_true(_spell.advance_ground(FRAME_MS, inside).is_empty(), "nach 2 s nicht mehr")

	var strong := GlyphBanEffect.new()
	strong.ring_damage_percent = 60.0
	var tally := AbilityEffectTally.from_effects([ring, strong] as Array[AbilityUpgradeEffect])
	assert_eq(tally.mine_talents.ring_damage_percent, 60.0)


## Glyphenbann endet, wenn eine Mine des Rings zündet.
func test_glyph_ban_ends_when_a_ring_mine_goes_off() -> void:
	var ring := GlyphRingEffect.new()
	var ban := GlyphBanEffect.new()
	var stats := _stats([ring, ban] as Array[AbilityUpgradeEffect])
	var center := Vector2(0, 2000)
	var none: Array[TargetCandidate] = []
	for index in ring.every_nth - 1:
		_lay(Vector2(1000.0 * index, 0.0), none, stats)
	_lay(center, none, stats)
	var toucher := _enemy("t", center + Vector2(ring.distance_px, 0))
	var inside := _enemy("in", center)
	var held := _spell.advance_ground(FRAME_MS, [inside] as Array[TargetCandidate])
	assert_eq(held.size(), 1, "der ganze Ring hält")
	_spell.advance_ground(_config.arm_ms, [toucher, inside] as Array[TargetCandidate])

	var hits := _spell.advance_ground(FRAME_MS, [inside] as Array[TargetCandidate])

	assert_true(hits.is_empty(), "der Ring ist gebrochen")


## Zweitzündung: Nach der Explosion legt die Zeitbombe am selben Ort einmal eine neue mit 50 %
## (Stufe 2: 100 %), die wieder nach 3 s zündet und keine weitere legt.
func test_second_ignition_lays_one_new_bomb() -> void:
	var bomb := TimeBombEffect.new()
	var second := SecondIgnitionEffect.new()
	var stats := _stats([bomb, second] as Array[AbilityUpgradeEffect])
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(10, 0))]
	_lay(Vector2.ZERO, enemies, stats)
	_spell.advance_ground(bomb.fuse_ms, enemies)
	assert_eq(_spell.get_mines().size(), 1, "eine neue Bombe liegt")
	assert_eq(_spell.get_mines()[0].group, RuneMineTalentState.GROUP_FREE)

	var hits := _spell.advance_ground(bomb.fuse_ms, enemies)

	var expected := _full() * bomb.damage_percent / 100.0 * second.damage_percent / 100.0
	assert_almost_eq(_amount_on(hits, "a"), expected, TOLERANCE)
	assert_true(_spell.get_mines().is_empty(), "keine dritte")
