extends GutTest

# Portiert aus `updateHpRegen` und `applyLifesteal` in BossGame.ts (TheIdle); ohne TS-Test (die
# Referenz hat keinen), alle Tests sind neu. Regel 9: Heilung aus `hp_regen` (Leben pro Sekunde)
# und `lifesteal` (Anteil des verursachten Schadens), beides aus den Endwerten. Wie in der
# Referenz heilt nichts über `max_hp` hinaus und nichts, wenn die Figur tot ist (0 Leben); die
# Regeneration hat den Schalter `hp_regen_enabled_in_boss_fight` der `PlayerCombatConfig` (in der
# Referenz an). Der Lebensraub rechnet aus dem verursachten Schaden vor dem Überlauf, also der
# vollen Zahl, die auch in `account_stats.total_damage_dealt` landet. Erwartet wird von Hand
# gerechnet.

var _vitals: PlayerVitals


func before_each() -> void:
	_vitals = PlayerVitals.create(100.0)
	_vitals.take_damage(50.0)


# Regeneration


func test_regeneration_heals_per_second_scaled_by_the_time() -> void:
	# 10 Leben pro Sekunde, 100 ms: +1.
	_vitals.regenerate(10.0, 100.0, true)

	assert_eq(_vitals.hp, 51.0)


func test_a_whole_second_heals_the_full_amount() -> void:
	_vitals.regenerate(2.5, 1000.0, true)

	assert_eq(_vitals.hp, 52.5)


func test_many_small_frames_heal_as_much_as_one_long_one() -> void:
	for frame in 10:
		_vitals.regenerate(10.0, 100.0, true)

	assert_almost_eq(_vitals.hp, 60.0, 0.0001)


func test_regeneration_never_heals_above_the_maximum() -> void:
	_vitals.regenerate(1000.0, 1000.0, true)

	assert_eq(_vitals.hp, 100.0)


func test_without_regeneration_nothing_heals() -> void:
	_vitals.regenerate(0.0, 1000.0, true)

	assert_eq(_vitals.hp, 50.0)


func test_a_full_figure_stays_full() -> void:
	var full := PlayerVitals.create(100.0)

	full.regenerate(10.0, 1000.0, true)

	assert_eq(full.hp, 100.0)


func test_a_dead_figure_does_not_regenerate() -> void:
	_vitals.take_damage(500.0)

	_vitals.regenerate(10.0, 1000.0, true)

	assert_eq(_vitals.hp, 0.0)
	assert_false(_vitals.is_alive())


func test_regeneration_can_be_switched_off_by_the_config() -> void:
	_vitals.regenerate(10.0, 1000.0, false)

	assert_eq(_vitals.hp, 50.0)


# Lebensraub


func test_lifesteal_heals_the_damage_times_the_lifesteal() -> void:
	# 20 Schaden, 25 % Lebensraub: +5.
	_vitals.apply_lifesteal(20.0, 0.25)

	assert_eq(_vitals.hp, 55.0)


func test_lifesteal_never_heals_above_the_maximum() -> void:
	_vitals.apply_lifesteal(1000.0, 0.5)

	assert_eq(_vitals.hp, 100.0)


func test_without_lifesteal_nothing_heals() -> void:
	_vitals.apply_lifesteal(1000.0, 0.0)

	assert_eq(_vitals.hp, 50.0)


func test_a_dead_figure_does_not_heal_from_lifesteal() -> void:
	_vitals.take_damage(500.0)

	_vitals.apply_lifesteal(100.0, 0.5)

	assert_eq(_vitals.hp, 0.0)


func test_lifesteal_counts_the_full_damage_even_if_the_target_had_less_life_left() -> void:
	# Die Funktion bekommt nur den verursachten Schaden: 250, auch wenn das Ziel nur noch 10 Leben
	# hatte (der Überlauf zählt mit); 10 % davon sind 25.
	_vitals.apply_lifesteal(250.0, 0.1)

	assert_eq(_vitals.hp, 75.0)


func test_lifesteal_of_several_hits_adds_up() -> void:
	_vitals.apply_lifesteal(10.0, 0.1)
	_vitals.apply_lifesteal(30.0, 0.1)

	assert_almost_eq(_vitals.hp, 54.0, 0.0001)


# Die zentrale Heilung (PRD Fähigkeiten-Upgrades 10.3)


func test_heal_returns_the_actual_amount_and_never_goes_above_the_maximum() -> void:
	_vitals.hp = 60.0

	var healed := _vitals.heal(25.0, PlayerVitals.SOURCE_UPGRADE)
	var capped := _vitals.heal(100.0, PlayerVitals.SOURCE_UPGRADE)

	assert_eq(healed, 25.0)
	assert_eq(capped, 15.0, "nur bis zum maximalen Leben")
	assert_eq(_vitals.hp, _vitals.max_hp)


func test_heal_does_nothing_for_zero_negative_or_a_dead_figure() -> void:
	_vitals.hp = 50.0
	assert_eq(_vitals.heal(0.0, PlayerVitals.SOURCE_REGEN), 0.0)
	assert_eq(_vitals.heal(-5.0, PlayerVitals.SOURCE_REGEN), 0.0)
	assert_eq(_vitals.hp, 50.0)

	_vitals.hp = 0.0
	assert_eq(_vitals.heal(10.0, PlayerVitals.SOURCE_UPGRADE), 0.0)
	assert_eq(_vitals.hp, 0.0)


func test_the_dungeon_does_not_raise_the_life_of_the_figure_by_itself() -> void:
	# Jede Heilung im Dungeon geht durch `PlayerVitals.heal` (Akzeptanzkriterium 18).
	var world_script := FileAccess.get_file_as_string("res://src/features/dungeon/dungeon_world.gd")

	var assignment := RegEx.create_from_string("_vitals\\.hp\\s*[-+*/]?=(?!=)")
	assert_null(assignment.search(world_script))
