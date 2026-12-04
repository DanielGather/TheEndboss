extends GutTest

# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1): Die Barriere ist eine zweite Schicht
# vor dem Leben. Schaden trifft zuerst sie, der Rest das Leben. Nach `recharge_delay_ms` ohne
# erlittenen Schaden lädt sie mit `recharge_per_s_percent` der vollen Barriere je Sekunde; jeder
# Treffer setzt die Wartezeit neu. Heilung füllt sie nie, ein tödlicher Treffer geht an ihr vorbei.
# Erwartete Werte aus barrier_config.tres nachgerechnet: Wartezeit 4000 ms, 25 % je Sekunde; Figur
# mit 100 Leben und 40 Barriere lädt also 10 Barriere je Sekunde.

const CONFIG_PATH: String = "res://src/config/combat/barrier_config.tres"
const CLOSE_ENOUGH: float = 0.0001

var config: BarrierConfig
var vitals: PlayerVitals


func before_each() -> void:
	config = load(CONFIG_PATH) as BarrierConfig
	vitals = PlayerVitals.create(100.0, config)
	vitals.set_maximums(100.0, 40.0)


func _recharge_per_ms() -> float:
	return 40.0 * config.recharge_per_s_percent / 100.0 / 1000.0


func test_a_new_figure_starts_with_a_full_barrier() -> void:
	assert_eq(vitals.max_barrier, 40.0)
	assert_eq(vitals.barrier, 40.0)
	assert_eq(vitals.hp, 100.0)


func test_damage_hits_the_barrier_first_then_the_life() -> void:
	vitals.take_damage(25.0)

	assert_eq(vitals.barrier, 15.0)
	assert_eq(vitals.hp, 100.0, "die Barriere schluckt alles")

	vitals.take_damage(25.0)

	assert_eq(vitals.barrier, 0.0)
	assert_eq(vitals.hp, 90.0, "nur der Rest trifft das Leben")


func test_without_a_barrier_damage_goes_to_the_life_as_before() -> void:
	var plain := PlayerVitals.create(100.0)

	plain.take_damage(30.0)

	assert_eq(plain.barrier, 0.0)
	assert_eq(plain.hp, 70.0)


func test_the_barrier_waits_before_it_recharges() -> void:
	vitals.take_damage(40.0)

	vitals.tick(config.recharge_delay_ms - 1.0)

	assert_eq(vitals.barrier, 0.0, "kurz vor dem Ende der Wartezeit noch leer")


func test_after_the_delay_it_recharges_a_share_of_the_full_barrier_per_second() -> void:
	vitals.take_damage(40.0)

	vitals.tick(config.recharge_delay_ms)
	vitals.tick(1000.0)

	assert_almost_eq(vitals.barrier, _recharge_per_ms() * 1000.0, CLOSE_ENOUGH)


func test_a_frame_across_the_end_of_the_delay_recharges_only_the_rest() -> void:
	vitals.take_damage(40.0)

	vitals.tick(config.recharge_delay_ms + 200.0)

	assert_almost_eq(vitals.barrier, _recharge_per_ms() * 200.0, CLOSE_ENOUGH)


func test_it_never_recharges_above_the_full_barrier() -> void:
	vitals.take_damage(10.0)

	vitals.tick(config.recharge_delay_ms + 60000.0)

	assert_eq(vitals.barrier, 40.0)


func test_every_hit_restarts_the_delay_even_one_the_barrier_swallows() -> void:
	vitals.take_damage(30.0)
	vitals.tick(config.recharge_delay_ms - 500.0)

	vitals.take_damage(1.0)
	vitals.tick(config.recharge_delay_ms - 1.0)

	assert_eq(vitals.barrier, 9.0, "der kleine Treffer hat die Wartezeit neu gestartet")
	assert_eq(vitals.hp, 100.0)


func test_a_dead_figure_does_not_recharge() -> void:
	vitals.take_damage(200.0)

	vitals.tick(config.recharge_delay_ms + 1000.0)

	assert_eq(vitals.barrier, 0.0)


func test_healing_fills_only_the_life() -> void:
	vitals.take_damage(60.0)

	vitals.heal(50.0, PlayerVitals.SOURCE_UPGRADE)
	vitals.regenerate(100.0, 1000.0, true)
	vitals.apply_lifesteal(500.0, 0.5)

	assert_eq(vitals.hp, 100.0)
	assert_eq(vitals.barrier, 0.0, "Heilung, Regeneration und Lebensraub füllen sie nicht")


func test_healing_reduction_does_not_touch_the_barrier_recharge() -> void:
	var reduction := HealingReductionDef.new()
	reduction.reduction = 1.0
	reduction.duration_sec = 100.0
	vitals.debuffs.apply(reduction)
	vitals.take_damage(40.0)

	vitals.tick(config.recharge_delay_ms + 1000.0)

	assert_almost_eq(vitals.barrier, _recharge_per_ms() * 1000.0, CLOSE_ENOUGH)


func test_a_lethal_hit_ignores_the_barrier() -> void:
	vitals.take_lethal_damage()

	assert_eq(vitals.hp, 0.0)
	assert_false(vitals.is_alive())
	assert_eq(vitals.barrier, 40.0)


func test_the_life_fraction_counts_only_the_life() -> void:
	vitals.take_damage(60.0)

	assert_almost_eq(vitals.get_hp_fraction(), 0.8, CLOSE_ENOUGH)


func test_a_higher_full_barrier_fills_nothing_a_lower_one_cuts() -> void:
	vitals.take_damage(10.0)

	vitals.set_maximums(100.0, 60.0)

	assert_eq(vitals.barrier, 30.0, "kein Auffüllen: Ausrüstung umstecken lädt nicht nach")
	assert_eq(vitals.max_barrier, 60.0)

	vitals.set_maximums(100.0, 20.0)

	assert_eq(vitals.barrier, 20.0)
	assert_eq(vitals.max_barrier, 20.0)


func test_set_maximums_changes_the_life_like_set_max_hp() -> void:
	vitals.take_damage(70.0)

	vitals.set_maximums(150.0, 40.0)

	assert_eq(vitals.max_hp, 150.0)
	assert_eq(vitals.hp, 70.0, "ein höheres Maximum heilt nicht")


func test_without_a_config_the_barrier_never_recharges() -> void:
	var bare := PlayerVitals.create(100.0)
	bare.set_maximums(100.0, 20.0)
	bare.take_damage(20.0)

	bare.tick(100000.0)

	assert_eq(bare.barrier, 0.0)
