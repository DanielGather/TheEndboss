extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.3, 3.4, 3.7, 3.8 und 11): die
# Spielwerte von Seelenflut, Seelen-Paar, Flut in Ernte II, Berserker und Abstandsregel. Die Werte
# sind die des PRD; die erste Flut kommt eine volle Abklingzeit nach Beginn von Phase 3 (in Etappe 6
# festgelegt). Kaputte Werte meldet `validate()`.


func _config() -> SoulShepherdGameplayConfig:
	return SoulShepherdFixture.gameplay_config()


func _assert_rejected(config: SoulShepherdGameplayConfig, expected_text: String) -> void:
	assert_string_contains(" ".join(config.validate()), expected_text)


func test_the_soul_flood_is_that_of_the_prd() -> void:
	var flood := _config().soul_flood

	assert_true(flood.enabled)
	assert_eq(flood.damage, 35.0)
	assert_eq(flood.cooldown_s, 18.0)
	assert_eq(flood.min_phase, 3)
	assert_false(flood.second_wall_in_phase_two)
	assert_false(flood.starts_ready, "festgelegt in Etappe 6")
	assert_eq(flood.telegraph_s, 1.2)
	assert_eq(flood.speed_px_per_sec, 700.0)
	assert_eq(flood.width_px, 60.0)
	assert_eq(flood.color_core, Color("3fe0c5"))
	assert_eq(flood.color_edge, Color("d6fff5"))
	assert_eq(flood.color_back, Color("0f3a44"))
	assert_false(flood.is_available_in(2, false))
	assert_true(flood.is_available_in(3, false))


func test_pair_harvest_flood_berserk_and_gap_are_those_of_the_prd() -> void:
	var config := _config()

	assert_true(config.sacrifice_soul.pair_in_phase_three)
	assert_eq(config.sacrifice_soul.pair_delay_s, 5.0)
	assert_true(config.soul_harvest.flood_in_second_harvest)
	assert_eq(config.soul_harvest.flood_at_cast_fraction, 0.5)
	assert_true(config.berserk.enabled)
	assert_eq(config.berserk.berserk_after_s, 480.0)
	assert_eq(config.berserk.cast_s, 8.0)
	assert_eq(config.min_gap_between_big_mechanics_s, 3.0)


func test_bad_phase_three_values_are_rejected() -> void:
	var config := _config()
	config.soul_flood.width_px = 0.0
	config.sacrifice_soul.pair_delay_s = -1.0
	config.soul_harvest.flood_at_cast_fraction = 1.5
	config.berserk.berserk_after_s = -1.0
	config.berserk.cast_s = 0.0
	config.min_gap_between_big_mechanics_s = -1.0

	_assert_rejected(config, "soul_flood: width_px")
	_assert_rejected(config, "sacrifice_soul: pair_delay_s")
	_assert_rejected(config, "soul_harvest: flood_at_cast_fraction")
	_assert_rejected(config, "berserk: berserk_after_s")
	_assert_rejected(config, "berserk: cast_s")
	_assert_rejected(config, "min_gap_between_big_mechanics_s")


func test_missing_flood_and_berserk_are_reported() -> void:
	var config := _config()
	config.soul_flood = null
	config.berserk = null

	_assert_rejected(config, "soul_flood fehlt")
	_assert_rejected(config, "berserk fehlt")
