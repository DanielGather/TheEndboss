extends FireballWeaponTestCase

# Neu, ohne Vorbild in TheIdle (PRD Seelenhirte, Abschnitt 6): Die Waffe bekommt alle Ziele des
# Frames und meldet beim Treffer die Nummer des getroffenen. Ein Feuerball trifft das erste Ziel auf
# seinem Weg; was dahinter liegt, bleibt unberührt.


func _target(target_id: int, center: Vector2, radius: float) -> CombatTarget:
	return CombatTarget.create(
		target_id, CircleHitbox.create(center, radius), CombatTarget.Kind.ADD
	)


func test_a_fireball_hits_the_first_of_several_targets_and_reports_its_id() -> void:
	# Von (100, 500) nach rechts: zuerst das Ziel 3 bei x = 300, das Ziel 2 bei x = 600 dahinter.
	watch_signals(weapon)
	weapon.launch(Vector2(100.0, 500.0), 0.0, stats())
	var targets: Array[CombatTarget] = [
		_target(1, Vector2(900.0, 900.0), 10.0),
		_target(2, Vector2(600.0, 500.0), 10.0),
		_target(3, Vector2(300.0, 500.0), 10.0),
	]

	advance_until_resolved(targets)

	assert_signal_emit_count(weapon, "hit_registered", 1)
	var hit_arguments: Array = get_signal_parameters(weapon, "hit_registered", 0)
	assert_eq(hit_arguments[2], 3)
	assert_signal_not_emitted(weapon, "fireball_missed")


func test_without_targets_a_fireball_flies_until_it_misses() -> void:
	watch_signals(weapon)
	weapon.launch(Vector2(1750.0, 500.0), 0.0, stats())

	advance_until_resolved([] as Array[CombatTarget])

	assert_signal_emit_count(weapon, "fireball_missed", 1)
	assert_signal_not_emitted(weapon, "hit_registered")
