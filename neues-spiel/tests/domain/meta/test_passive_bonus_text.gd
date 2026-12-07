extends GutTest

# Neu (Wunsch von Daniel vom 15.11.2026): Infokasten und Regeln-Fenster listen die Werte eines
# Knotens einzeln auf, flache Boni im Format ihres Werts, Prozent-Boni in Prozent, mit Vorzeichen.


func test_flat_and_percent_bonuses_each_get_their_own_line() -> void:
	var flat := StatBlock.new()
	flat.set_value(Stats.StatKey.CRIT_CHANCE, 0.1)
	flat.set_value(Stats.StatKey.CRIT_DAMAGE, 0.4)
	var percent := StatBlock.new()
	percent.set_value(Stats.StatKey.MAX_HP, -0.4)

	var lines := PassiveBonusText.build_lines(flat, percent, "{value} {stat}")

	assert_eq(
		lines,
		(
			["+10 % Kritische Trefferchance", "+40 % Kritischer Schaden", "-40 % Leben"]
			as Array[String]
		)
	)


func test_numbers_keep_their_format_and_zero_values_are_left_out() -> void:
	var flat := StatBlock.new()
	flat.set_value(Stats.StatKey.MOVE_SPEED, 0.1)

	var lines := PassiveBonusText.build_lines(flat, StatBlock.new(), "{value} {stat}")

	assert_eq(lines, ["+0,1 Bewegungstempo"] as Array[String])


## Angriffsschaden in Prozent des Grundschadens (Daniel 07.12.): flach +0,01 → „+1 %“.
func test_flat_attack_damage_is_shown_in_percent() -> void:
	var flat := StatBlock.new()
	flat.set_value(Stats.StatKey.ATTACK_DAMAGE, 0.01)

	var lines := PassiveBonusText.build_lines(flat, StatBlock.new(), "{value} {stat}")

	assert_eq(lines, ["+1 % Angriffsschaden"] as Array[String])
