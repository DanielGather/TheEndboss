extends GutTest

# Neu, ohne Vorbild in TheIdle (Wunsch von Daniel vom 21.11.2026): die Fessel der Wut im Zustand
# des Deathknight. Unter 30 % Leben (`enrage_hp_ratio` des Sturms) wird aus dem Todesgriff die
# Fessel mit 2 Ketten (Config des Tests); sobald sie hält, warnt der Sturm 2,5 s lang in Richtung
# der Figur und stürmt dann (35 Schaden, Tempo 1100). Wer noch gefesselt ist, kann nicht zur Seite:
# Der Treffer geht nie durch den Filter der Simulation. Ist der Sturm vorbei, lassen die Ketten
# los; wer die Glieder vorher zerschießt, kann ausweichen. Ohne Schild, ohne Frostnova, der Boss
# läuft sonst nicht (Tempo 0,0001); normale Stürme sind aus. Boss bei (900, 506,5), 100 Leben,
# 75 Schaden genommen (25 %); die Figur 400 weiter rechts.

const START: Vector2 = Vector2(900.0, 506.5)
const AT: Vector2 = START + Vector2(400.0, 0.0)
const BOSS_ID: int = 0


## Lässt keinen Schaden durch (die Figur weicht immer aus).
class DodgingFilter:
	extends PlayerHitFilter

	func filter(_mechanic: CombatMechanic.Kind, _damage: float) -> float:
		return 0.0


func _boss(damage_taken: float = 75.0, chain_damage_per_s: float = 10.0) -> DeathknightState:
	var config := DeathknightFixture.still_config()
	config.death_grip = DeathGripConfig.new()
	config.death_grip.root_min_chains = 2
	config.death_grip.root_max_chains = 2
	config.death_grip.damage_per_s = chain_damage_per_s
	config.charge = DeathknightChargeConfig.new()
	config.charge.enabled = false
	config.shield = BossShieldConfig.new()
	config.shield.max_shield = 0.0
	config.shield.start_shield = 0.0
	config.area_cast = AreaCastConfig.new()
	var boss := DeathknightState.create(config, START)
	boss.take_damage(damage_taken)
	return boss


func _step(boss: DeathknightState, delta_ms: float, player: CircleHitbox) -> float:
	return boss.advance(delta_ms, player, DeathknightFixture.ARENA_SIZE, DeathknightFixture.rng())


## Die Figur bleibt, wo die Fessel sie hält (oder an `free_at`, sobald sie frei ist); Schritte von
## 100 ms, bis der Sturm vorbei ist. Gibt den Schaden an der Figur zusammen zurück.
func _run_until_the_charge_is_over(boss: DeathknightState, free_at: Vector2 = AT) -> float:
	var damage := 0.0
	for step in 100:
		var constraint := boss.get_player_constraint()
		var center := constraint.center if constraint != null else free_at
		damage += _step(boss, 100.0, CircleHitbox.create(center, 18.0))
		if boss.get_charge().get_state() == DeathknightCharge.State.IDLE:
			break
	return damage


func _rooted_boss(damage_taken: float = 75.0, chain_damage_per_s: float = 10.0) -> DeathknightState:
	var boss := _boss(damage_taken, chain_damage_per_s)
	var player := CircleHitbox.create(AT, 18.0)
	_step(boss, 3000.0, player)
	_step(boss, 800.0, player)
	return boss


func test_in_the_rage_the_chains_hold_and_the_boss_charges_at_the_player() -> void:
	var boss := _rooted_boss()

	assert_eq(boss.get_death_grip().get_state(), DeathGripAbility.State.ROOTED)
	assert_eq(boss.get_player_constraint().center, AT)
	assert_eq(boss.get_targets(BOSS_ID).size(), 3, "der Boss und zwei Glieder")
	var charge := boss.get_charge()
	assert_eq(charge.get_state(), DeathknightCharge.State.WINDUP)
	assert_eq(charge.get_origin(), START)
	assert_eq((charge.get_end() - START).normalized(), Vector2.RIGHT, "auf die Figur")

	_step(boss, 1250.0, CircleHitbox.create(AT, 18.0))

	assert_almost_eq(charge.get_windup_progress(), 0.5, 0.0001, "2,5 s Warnung")
	assert_eq(boss.get_position(), START, "er steht, solange er warnt")


func test_a_held_player_takes_the_charge_even_in_the_simulation() -> void:
	var boss := _rooted_boss(75.0, 0.0)
	boss.hit_filter = DodgingFilter.new()

	assert_eq(_run_until_the_charge_is_over(boss), 35.0)


func test_after_the_charge_the_chains_let_go() -> void:
	var boss := _rooted_boss()

	_run_until_the_charge_is_over(boss)

	assert_eq(boss.get_death_grip().get_state(), DeathGripAbility.State.IDLE)
	assert_null(boss.get_player_constraint())


func test_the_chains_hurt_until_the_charge_is_over() -> void:
	# 2,5 s Warnung, Sturm bis zum Rand (gut 0,76 s), 0,8 s Erholung: gut 4 s, also 8 Takte.
	var boss := _rooted_boss()

	assert_eq(_run_until_the_charge_is_over(boss), 35.0 + 40.0)


func test_a_player_who_shot_the_links_can_step_aside() -> void:
	var boss := _rooted_boss()
	for target: CombatTarget in boss.get_targets(BOSS_ID).slice(1):
		boss.take_damage_on(target.target_id, 8.0, BOSS_ID)
	assert_null(boss.get_player_constraint())

	var damage := _run_until_the_charge_is_over(boss, AT + Vector2(0.0, 200.0))

	assert_eq(damage, 0.0, "der Sturm geht weiter, trifft aber nicht")


func test_above_the_rage_the_grip_pulls_as_before() -> void:
	var boss := _rooted_boss(30.0)

	assert_eq(boss.get_death_grip().get_state(), DeathGripAbility.State.BOUND)
	assert_eq(boss.get_charge().get_state(), DeathknightCharge.State.IDLE)
