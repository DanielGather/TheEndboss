class_name FirewaveHeartbeatEffect
extends AbilityUpgradeEffect
## Wandlung der Feuerwelle „Herzschlag“ (PRD Fähigkeiten-Wandlung 4.2): Die Welle pocht fast jede
## Sekunde; mit dem zweiten Puls von Stufe 5 wird daraus ein Doppelschlag. Preis: kleinerer Radius
## und viel weniger Schaden je Puls. Faktoren auf die effektiven Werte (Regel 9); Schnellzauber und
## Abklingzeitverringerung wirken weiter.

@export_group("Herzschlag")
## Faktor auf die Zeit zwischen zwei Pulsen (größer als 0, höchstens 1). Beispiel: 0,25 (3,4 s →
## 0,85 s).
@export var interval_multiplier: float = 0.25

@export_group("Preis")
## Faktor auf den Radius (größer als 0, höchstens 1). Beispiel: 0,6.
@export var radius_multiplier: float = 0.6
## Faktor auf den Schaden je Puls (größer als 0, höchstens 1). Beispiel: 0,4.
@export var damage_multiplier: float = 0.4


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.firewave_heartbeat = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_heartbeat(radius_multiplier, damage_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if (
		not is_finite(interval_multiplier)
		or interval_multiplier <= 0.0
		or interval_multiplier > 1.0
	):
		problems.append(
			(
				"interval_multiplier muss größer als 0 und höchstens 1 sein (ist %s)."
				% interval_multiplier
			)
		)
	if not is_finite(radius_multiplier) or radius_multiplier <= 0.0 or radius_multiplier > 1.0:
		problems.append(
			"radius_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % radius_multiplier
		)
	if not is_finite(damage_multiplier) or damage_multiplier <= 0.0 or damage_multiplier > 1.0:
		problems.append(
			"damage_multiplier muss größer als 0 und höchstens 1 sein (ist %s)." % damage_multiplier
		)
	return problems
