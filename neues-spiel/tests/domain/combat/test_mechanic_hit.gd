extends GutTest

# Neu (PRD Boss4_Archivar, Abschnitte 4, 6.4 und 15): Prozent-Schaden und tödliche Treffer. Figur
# mit 200 Leben.

var vitals: PlayerVitals


class FixedFilter:
	extends PlayerHitFilter
	var lets_through: bool = false
	var asked: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, damage: float) -> float:
		asked.append(mechanic)
		return damage if lets_through else 0.0


func before_each() -> void:
	vitals = PlayerVitals.create(200.0)


func _percent(ignores: bool = false) -> MechanicHit:
	return MechanicHit.percent(CombatMechanic.Kind.ARCHIVIST_BOLT, 0.4, ignores)


func test_a_percent_hit_costs_a_share_of_the_maximum() -> void:
	vitals.take_damage(50.0)

	assert_true(_percent().apply_to(vitals))
	assert_eq(vitals.hp, 70.0)


func test_invulnerability_protects_from_percent_unless_ignored() -> void:
	vitals.grant_invulnerability(500.0)

	assert_false(_percent().apply_to(vitals))
	assert_eq(vitals.hp, 200.0)
	assert_true(_percent(true).apply_to(vitals))
	assert_eq(vitals.hp, 120.0)


# PRD Berufungen und Passivbaum 5.2, Etappe 6: Mit Geisterhaut (maximales Leben 1) rechnet der
# Anteil vom Leben vor der Umwandlung und trifft die Barriere voll.
func test_with_ghost_skin_a_percent_hit_counts_from_the_life_before() -> void:
	var rules := CharacterRules.create([LifeToBarrierRule.new()] as Array[PassiveRuleDef])
	var ghost := PlayerVitals.create(200.0, BarrierConfig.new(), rules)
	ghost.set_maximums(200.0, 0.0)
	var pool_before := ghost.barrier + ghost.hp

	assert_true(_percent().apply_to(ghost))
	assert_almost_eq(pool_before - (ghost.barrier + ghost.hp), 80.0, 0.0001)


func test_a_lethal_hit_kills_an_invulnerable_player() -> void:
	vitals.grant_invulnerability(500.0)

	assert_true(MechanicHit.lethal(CombatMechanic.Kind.ARCHIVIST_BOLT).apply_to(vitals))
	assert_eq(vitals.hp, 0.0)


func test_a_dead_player_takes_no_hit() -> void:
	vitals.take_damage(200.0)

	assert_false(_percent().apply_to(vitals))


func test_the_simulation_may_dodge_mechanics_but_no_damage_check() -> void:
	var dodging := FixedFilter.new()

	assert_false(MechanicHit.lethal(CombatMechanic.Kind.ARCHIVIST_BOLT).passes(dodging))
	assert_eq(dodging.asked, [CombatMechanic.Kind.ARCHIVIST_BOLT] as Array[CombatMechanic.Kind])
	assert_true(MechanicHit.damage_check().passes(dodging))
	dodging.lets_through = true
	assert_true(_percent().passes(dodging))
	assert_true(_percent().passes(null), "im Spiel trifft er immer")


# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1): Ein Treffer "Anteil des maximalen
# Lebens" trifft zuerst die Barriere (40 % von 200 = 80, Barriere 50, Rest 30 aufs Leben); ein
# tödlicher Treffer und der Schadens-Check der Wut gehen an ihr vorbei.
func test_a_percent_hit_hits_the_barrier_first() -> void:
	vitals.set_maximums(200.0, 50.0)

	assert_true(_percent().apply_to(vitals))

	assert_eq(vitals.barrier, 0.0)
	assert_eq(vitals.hp, 170.0)


func test_a_lethal_hit_and_the_damage_check_ignore_the_barrier() -> void:
	for hit: MechanicHit in [
		MechanicHit.lethal(CombatMechanic.Kind.ARCHIVIST_BOLT), MechanicHit.damage_check()
	]:
		var shielded := PlayerVitals.create(200.0)
		shielded.set_maximums(200.0, 500.0)

		assert_true(hit.apply_to(shielded))

		assert_false(shielded.is_alive())
		assert_eq(shielded.barrier, 500.0)
