extends GutTest

# Neu (PRD Damage-Meter, Etappe 3): Die Figur meldet dem Damage-Meter die tatsächlich geheilte
# Lebensmenge je Quelle und was ihre Barriere geschluckt hat (`PlayerVitals.damage_meter`).

const CONFIG_PATH: String = "res://src/config/combat/barrier_config.tres"

var _meter: DamageMeterTally
var _vitals: PlayerVitals


func before_each() -> void:
	_meter = DamageMeterTally.create(10000.0, 5000.0, 240)
	_vitals = PlayerVitals.create(100.0, load(CONFIG_PATH) as BarrierConfig)
	_vitals.set_maximums(100.0, 40.0)
	_vitals.damage_meter = _meter


func _amount(amounts: Array[DamageMeterAmount], source_id: StringName) -> float:
	for entry in amounts:
		if entry.source_id == source_id:
			return entry.amount
	return 0.0


func test_only_the_life_actually_healed_counts() -> void:
	_vitals.take_damage(60.0)

	_vitals.heal(5.0, PlayerVitals.SOURCE_LIFESTEAL)
	_vitals.heal(500.0, PlayerVitals.SOURCE_REGEN)

	assert_eq(_amount(_meter.get_heals(), PlayerVitals.SOURCE_LIFESTEAL), 5.0)
	assert_eq(
		_amount(_meter.get_heals(), PlayerVitals.SOURCE_REGEN), 15.0, "nur bis zum vollen Leben"
	)


func test_only_what_the_barrier_swallowed_counts_as_absorb() -> void:
	_vitals.take_damage(25.0)
	_vitals.take_damage(25.0)

	assert_eq(_amount(_meter.get_absorbs(), DamageMeterTally.ABSORB_BARRIER), 40.0)
	assert_eq(_vitals.hp, 90.0)


func test_without_a_meter_healing_works_as_before() -> void:
	_vitals.damage_meter = null
	_vitals.take_damage(50.0)

	assert_eq(_vitals.heal(5.0, PlayerVitals.SOURCE_REGEN), 5.0)
