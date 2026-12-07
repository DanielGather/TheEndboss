class_name FinalStats
extends RefCounted
## Die Endwerte eines Charakters: je Charakterwert eine Aufschlüsselung (FinalStats in TheIdle).
## Fähigkeiten lesen ihre Zahlen hier (Regel 9), z. B. `final_stats.attack_damage.total`.
## Entsteht in `StatCalculator.compute_stats`; ein neues Objekt ist mit Nullwerten gefüllt.

var max_hp: StatBreakdown = StatBreakdown.new()
var hp_regen: StatBreakdown = StatBreakdown.new()
var attack_damage: StatBreakdown = StatBreakdown.new()
var move_speed: StatBreakdown = StatBreakdown.new()
var crit_chance: StatBreakdown = StatBreakdown.new()
var crit_damage: StatBreakdown = StatBreakdown.new()
var lifesteal: StatBreakdown = StatBreakdown.new()
var cooldown_reduction: StatBreakdown = StatBreakdown.new()
var area_of_effect: StatBreakdown = StatBreakdown.new()
var status_power: StatBreakdown = StatBreakdown.new()
var barrier: StatBreakdown = StatBreakdown.new()


## Der Grundwert des Angriffsschadens, mit dem ein Treffer rechnet, bevor der Prozent-Topf wirkt
## (PRD Schadensrechnung wie in PoE, Daniel 07.12.): der Stab mal Qualität und mal den
## Prozent-Knoten des Passivbaums, also `total` ohne die Prozente von Ausrüstung und Passivbaum.
## Wer nur `total` setzt (Simulation, Testfiguren), hat ihn ganz als Grundwert.
func get_attack_base() -> float:
	return attack_damage.total / (1.0 + get_attack_increased())


## Die Prozente auf den Angriffsschaden aus Ausrüstung, Rahmen und Passivbaum als Anteil
## (0,12 = +12 %). Sie kommen in denselben Topf wie die Zuschläge von Runen, Karten und Talenten.
func get_attack_increased() -> float:
	return attack_damage.flat_bonus


func get_breakdown(stat_key: Stats.StatKey) -> StatBreakdown:
	var breakdown: StatBreakdown = null
	match stat_key:
		Stats.StatKey.MAX_HP:
			breakdown = max_hp
		Stats.StatKey.HP_REGEN:
			breakdown = hp_regen
		Stats.StatKey.ATTACK_DAMAGE:
			breakdown = attack_damage
		Stats.StatKey.MOVE_SPEED:
			breakdown = move_speed
		Stats.StatKey.CRIT_CHANCE:
			breakdown = crit_chance
		Stats.StatKey.CRIT_DAMAGE:
			breakdown = crit_damage
		Stats.StatKey.LIFESTEAL:
			breakdown = lifesteal
		Stats.StatKey.COOLDOWN_REDUCTION:
			breakdown = cooldown_reduction
		Stats.StatKey.AREA_OF_EFFECT:
			breakdown = area_of_effect
		Stats.StatKey.STATUS_POWER:
			breakdown = status_power
		Stats.StatKey.BARRIER:
			breakdown = barrier
		_:
			assert(false, "Unbekannter StatKey: %d" % stat_key)
	return breakdown


func set_breakdown(stat_key: Stats.StatKey, new_breakdown: StatBreakdown) -> void:
	match stat_key:
		Stats.StatKey.MAX_HP:
			max_hp = new_breakdown
		Stats.StatKey.HP_REGEN:
			hp_regen = new_breakdown
		Stats.StatKey.ATTACK_DAMAGE:
			attack_damage = new_breakdown
		Stats.StatKey.MOVE_SPEED:
			move_speed = new_breakdown
		Stats.StatKey.CRIT_CHANCE:
			crit_chance = new_breakdown
		Stats.StatKey.CRIT_DAMAGE:
			crit_damage = new_breakdown
		Stats.StatKey.LIFESTEAL:
			lifesteal = new_breakdown
		Stats.StatKey.COOLDOWN_REDUCTION:
			cooldown_reduction = new_breakdown
		Stats.StatKey.AREA_OF_EFFECT:
			area_of_effect = new_breakdown
		Stats.StatKey.STATUS_POWER:
			status_power = new_breakdown
		Stats.StatKey.BARRIER:
			barrier = new_breakdown
		_:
			assert(false, "Unbekannter StatKey: %d" % stat_key)
