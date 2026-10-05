extends GutTest

# Neu, ohne TS-Vorlage: die Textzeilen der Anzeige des Übungsziels (Debug-Hilfe der Phase 7b). Reine
# Formatierung, deshalb ohne Szene testbar. Zahlen laufen über `Stats.format_stat_value` (zwei
# Nachkommastellen, Nullen am Ende fallen weg), Sekunden aus Millisekunden. Die Zahlen sind von Hand
# gerechnet.

const FULL_COOLDOWN_MS: float = 450.0


func _target(max_hp: float = 100.0) -> PracticeTargetState:
	return PracticeTargetState.create(max_hp)


func _hit(damage: float, is_crit: bool = false) -> DamageRoll:
	return DamageRoll.create(damage, is_crit)


# Das Ziel


func test_the_target_line_shows_life_and_defeats() -> void:
	var target := _target(100.0)
	target.take_hit(_hit(12.5))

	assert_eq(PracticeReport.format_target(target), "Übungsziel: Leben 87.5 / 100, besiegt 0x")


func test_the_target_line_counts_defeats() -> void:
	var target := _target(10.0)
	target.take_hit(_hit(25.0))
	target.take_hit(_hit(25.0))

	assert_eq(PracticeReport.format_target(target), "Übungsziel: Leben 10 / 10, besiegt 2x")


func test_the_hit_line_shows_hits_crits_and_misses() -> void:
	var target := _target()
	target.take_hit(_hit(1.0, true))
	target.take_hit(_hit(1.0, false))
	target.take_hit(_hit(1.0, true))
	target.register_miss()

	assert_eq(PracticeReport.format_hits(target), "Treffer: 3 (Krit: 2), verfehlt: 1")


func test_the_hit_line_starts_at_zero() -> void:
	assert_eq(PracticeReport.format_hits(_target()), "Treffer: 0 (Krit: 0), verfehlt: 0")


func test_the_last_damage_line_shows_a_dash_before_the_first_hit() -> void:
	assert_eq(PracticeReport.format_last_hit(_target()), "Letzter Schaden: –")


func test_the_last_damage_line_shows_the_amount_and_marks_a_crit() -> void:
	var target := _target()

	target.take_hit(_hit(1.1, false))
	assert_eq(PracticeReport.format_last_hit(target), "Letzter Schaden: 1.1")

	target.take_hit(_hit(2.2, true))
	assert_eq(PracticeReport.format_last_hit(target), "Letzter Schaden: 2.2 (Krit)")


func test_the_total_line_shows_the_damage_dealt_before_the_overflow() -> void:
	var target := _target(10.0)
	target.take_hit(_hit(25.0))
	target.take_hit(_hit(0.5))

	assert_eq(PracticeReport.format_total_damage(target), "Gesamtschaden: 25.5")


# Die Abklingzeiten


func test_a_ready_ability_shows_its_cooldown_duration() -> void:
	var cooldown := AbilityCooldown.new()

	var line := PracticeReport.format_cooldown("Feuerball", cooldown, FULL_COOLDOWN_MS)

	assert_eq(line, "Feuerball: bereit (Abklingzeit 0.45 s)")


func test_a_running_cooldown_shows_the_remaining_time() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start(0.5, 0.1)
	cooldown.tick(100.0)

	var line := PracticeReport.format_cooldown("Feuerball", cooldown, FULL_COOLDOWN_MS)

	assert_eq(line, "Feuerball: 0.35 s (Abklingzeit 0.45 s)")


func test_a_long_cooldown_shows_whole_and_half_seconds() -> void:
	var cooldown := AbilityCooldown.new()
	cooldown.start(5.0, 0.4)
	cooldown.tick(500.0)

	var line := PracticeReport.format_cooldown("Blink", cooldown, 3000.0)

	assert_eq(line, "Blink: 2.5 s (Abklingzeit 3 s)")


# Die Spielfigur


func test_the_player_line_shows_life_and_maximum() -> void:
	var vitals := PlayerVitals.create(150.0)
	vitals.take_damage(30.5)

	assert_eq(PracticeReport.format_player(vitals), "Spieler: Leben 119.5 / 150")


# Alle Zeilen zusammen


func test_the_report_has_all_lines_in_a_fixed_order() -> void:
	var target := _target(100.0)
	var vitals := PlayerVitals.create(100.0)
	var fireball := AbilityCooldown.new()
	var blink := AbilityCooldown.new()

	var lines := PracticeReport.build_lines(target, vitals, fireball, 500.0, blink, 5000.0)

	assert_eq(lines.size(), 7)
	assert_eq(lines[0], "Übungsziel: Leben 100 / 100, besiegt 0x")
	assert_eq(lines[1], "Treffer: 0 (Krit: 0), verfehlt: 0")
	assert_eq(lines[2], "Letzter Schaden: –")
	assert_eq(lines[3], "Gesamtschaden: 0")
	assert_eq(lines[4], "Feuerball: bereit (Abklingzeit 0.5 s)")
	assert_eq(lines[5], "Blink: bereit (Abklingzeit 5 s)")
	assert_eq(lines[6], "Spieler: Leben 100 / 100")
