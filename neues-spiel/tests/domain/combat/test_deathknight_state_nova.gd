extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4, neu nach Daniels Probelauf 19.11.2026):
# „Der Winter“ im Zustand des Deathknight. Er kommt erst in Phase 3, der Boss steht in der Warnung,
# der Schaden ist ein Anteil des vollen Lebens der Figur und geht als `FROST_NOVA` durch den Filter.
# Ohne Schild (also ohne Flächenzauber), Sturm und Griff aus; der Boss läuft sonst nicht. Werte:
# Nova 2 s nach Phase 3, Warnung 5 s, 35 % des Lebens; die Figur hat hier 200 Leben.

const START: Vector2 = Vector2(900.0, 506.5)


## Schreibt jede Mechanik mit und lässt keinen Schaden durch.
class RecordingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


func _boss() -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.frost_nova = FrostNovaConfig.new()
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	return DeathknightState.create(config, START, 1.0, 1.0, 200.0)


func _step(boss: DeathknightState, delta_ms: float, player: CircleHitbox) -> float:
	return boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE, DeathknightFixture.rng())


## Eine Figur, sicher außerhalb des freien Kreises dieser Nova.
func _outside(boss: DeathknightState) -> CircleHitbox:
	var nova := boss.get_frost_nova()
	var center := nova.get_safe_center()
	var away := Vector2(1.0, 0.0) if center.x < 900.0 else Vector2(-1.0, 0.0)
	return CircleHitbox.create(center + away * (nova.get_safe_radius() + 50.0), 18.0)


func test_the_winter_comes_in_phase_three_and_hits_a_player_outside() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(300.0, 0.0), 18.0)
	_step(boss, 10000.0, player)
	assert_false(boss.get_frost_nova().is_busy(), "Phase 1: kein Winter")

	boss.take_damage(60.0)
	_step(boss, 2000.0, player)
	assert_true(boss.get_frost_nova().is_busy())
	var position := boss.get_position()
	_step(boss, 1000.0, player)
	assert_eq(boss.get_position(), position, "in der Warnung steht er")

	assert_eq(_step(boss, 4000.0, _outside(boss)), 70.0, "35 % von 200")


func test_the_hit_of_the_winter_goes_through_the_filter() -> void:
	var boss := _boss()
	var filter := RecordingFilter.new()
	boss.hit_filter = filter
	boss.take_damage(60.0)
	_step(boss, 2000.0, CircleHitbox.create(START + Vector2(300.0, 0.0), 18.0))

	assert_eq(_step(boss, 5000.0, _outside(boss)), 0.0)

	assert_eq(filter.mechanics, [CombatMechanic.Kind.FROST_NOVA] as Array[CombatMechanic.Kind])
