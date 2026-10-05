extends GutTest

# Portiert aus fireball.behavior.test.ts (TheIdle), "rollFireballDamage", 3 Tests in der Reihenfolge
# der Referenz. Dahinter Zusätze für die Eigenheiten von Godot.
#
# Unterschiede zur Referenz: Die Zufallsquelle ist ein `RandomNumberGenerator` mit festem Seed statt
# `() => 0.5`. Eine Zufallszahl lässt sich dort nicht vorgeben, deshalb (PATTERNS Abschnitt 15):
# - Die Grenzfälle prüft `resolve_damage` mit dem Wurf direkt (der reine Kern).
# - Die ported Tests nutzen Seeds, deren erster Wurf (vorher mit einem Einmal-Skript abgelesen) in
#   den gewünschten Bereich fällt:
#     Seed 14: 0,9965 (die "0.99" der Referenz), danach 0,584.
#     Seed 28: 0,0386, danach 0,9845.
#     Seed  3: 0,4995 (knapp unter 0,5), danach 0,715.
# - Mit Krit-Chance 1 (oder 0) hängt das Ergebnis nicht vom Wurf ab; deshalb laufen diese Tests
#   über viele Würfe einer Folge und nicht über einen einzelnen.
#
# `RandomNumberGenerator.randf()` liefert Werte in [0, 1] (nicht [0, 1) wie `Math.random()`): Bei
# 100 % Krit-Chance darf auch ein Wurf von genau 1,0 kein Fehlschlag sein (Regression: 100 % Krit
# muss JEDEN Treffer verstärken).

const BASE_DAMAGE: float = 10.0
const DRAWS: int = 1000


func _stats(crit_chance: float, crit_damage: float = 2.0) -> FireballCombatStats:
	return FireballCombatStats.create(BASE_DAMAGE, crit_chance, crit_damage, 0.0)


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


# rollFireballDamage (Portierung)


func test_it_deals_plain_attack_damage_when_the_crit_roll_fails() -> void:
	# Seed 14: erster Wurf 0,9965, bei 50 % Chance ein Fehlschlag.
	var damage_roll := FireballDamage.roll_fireball_damage(_stats(0.5), _seeded(14))

	assert_eq(damage_roll.damage, 10.0)
	assert_false(damage_roll.is_crit)


func test_it_deals_attack_damage_times_crit_damage_when_the_crit_roll_succeeds() -> void:
	# 100 % Krit-Chance muss JEDEN Treffer verdoppeln (die Regression, die dieser Test abdeckt).
	# Seed 14: erster Wurf 0,9965 (die "0.99" der Referenz).
	var first_roll := FireballDamage.roll_fireball_damage(_stats(1.0, 2.0), _seeded(14))
	assert_eq(first_roll.damage, 20.0)
	assert_true(first_roll.is_crit)

	var rng := _seeded(14)
	for draw in DRAWS:
		var damage_roll := FireballDamage.roll_fireball_damage(_stats(1.0, 2.0), rng)
		assert_true(damage_roll.is_crit, "Wurf %d" % draw)
		assert_eq(damage_roll.damage, 20.0, "Wurf %d" % draw)


func test_it_never_crits_when_crit_chance_is_0_regardless_of_the_roll() -> void:
	# Seed 28: erster Wurf 0,0386, der kleinste Bereich, in dem ein Krit noch möglich wäre.
	var low_roll := FireballDamage.roll_fireball_damage(_stats(0.0), _seeded(28))
	assert_false(low_roll.is_crit)

	var rng := _seeded(28)
	for draw in DRAWS:
		assert_false(
			FireballDamage.roll_fireball_damage(_stats(0.0), rng).is_crit, "Wurf %d" % draw
		)
	assert_false(FireballDamage.resolve_damage(_stats(0.0), 0.0).is_crit, "Wurf genau 0")


# Zusätze: der reine Kern (Wurf -> Ergebnis)


func test_a_roll_below_the_crit_chance_crits_one_at_or_above_it_does_not() -> void:
	# Die Referenz vergleicht mit `<`: Bei 50 % ist 0,4999 ein Krit, 0,5 schon nicht mehr.
	assert_true(FireballDamage.resolve_damage(_stats(0.5), 0.4999).is_crit)
	assert_false(FireballDamage.resolve_damage(_stats(0.5), 0.5).is_crit)
	assert_false(FireballDamage.resolve_damage(_stats(0.5), 0.5001).is_crit)


func test_a_roll_of_exactly_one_still_crits_at_100_percent() -> void:
	# `randf()` kann 1,0 liefern; bei 100 % darf das kein Fehlschlag sein.
	var damage_roll := FireballDamage.resolve_damage(_stats(1.0, 2.0), 1.0)

	assert_true(damage_roll.is_crit)
	assert_eq(damage_roll.damage, 20.0)


func test_the_crit_factor_is_the_crit_damage_stat_not_a_fixed_two() -> void:
	# Basis-Krit-Schaden der Charakterwerte ist 2,0 (200 %); mit 3,5 wird es 35.
	var damage_roll := FireballDamage.resolve_damage(_stats(1.0, 3.5), 0.0)

	assert_eq(damage_roll.damage, 35.0)


func test_the_plain_damage_is_the_attack_damage_stat() -> void:
	var weak := FireballCombatStats.create(1.5, 0.0, 2.0, 0.0)
	var strong := FireballCombatStats.create(12.25, 0.0, 2.0, 0.0)

	assert_eq(FireballDamage.resolve_damage(weak, 0.9).damage, 1.5)
	assert_eq(FireballDamage.resolve_damage(strong, 0.9).damage, 12.25)


func test_a_crit_multiplies_the_attack_damage_not_a_fixed_amount() -> void:
	var stats := FireballCombatStats.create(1.5, 1.0, 2.0, 0.0)

	assert_eq(FireballDamage.resolve_damage(stats, 0.0).damage, 3.0)


# Zusätze: der Generator


func test_a_roll_uses_exactly_one_random_number() -> void:
	# Ändert sich die Zahl der Würfe pro Treffer, ändern sich die Ergebnisse aller Folgen: Zwei
	# Treffer hintereinander verbrauchen so viele Würfe wie zwei `randf()` (Seed 28: 0,0386 dann
	# 0,9845 bei 50 %: Krit, kein Krit).
	var rng := _seeded(28)
	var twin := _seeded(28)

	var first := FireballDamage.roll_fireball_damage(_stats(0.5), rng)
	var second := FireballDamage.roll_fireball_damage(_stats(0.5), rng)

	assert_true(first.is_crit, "erster Wurf 0,0386")
	assert_false(second.is_crit, "zweiter Wurf 0,9845")
	twin.randf()
	twin.randf()
	assert_eq(rng.randf(), twin.randf(), "danach stehen beide Generatoren gleich")


func test_a_seed_just_below_the_chance_crits_and_the_same_seed_with_less_chance_does_not() -> void:
	# Seed 3: erster Wurf 0,4995.
	assert_true(FireballDamage.roll_fireball_damage(_stats(0.5), _seeded(3)).is_crit)
	assert_false(FireballDamage.roll_fireball_damage(_stats(0.4), _seeded(3)).is_crit)


func test_the_share_of_crits_follows_the_crit_chance_over_many_rolls() -> void:
	# Eigenschaft über eine feste Folge (deterministisch): 25 % Chance, 10 000 Würfe.
	var rng := _seeded(7)
	var crits := 0
	for draw in 10000:
		if FireballDamage.roll_fireball_damage(_stats(0.25), rng).is_crit:
			crits += 1

	assert_almost_eq(crits / 10000.0, 0.25, 0.02)
