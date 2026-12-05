extends GutTest

# Neu (PRD Elemente und Zustände 0 und 8.3, Etappe 5): Wirkungsbereich und Zustandsstärke zählen
# vorerst nicht zur Spielerstärke. Dieselben Endwerte mit und ohne beide Werte haben dieselbe
# Stärke.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func test_area_of_effect_and_status_power_do_not_change_the_power() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var reference := CharacterStats.compute_final_stats([], {}, content)
	var boosted := CharacterStats.compute_final_stats([], {}, content)
	boosted.area_of_effect = StatBreakdown.create(0.0, 1.0, 0.0, 1.0)
	boosted.status_power = StatBreakdown.create(0.0, 2.0, 0.0, 2.0)
	var fireball := content.dungeon.abilities.fireball

	var plain_power := PlayerPower.measure_raw(
		reference, fireball, content.character_config, content.dungeon.power
	)
	var boosted_power := PlayerPower.measure_raw(
		boosted, fireball, content.character_config, content.dungeon.power
	)

	assert_eq(boosted_power, plain_power)


# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1): Die Barriere zählt vorerst nicht zur
# Spielerstärke (Gewicht 0); auch das effektive Leben bleibt gleich.
func test_the_barrier_does_not_change_the_power_or_the_effective_life() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	var reference := CharacterStats.compute_final_stats([], {}, content)
	var shielded := CharacterStats.compute_final_stats([], {}, content)
	shielded.barrier = StatBreakdown.create(0.0, 500.0, 0.0, 500.0)
	var fireball := content.dungeon.abilities.fireball

	var config := content.dungeon.power
	var plain := PlayerPower.compute(
		reference, reference, fireball, content.character_config, config
	)
	var with_barrier := PlayerPower.compute(
		shielded, reference, fireball, content.character_config, config
	)

	assert_eq(with_barrier.power, plain.power)
	assert_eq(with_barrier.ehp, plain.ehp)
