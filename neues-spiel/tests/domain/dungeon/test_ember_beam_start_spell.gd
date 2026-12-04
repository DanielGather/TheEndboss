extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.2, Etappe 2): der Glutstrahl als Start-Zauber im
# Dungeon. Er haftet am nächsten Gegner in Reichweite, bleibt an ihm, heizt auf, trifft je Takt mit
# eigenem Krit-Wurf und macht die Figur langsamer, solange er brennt. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const FRAME_MS: float = 16.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const DAMAGE: float = 10.0

var _config: EmberBeamConfig
var _spell: EmberBeamStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberBeamConfig


func before_each() -> void:
	_spell = EmberBeamStartSpell.create(_config, 0)
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _stats(shape: BeamShape = BeamShape.new(), crit_chance: float = 0.0) -> EffectiveAbilityStats:
	var stats := EffectiveAbilityStats.create(
		DAMAGE,
		_config.base_cooldown_ms,
		_config.base_range_px,
		0.0,
		crit_chance,
		2.0,
		0.0,
		[AbilityProjectilePlan.create(0.0, 1.0)] as Array[AbilityProjectilePlan],
		0,
		0.0,
		1.0
	)
	stats.element = Element.Kind.FIRE
	stats.beam_shape = shape
	return stats


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


func _burn(
	frames: int, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for frame in frames:
		hits.append_array(_spell.channel(FRAME_MS, ORIGIN, enemies, stats, _rng))
	return hits


func test_it_never_casts_like_the_other_spells() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var target := _spell.plan_cast(
		1000.0, ORIGIN, enemies, _stats(), DungeonConfig.NoTargetCooldown.CONTINUE
	)

	assert_null(target)
	assert_eq(_spell.get_ability_id(), DungeonAbility.Id.EMBER_BEAM)
	assert_eq(_spell.get_source_id(), AbilityHit.SOURCE_EMBER_BEAM)


func test_it_hits_the_nearest_enemy_in_range_with_fire_at_once() -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("far", Vector2(300, 0)),
		_enemy("near", Vector2(100, 0)),
		_enemy("out", Vector2(500, 0))
	]

	var hits := _spell.channel(FRAME_MS, ORIGIN, enemies, _stats(), _rng)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, "near")
	assert_almost_eq(hits[0].amount, DAMAGE, 0.0001, "ohne Aufheizen der Schaden eines Takts")
	assert_eq(hits[0].element, Element.Kind.FIRE)
	assert_eq(hits[0].source_ability_id, AbilityHit.SOURCE_EMBER_BEAM)
	assert_eq(_spell.get_beam_ends(), PackedVector2Array([ORIGIN + Vector2(100, 0)]))


func test_it_stays_on_its_target_even_if_another_comes_closer() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("first", Vector2(200, 0))]
	_burn(10, enemies, _stats())
	enemies.append(_enemy("closer", Vector2(50, 0)))

	var hits := _burn(20, enemies, _stats())

	assert_false(hits.is_empty())
	for hit in hits:
		assert_eq(hit.target_id, "first")


func test_it_heats_up_on_the_same_target_and_starts_over_on_a_new_one() -> void:
	# Nach gut 1 s auf demselben Ziel +20 %; das neue Ziel beginnt wieder bei 0.
	var first: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var hits := _burn(70, first, _stats())
	assert_almost_eq(hits[hits.size() - 1].amount, DAMAGE * 1.2, 0.0001)

	var second: Array[TargetCandidate] = [_enemy("b", Vector2(100, 0))]
	var new_hits := _burn(10, second, _stats())

	assert_almost_eq(new_hits[0].amount, DAMAGE, 0.0001)


func test_the_tick_is_the_cooldown_of_the_stats() -> void:
	# Abklingzeitverringerung steckt in `cooldown_ms`: 120 statt 150 ms gibt mehr Takte.
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var normal := _burn(188, enemies, _stats()).size()
	_spell.stop()
	var faster_stats := _stats()
	faster_stats.cooldown_ms = 120.0

	var faster := _burn(188, enemies, faster_stats).size()

	assert_eq(normal, 1 + int(floor(187 * FRAME_MS / 150.0)))
	assert_eq(faster, 1 + int(floor(187 * FRAME_MS / 120.0)))


func test_every_tick_rolls_its_own_crit() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var hits := _burn(300, enemies, _stats(BeamShape.new(), 0.5))

	var crits := 0
	for hit in hits:
		crits += 1 if hit.is_crit else 0
	assert_gt(crits, 0)
	assert_lt(crits, hits.size())


func test_the_figure_is_slower_while_the_beam_burns() -> void:
	assert_eq(_spell.get_move_speed_factor(), 1.0, "vor dem ersten Ziel")
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_burn(1, enemies, _stats())

	assert_almost_eq(_spell.get_move_speed_factor(), 0.8, 0.0001)

	_burn(1, [] as Array[TargetCandidate], _stats())
	assert_eq(_spell.get_move_speed_factor(), 1.0, "ohne Ziel geht er aus")
	assert_true(_spell.get_beam_ends().is_empty())


func test_a_cast_starts_with_the_beam_and_every_full_second() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	_burn(1, enemies, _stats())
	assert_eq(_spell.take_started_casts(), 1)

	_burn(63, enemies, _stats())
	assert_eq(_spell.take_started_casts(), 1, "nach 1 s der zweite Wurf")
	assert_eq(_spell.take_started_casts(), 0)


func test_after_a_blink_a_whole_cast_is_critical() -> void:
	_spell = EmberBeamStartSpell.create(_config, 1)
	_spell.on_blink()
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var first_second := _burn(62, enemies, _stats())
	var next_second := _burn(62, enemies, _stats())

	for hit in first_second:
		assert_true(hit.is_crit)
	for hit in next_second:
		assert_false(hit.is_crit)


# Bündelung: Die Reichweite schrumpft (ein Gegner bei 350 ist mit 380 × 0,8 = 304 außer Reichweite).
func test_the_focus_rune_shortens_the_range() -> void:
	var shape := BeamShape.new()
	shape.range_factor = 0.8
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(350, 0))]

	assert_eq(_spell.channel(FRAME_MS, ORIGIN, enemies, _stats(shape), _rng).size(), 0)
	assert_almost_eq(EmberBeamStartSpell.get_range(_stats(shape)), 304.0, 0.001)


# Streulicht: Nebenstrahlen an die Gegner, die dem Ziel am nächsten sind, mit 40 % ohne Aufheizen.
func test_the_split_rune_hits_the_enemies_nearest_to_the_target() -> void:
	var shape := BeamShape.new()
	shape.split_count = 1
	shape.split_damage_percent = 40.0
	var enemies: Array[TargetCandidate] = [
		_enemy("main", Vector2(100, 0)),
		_enemy("beside", Vector2(150, 0)),
		_enemy("behind", Vector2(-150, 0)),
	]

	var hits := _burn(70, enemies, _stats(shape))

	var main_hits: Array[AbilityHit] = []
	var side_hits: Array[AbilityHit] = []
	for hit in hits:
		assert_ne(hit.target_id, "behind")
		if hit.target_id == "main":
			main_hits.append(hit)
		else:
			side_hits.append(hit)
	assert_eq(side_hits.size(), main_hits.size())
	assert_almost_eq(side_hits[side_hits.size() - 1].amount, DAMAGE * 0.4, 0.0001)
	assert_gt(main_hits[main_hits.size() - 1].amount, DAMAGE * 1.1, "nur das Ziel heizt auf")
	assert_eq(_spell.get_beam_ends().size(), 2)


# Nachbesserung 2 (PRD Zauber, Auslöser, Runenwörter 4.2/4.5): Für Auslöser je Treffer zählt je
# Wurf (Sekunde) nur der erste Takt am Ziel; alle übrigen Takte sind `is_minor_tick`. Der Schaden
# der Takte bleibt.
func test_only_the_first_tick_of_each_cast_counts_for_triggers() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var hits := _burn(190, enemies, _stats())

	var counted := 0
	for hit in hits:
		counted += 0 if hit.is_minor_tick else 1
	var casts := _spell.take_started_casts()
	# 190 Bilder zu 16 ms = 3040 ms: Würfe bei 0, 1000, 2000 und 3000 ms.
	assert_eq(casts, 4)
	assert_eq(counted, casts)
	assert_false(hits[0].is_minor_tick, "der erste Takt zählt")
	assert_eq(hits.size(), 1 + int(floor(189 * FRAME_MS / _config.base_cooldown_ms)))
