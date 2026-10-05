extends GutTest

# Portiert aus BossGame.ts (TheIdle): `player.hp`, `applyDamageToPlayer`,
# `invulnerabilityRemainingMs` und `updateInvulnerability`; ohne TS-Test (die Referenz hat keinen),
# alle Tests sind neu. Das
# Leben der Spielfigur im Echtzeit-Lauf: voll mit `max_hp` aus den Endwerten (Regel 9), Schaden
# senkt es bis 0, Unverwundbarkeit läuft ab (Blink setzt sie, ein längeres Fenster wird nie
# verkürzt). Regeneration und Lebensraub: test_player_vitals_healing.gd. Erwartet wird von Hand
# gerechnet.


func test_a_new_figure_has_full_life_and_is_alive() -> void:
	var vitals := PlayerVitals.create(150.0)

	assert_eq(vitals.max_hp, 150.0)
	assert_eq(vitals.hp, 150.0)
	assert_true(vitals.is_alive())
	assert_eq(vitals.get_hp_fraction(), 1.0)


# Schaden


func test_damage_lowers_the_life() -> void:
	var vitals := PlayerVitals.create(100.0)

	vitals.take_damage(30.0)

	assert_eq(vitals.hp, 70.0)
	assert_eq(vitals.get_hp_fraction(), 0.7)


func test_the_life_never_goes_below_zero_and_zero_is_dead() -> void:
	var vitals := PlayerVitals.create(100.0)

	vitals.take_damage(250.0)

	assert_eq(vitals.hp, 0.0)
	assert_false(vitals.is_alive())


func test_damage_leaving_a_sliver_of_life_keeps_the_figure_alive() -> void:
	var vitals := PlayerVitals.create(100.0)

	vitals.take_damage(99.5)

	assert_true(vitals.is_alive())


# Maximales Leben (die Endwerte können sich ändern, `stats_changed`)


func test_a_higher_maximum_does_not_heal() -> void:
	var vitals := PlayerVitals.create(100.0)
	vitals.take_damage(40.0)

	vitals.set_max_hp(150.0)

	assert_eq(vitals.max_hp, 150.0)
	assert_eq(vitals.hp, 60.0)


func test_a_lower_maximum_cuts_the_life_down_to_it() -> void:
	var vitals := PlayerVitals.create(100.0)

	vitals.set_max_hp(60.0)

	assert_eq(vitals.max_hp, 60.0)
	assert_eq(vitals.hp, 60.0)


func test_a_lower_maximum_above_the_current_life_keeps_the_life() -> void:
	var vitals := PlayerVitals.create(100.0)
	vitals.take_damage(70.0)

	vitals.set_max_hp(60.0)

	assert_eq(vitals.hp, 30.0)


# Unverwundbarkeit


func test_a_new_figure_is_not_invulnerable() -> void:
	var vitals := PlayerVitals.create(100.0)

	assert_false(vitals.is_invulnerable())
	assert_eq(vitals.get_invulnerability_remaining_ms(), 0.0)


func test_invulnerability_runs_out_with_time() -> void:
	var vitals := PlayerVitals.create(100.0)
	vitals.grant_invulnerability(200.0)
	assert_true(vitals.is_invulnerable())

	vitals.tick(199.0)
	assert_true(vitals.is_invulnerable())
	vitals.tick(1.0)
	assert_false(vitals.is_invulnerable())


func test_the_remaining_time_never_goes_below_zero() -> void:
	var vitals := PlayerVitals.create(100.0)
	vitals.grant_invulnerability(100.0)

	vitals.tick(5000.0)

	assert_eq(vitals.get_invulnerability_remaining_ms(), 0.0)


func test_a_shorter_grant_does_not_shorten_a_longer_window() -> void:
	# Ein Blink (200 ms) während der Kontakt-Unverwundbarkeit (1000 ms) darf sie nicht verkürzen.
	var vitals := PlayerVitals.create(100.0)
	vitals.grant_invulnerability(1000.0)
	vitals.tick(300.0)

	vitals.grant_invulnerability(200.0)

	assert_eq(vitals.get_invulnerability_remaining_ms(), 700.0)


func test_a_longer_grant_extends_the_window() -> void:
	var vitals := PlayerVitals.create(100.0)
	vitals.grant_invulnerability(200.0)

	vitals.grant_invulnerability(1000.0)

	assert_eq(vitals.get_invulnerability_remaining_ms(), 1000.0)


# Flackern der Figur während der Unverwundbarkeit (`isBlinkedOut` in BossGame.updateInvulnerability)


func test_the_figure_flickers_out_in_every_other_period() -> void:
	# Periode 100 ms: Rest 250 ms ist Abschnitt 2 (gerade: aus), 150 ms Abschnitt 1 (ungerade:
	# da), 99 ms Abschnitt 0 (gerade: aus).
	var vitals := PlayerVitals.create(100.0)

	vitals.grant_invulnerability(250.0)
	assert_true(vitals.is_flickering_out(100.0), "250 ms")
	vitals.tick(100.0)
	assert_false(vitals.is_flickering_out(100.0), "150 ms")
	vitals.tick(51.0)
	assert_true(vitals.is_flickering_out(100.0), "99 ms")


func test_exactly_on_a_period_boundary_it_counts_as_the_next_period() -> void:
	var vitals := PlayerVitals.create(100.0)

	vitals.grant_invulnerability(200.0)
	assert_true(vitals.is_flickering_out(100.0), "200 ms ist Abschnitt 2")
	vitals.tick(100.0)
	assert_false(vitals.is_flickering_out(100.0), "100 ms ist Abschnitt 1")


func test_without_invulnerability_the_figure_never_flickers() -> void:
	var vitals := PlayerVitals.create(100.0)

	assert_false(vitals.is_flickering_out(100.0))


func test_the_flicker_period_comes_from_the_caller() -> void:
	# Rest 250 ms mit Periode 50: Abschnitt 5 (ungerade), mit Periode 100: Abschnitt 2 (gerade).
	var vitals := PlayerVitals.create(100.0)
	vitals.grant_invulnerability(250.0)

	assert_true(vitals.is_flickering_out(100.0))
	assert_false(vitals.is_flickering_out(50.0))
