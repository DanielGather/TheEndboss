class_name BarrierConfig
extends Resource
## Die Barriere der Figur (PRD Barriere, Schwarzglut und Verderben 4.1): eine Schicht vor dem Leben,
## die Schaden zuerst abfängt und sich von selbst wieder auflädt. Wie groß sie ist, sagt der
## Charakterwert `barrier` (Regel 9); hier steht nur, wie sie sich auflädt. Gilt im Dungeon und im
## Boss-Kampf (`PlayerCombatConfig.barrier`).

@export_group("Aufladen")
## So lange (Millisekunden) ohne erlittenen Schaden, bis sich die Barriere wieder auflädt. Jeder
## Treffer setzt die Wartezeit neu, auch einer, den die Barriere ganz schluckt. Start: 4000.
@export var recharge_delay_ms: float = 4000.0
## So viel Prozent der vollen Barriere lädt sie nach der Wartezeit je Sekunde (25 = in 4 s voll).
## Start: 25.
@export var recharge_per_s_percent: float = 25.0


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(recharge_delay_ms) or recharge_delay_ms < 0.0:
		problems.append(
			"recharge_delay_ms muss endlich und mindestens 0 sein (ist %s)." % recharge_delay_ms
		)
	problems.append_array(
		ConfigChecks.find_positive_problems("recharge_per_s_percent", recharge_per_s_percent)
	)
	return problems
