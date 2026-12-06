extends GutTest

# Ein Schadenswurf trägt die Quelle des Damage-Meters (PRD Damage-Meter A1, Etappe 1) durch seine
# Abwandlungen: `with_damage` und `as_minor_tick` behalten sie, ein neuer Wurf hat keine.


func _source() -> DamageMeterSource:
	return DamageMeterSource.create(
		DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_BALL_LIGHTNING
	)


func test_a_new_roll_carries_no_meter_source() -> void:
	assert_null(DamageRoll.create(10.0, false).meter_source)


func test_with_damage_keeps_the_meter_source() -> void:
	var roll := DamageRoll.create(10.0, true)
	roll.meter_source = _source()

	var changed := roll.with_damage(25.0)

	assert_eq(changed.meter_source, roll.meter_source)
	assert_eq(changed.damage, 25.0)
	assert_true(changed.is_crit)


func test_as_minor_tick_keeps_the_meter_source() -> void:
	var roll := DamageRoll.create(10.0, false)
	roll.meter_source = _source()

	var minor := roll.as_minor_tick()

	assert_eq(minor.meter_source, roll.meter_source)
	assert_true(minor.is_minor_tick)
