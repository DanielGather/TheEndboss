extends GutTest

# Neu (PRD Feuerball-Talentbaum 5, Rang 2): Versengen, Weitschuss und Rückstoß. Die Effekte tragen
# sich in die Summe ein, die Werte des Feuerballs nehmen sie mit, jeder Feuerball gibt sie an seine
# Treffer weiter: Weitschuss erhöht den Schaden nach der Flugstrecke, jeder Treffer trägt die
# Talente (Versengen), der direkte Treffer stößt in Flugrichtung (Rückstoß).


func _scorch() -> ScorchEffect:
	var effect := ScorchEffect.new()
	effect.duration_ms = 3000.0
	effect.damage_taken_percent = 10.0
	return effect


func _long_shot() -> LongShotEffect:
	var effect := LongShotEffect.new()
	effect.step_px = 150.0
	effect.percent_per_step = 10.0
	effect.max_percent = 40.0
	return effect


func _knockback(distance_px: float) -> KnockbackEffect:
	var effect := KnockbackEffect.new()
	effect.distance_px = distance_px
	return effect


func _talents(effects: Array[AbilityUpgradeEffect]) -> FireballTalents:
	return AbilityEffectTally.from_effects(effects).fireball_talents


func _stats_with(talent_effects: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[],
		null,
		talent_effects
	)


## Ein Feuerball nach rechts mit 100 Schaden, der `distance_px` geflogen ist, als er trifft.
func _strike(
	talents: FireballTalents, distance_px: float, explosion_radius: float = 0.0
) -> CrowdStrike:
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 500.0, DamageRoll.create(100.0, false))
	flight.talents = talents
	flight.explosion_radius = explosion_radius
	flight.explosion_damage_multiplier = 0.5
	flight.position = Vector2(distance_px, 0.0)
	flight.traveled_px = distance_px
	var candidates: Array[TargetCandidate] = [
		TargetCandidate.create("1", Vector2(distance_px, 0.0), 10.0),
		TargetCandidate.create("2", Vector2(distance_px + 20.0, 0.0), 10.0),
	]
	return flight.strike_crowd(candidates, 8.0)


func test_without_talents_nothing_is_set() -> void:
	var talents := FireballTalents.new()

	assert_false(talents.has_scorch())
	assert_eq(talents.get_long_shot_factor(5000.0), 1.0)
	assert_eq(talents.knockback_px, 0.0)


func test_long_shot_adds_ten_percent_per_full_150_px_up_to_40_percent() -> void:
	var talents := _talents([_long_shot()] as Array[AbilityUpgradeEffect])

	assert_eq(talents.get_long_shot_factor(0.0), 1.0)
	assert_eq(talents.get_long_shot_factor(149.0), 1.0)
	assert_almost_eq(talents.get_long_shot_factor(150.0), 1.1, 0.0001)
	assert_almost_eq(talents.get_long_shot_factor(450.0), 1.3, 0.0001)
	assert_almost_eq(talents.get_long_shot_factor(5000.0), 1.4, 0.0001, "Obergrenze")


func test_the_effects_go_into_the_talents_of_the_fireball_stats() -> void:
	var stats := _stats_with(
		[_scorch(), _long_shot(), _knockback(50.0)] as Array[AbilityUpgradeEffect]
	)

	assert_eq(stats.talents.scorch_duration_ms, 3000.0)
	assert_eq(stats.talents.scorch_damage_taken_percent, 10.0)
	assert_eq(stats.talents.long_shot_step_px, 150.0)
	assert_eq(stats.talents.knockback_px, 50.0)


func test_the_volley_hands_the_talents_to_every_fireball() -> void:
	var stats := _stats_with([_knockback(50.0)] as Array[AbilityUpgradeEffect])

	var flights := FireballVolley.launch(stats, 0.0, Vector2.ZERO, RandomNumberGenerator.new())

	assert_eq(flights[0].talents.knockback_px, 50.0)
	assert_eq(flights[0].max_range_px, stats.range_px, "Wende des Bumerangs")


func test_long_shot_raises_the_hit_and_its_explosion_by_the_flight_distance() -> void:
	var strike := _strike(_talents([_long_shot()] as Array[AbilityUpgradeEffect]), 300.0, 50.0)

	assert_almost_eq(strike.hits[0].amount, 120.0, 0.0001, "300 px = 2 Stufen")
	assert_almost_eq(strike.hits[1].amount, 60.0, 0.0001, "Explosion: die Hälfte davon")


func test_every_hit_carries_the_talents_and_only_the_direct_hit_pushes() -> void:
	var talents := _talents([_scorch(), _knockback(50.0)] as Array[AbilityUpgradeEffect])

	var strike := _strike(talents, 100.0, 50.0)

	assert_eq(strike.hits.size(), 2)
	assert_eq(strike.hits[0].talents, talents)
	assert_eq(strike.hits[1].talents, talents)
	assert_eq(strike.hits[0].push, Vector2(50.0, 0.0), "in Flugrichtung")
	assert_eq(strike.hits[1].push, Vector2.ZERO)


func test_a_fireball_without_talents_hits_as_before() -> void:
	var strike := _strike(null, 600.0)

	assert_eq(strike.hits[0].amount, 100.0)
	assert_null(strike.hits[0].talents)
	assert_eq(strike.hits[0].push, Vector2.ZERO)


func test_the_effects_check_themselves() -> void:
	var broken_scorch := _scorch()
	broken_scorch.duration_ms = 0.0
	var broken_long_shot := _long_shot()
	broken_long_shot.step_px = 0.0

	assert_eq(_scorch().validate(), [] as Array[String])
	assert_eq(_long_shot().validate(), [] as Array[String])
	assert_eq(_knockback(50.0).validate(), [] as Array[String])
	assert_false(broken_scorch.validate().is_empty())
	assert_false(broken_long_shot.validate().is_empty())
	assert_false(_knockback(0.0).validate().is_empty())


func test_the_strength_texts_name_the_values() -> void:
	var texts := UpgradeStrengthTexts.new()

	assert_eq(_scorch().describe_strength(texts), "Getroffene Gegner nehmen 3 s lang +10 % Schaden")
	assert_eq(
		_long_shot().describe_strength(texts), "+10 % Schaden je 150 px Flug, höchstens +40 %"
	)
	assert_eq(_knockback(50.0).describe_strength(texts), "Stößt Gegner 50 px zurück")
