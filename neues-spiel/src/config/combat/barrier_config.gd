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

@export_group("Aussehen")
## Akzentfarbe der Barriere (Regel 14): Balken, Hülle, Welle und Scherben. Gleich der Farbe des
## Rahmen-Typs „Schutz“, der sie gibt (Arkan-Cyan), klar anders als Frost und Deathknight-Eisblau.
@export var accent_color: Color = Color(0.0, 0.94, 1.0, 1.0)
## Balken, Hülle, Welle, Brechen und Schimmer (PRD 4.3).
@export var look: BarrierLook = BarrierLook.new()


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
	if look == null:
		problems.append("look fehlt (Aussehen der Barriere).")
	else:
		problems.append_array(look.validate())
	if accent_color.a <= 0.0:
		problems.append("accent_color ist durchsichtig.")
	return problems
