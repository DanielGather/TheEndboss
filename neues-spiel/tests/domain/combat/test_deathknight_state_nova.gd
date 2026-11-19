extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.4): die Frostnova im Zustand des
# Deathknight. Sie kommt erst in Phase 3, der Boss steht in der Warnung, ihr Treffer geht als
# `FROST_NOVA` durch den Filter. Ohne Schild (also ohne Flächenzauber), Sturm und Griff aus; der
# Boss läuft sonst nicht (Tempo 0,0001). Werte: Nova 2 s nach Phase 3, Warnung 1,4 s, 40 Schaden.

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
	return DeathknightState.create(config, START)


func _step(boss: DeathknightState, delta_ms: float, player: CircleHitbox) -> float:
	return boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE)


func test_the_nova_comes_in_phase_three_and_hits_a_near_player() -> void:
	var boss := _boss()
	var near := CircleHitbox.create(START + Vector2(150.0, 0.0), 18.0)
	_step(boss, 10000.0, near)
	assert_false(boss.get_frost_nova().is_busy(), "Phase 1: keine Nova")

	boss.take_damage(60.0)
	_step(boss, 2000.0, near)
	assert_true(boss.get_frost_nova().is_busy())

	assert_eq(_step(boss, 1400.0, near), 40.0)


func test_the_hit_of_the_nova_goes_through_the_filter() -> void:
	var boss := _boss()
	var filter := RecordingFilter.new()
	boss.hit_filter = filter
	boss.take_damage(60.0)
	var near := CircleHitbox.create(START + Vector2(150.0, 0.0), 18.0)

	_step(boss, 2000.0, near)
	assert_eq(_step(boss, 1400.0, near), 0.0)

	assert_eq(filter.mechanics, [CombatMechanic.Kind.FROST_NOVA] as Array[CombatMechanic.Kind])
