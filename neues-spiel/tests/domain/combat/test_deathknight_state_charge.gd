extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss2_Deathknight 3.2): der Sturmangriff im Zustand des
# Deathknight. Er steht in der Warnung, der Sturm trägt ihn, sein Treffer geht als `DK_CHARGE`
# durch den Filter der Simulation. Der Boss läuft hier sonst nicht (Tempo 0,0001), damit nur der
# Sturm ihn bewegt; die Werte des Sturms sind die der Config (erster Sturm nach 4 s, Warnung 1 s,
# Tempo 1100, 35 Schaden).

const START: Vector2 = Vector2(900.0, 506.5)


## Schreibt jede Mechanik mit und lässt keinen Schaden durch.
class RecordingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		mechanics.append(mechanic)
		return 0.0


## Ohne Schild (also ohne Flächenzauber), damit es nur um den Sturm geht.
func _boss() -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.charge = DeathknightChargeConfig.new()
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	return DeathknightState.create(config, START)


func _step(boss: DeathknightState, delta_ms: float, player: CircleHitbox) -> float:
	return boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE, DeathknightFixture.rng())


func test_the_boss_stands_while_warning_and_the_dash_carries_him() -> void:
	var boss := _boss()
	var player := CircleHitbox.create(START + Vector2(500.0, 0.0), 18.0)
	_step(boss, 4000.0, player)
	assert_eq(boss.get_charge().get_state(), DeathknightCharge.State.WINDUP)

	_step(boss, 500.0, player)
	assert_eq(boss.get_position(), START, "in der Warnung steht er")

	_step(boss, 500.0, player)
	var damage := 0.0
	for step in 3:
		damage += _step(boss, 100.0, player)

	assert_almost_eq(boss.get_position(), START + Vector2(330.0, 0.0), Vector2(0.0001, 0.0001))
	assert_eq(boss.get_hitbox().center, boss.get_position())
	assert_eq(damage, 0.0, "noch nicht bei der Figur")
	assert_eq(_step(boss, 100.0, player), 35.0, "Schritt 4 erreicht sie")


func test_the_hit_of_the_charge_goes_through_the_filter() -> void:
	var boss := _boss()
	var filter := RecordingFilter.new()
	boss.hit_filter = filter
	var player := CircleHitbox.create(START + Vector2(500.0, 0.0), 18.0)

	var damage := 0.0
	for step in 70:
		damage += _step(boss, 100.0, player)

	assert_eq(damage, 0.0, "der Filter lässt nichts durch")
	assert_eq(filter.mechanics, [CombatMechanic.Kind.DK_CHARGE] as Array[CombatMechanic.Kind])
