extends GutTest

# Neu (PRD Talentbäume der Zauber 6, Etappe 6): die Pulsschlag-Talente der Ränge 6 und 8 im Dungeon
# (Nachdruck, Glutstau, Zähes Feuer, Standhaft, Letzter Schlag) und das Festhalten des Schwarzen
# Lochs an einem echten Gegner. Die erwarteten Werte kommen aus den Feldern der Effekte und der
# echten Config des Pulsschlags.

const CONFIG_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ATTACK_DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001

var _config: PulseConfig
var _content: DungeonContent


func before_all() -> void:
	_config = load(CONFIG_PATH) as PulseConfig
	_content = load(CONTENT_PATH) as DungeonContent


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(ATTACK_DAMAGE, 0.0, 2.0, 0.0, 0.0, ATTACK_DAMAGE),
		[] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _center_damage() -> float:
	return ATTACK_DAMAGE * _config.base_damage_factor


## `count` Gegner in der Mitte der Figur.
func _crowd(count: int) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2.ZERO, 0.0))
	return enemies


## Nachdruck (Rang 6): Jeder Treffer verlangsamt; am Gegner gilt die Verlangsamung für die Dauer.
func test_pressure_slows_every_hit_enemy() -> void:
	var pressure := PulseSlowEffect.new()
	pressure.slow_percent = 20.0
	pressure.duration_ms = 1500.0

	var hits := PulseStartSpell.create(_config, 0).strike(
		_stats([pressure] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "", _crowd(1), _rng()
	)
	var marks := EnemyTalentMarks.new()
	marks.on_pulse_hit(hits[0])

	assert_eq(
		[hits[0].slow_percent, hits[0].slow_ms], [pressure.slow_percent, pressure.duration_ms]
	)
	assert_almost_eq(marks.get_speed_factor(), 1.0 - pressure.slow_percent / 100.0, TOLERANCE)
	marks.advance(pressure.duration_ms)
	assert_eq(marks.get_speed_factor(), 1.0)


## Eine stärkere Verlangsamung (Gegenwind des Feuerballs) bleibt; Nachdruck überschreibt sie nicht.
func test_pressure_keeps_a_stronger_slow() -> void:
	var marks := EnemyTalentMarks.new()
	marks.slow_percent = 40.0
	marks.slow_remaining_ms = 1000.0
	var hit := AbilityHit.create("e", 1.0)
	hit.slow_percent = 20.0
	hit.slow_ms = 1500.0

	marks.on_pulse_hit(hit)

	assert_almost_eq(marks.get_speed_factor(), 0.6, TOLERANCE)


## Glutstau (Rang 6): Jeder Puls ohne Treffer macht den nächsten stärker, bis zur Obergrenze; der
## nächste Puls mit Treffern verbraucht den Zuschlag.
func test_ember_buildup_strengthens_the_pulse_after_empty_ones() -> void:
	var buildup := EmberBuildupEffect.new()
	buildup.percent_per_miss = 15.0
	buildup.max_percent = 45.0
	var stats := _stats([buildup] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)

	spell.strike(stats, Vector2.ZERO, "", _crowd(0), _rng())
	var after_one := spell.strike(stats, Vector2.ZERO, "", _crowd(1), _rng())
	for _miss in 4:
		spell.strike(stats, Vector2.ZERO, "", _crowd(0), _rng())
	var after_four := spell.strike(stats, Vector2.ZERO, "", _crowd(1), _rng())
	var next := spell.strike(stats, Vector2.ZERO, "", _crowd(1), _rng())

	assert_almost_eq(
		after_one[0].amount, _center_damage() * (1.0 + buildup.percent_per_miss / 100.0), TOLERANCE
	)
	assert_almost_eq(
		after_four[0].amount, _center_damage() * (1.0 + buildup.max_percent / 100.0), TOLERANCE
	)
	assert_almost_eq(next[0].amount, _center_damage(), TOLERANCE)


## Zähes Feuer (Rang 6): Jeder getroffene Gegner heilt einen Anteil des Lebens, höchstens die
## Obergrenze je Puls; abgeholt wird die Heilung einmal.
func test_tough_fire_heals_per_hit_enemy_up_to_its_limit() -> void:
	var tough := ToughFireEffect.new()
	tough.heal_percent_per_enemy = 0.2
	tough.max_heal_percent = 2.0
	var stats := _stats([tough] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)

	spell.strike(stats, Vector2.ZERO, "", _crowd(3), _rng())
	var three := spell.take_heal_percent()
	spell.strike(stats, Vector2.ZERO, "", _crowd(30), _rng())
	var thirty := spell.take_heal_percent()

	assert_almost_eq(three, 3.0 * tough.heal_percent_per_enemy, TOLERANCE)
	assert_almost_eq(thirty, tough.max_heal_percent, TOLERANCE)
	assert_eq(spell.take_heal_percent(), 0.0)
	spell.strike(_stats([] as Array[AbilityUpgradeEffect]), Vector2.ZERO, "", _crowd(3), _rng())
	assert_eq(spell.take_heal_percent(), 0.0, "ohne das Talent keine Heilung")


## Standhaft (Rang 8): je Gegner im Radius weniger Schaden an der Figur, höchstens die Obergrenze;
## Gegner außerhalb zählen nicht.
func test_steadfast_reduces_the_damage_taken_per_enemy_in_the_radius() -> void:
	var steadfast := SteadfastEffect.new()
	steadfast.percent_per_enemy = 2.0
	steadfast.max_percent = 20.0
	var stats := _stats([steadfast] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)
	var three_and_far := _crowd(3)
	three_and_far.append(
		TargetCandidate.create("far", Vector2(_config.base_radius_px + 50.0, 0.0), 0.0)
	)

	assert_almost_eq(
		spell.get_damage_taken_factor(stats, Vector2.ZERO, three_and_far),
		1.0 - 3.0 * steadfast.percent_per_enemy / 100.0,
		TOLERANCE
	)
	assert_almost_eq(
		spell.get_damage_taken_factor(stats, Vector2.ZERO, _crowd(25)),
		1.0 - steadfast.max_percent / 100.0,
		TOLERANCE
	)
	assert_eq(
		spell.get_damage_taken_factor(
			_stats([] as Array[AbilityUpgradeEffect]), Vector2.ZERO, _crowd(5)
		),
		1.0
	)


## Letzter Schlag (Rang 8): Unter der Schwelle pulst der Zauber um den Anteil schneller (die
## Abklingzeit geteilt durch 1 + Anteil); an der Schwelle nicht.
func test_last_strike_pulses_faster_below_the_threshold() -> void:
	var last_strike := LastStrikeEffect.new()
	last_strike.hp_percent = 35.0
	last_strike.speed_percent = 25.0
	var stats := _stats([last_strike] as Array[AbilityUpgradeEffect])
	var spell := PulseStartSpell.create(_config, 0)
	var threshold := last_strike.hp_percent / 100.0

	assert_almost_eq(
		spell.adapt(stats, threshold - 0.01).cooldown_ms,
		stats.cooldown_ms / (1.0 + last_strike.speed_percent / 100.0),
		TOLERANCE
	)
	assert_eq(spell.adapt(stats, threshold).cooldown_ms, stats.cooldown_ms)
	assert_eq(
		spell.adapt(_stats([] as Array[AbilityUpgradeEffect]), 0.1).cooldown_ms, stats.cooldown_ms
	)


## Am echten Gegner: Der Mittelschlag des Schwarzen Lochs hält ihn fest (er läuft nicht), danach
## läuft er wieder; Nachdruck verlangsamt ihn über den `DungeonHitApplier`.
func test_a_held_enemy_does_not_move_until_the_hold_ends() -> void:
	var horde := EnemyHorde.new()
	var applier := DungeonHitApplier.create(
		horde, HitNumberDisplay.new(), LifestealBudget.new(), _content
	)
	var run := DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = 100000.0
	var enemy := horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng())
	enemy.has_entered_world = true
	var hit := AbilityHit.create(str(enemy.id), 1.0)
	hit.hold_ms = 500.0
	hit.slow_percent = 20.0
	hit.slow_ms = 1500.0

	applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 2500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		UnlockedAbilities.create(_content.abilities, UpgradeLimits.new()),
		run
	)
	var held_at := enemy.position
	enemy.move(100.0, Vector2(900.0, 500.0), Vector2(5000.0, 5000.0), 0.0)

	assert_eq(enemy.position, held_at)
	assert_false(enemy.is_moving)
	enemy.advance_conditions(hit.hold_ms)
	enemy.move(100.0, Vector2(900.0, 500.0), Vector2(5000.0, 5000.0), 0.0)
	assert_ne(enemy.position, held_at)
	assert_almost_eq(enemy.marks.get_speed_factor(), 1.0 - hit.slow_percent / 100.0, TOLERANCE)
