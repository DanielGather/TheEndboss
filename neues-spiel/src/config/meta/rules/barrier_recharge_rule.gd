class_name BarrierRechargeRule
extends PassiveRuleDef
## Die Barriere lädt schneller (Gerinnung, Blutmagier, PRD Berufungen und Passivbaum 4.4): Nach der
## Wartezeit füllt sie sich um so viel Prozent schneller; die Wartezeit selbst bleibt. Mehrere
## Regeln zählen zusammen. Im Dungeon und im Boss-Kampf.

@export_group("Aufladen")
## So viel Prozent schneller lädt die Barriere. Beispiel: 20.
@export var recharge_speed_percent: float = 20.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("recharge_speed_percent", recharge_speed_percent)
