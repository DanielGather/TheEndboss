class_name FirewaveEchoEffect
extends AbilityUpgradeEffect
## Wandlung der Feuerwelle „Nachhall“ (PRD Fähigkeiten-Wandlung 4.2): Am Rand prallt die Welle ab
## und läuft zurück; dabei trifft sie jeden Gegner in ihrer Fläche noch einmal. Preis: längere
## Abklingzeit. Faktoren auf die effektiven Werte (Regel 9).

@export_group("Nachhall")
## Zeit vom Puls bis zum Treffer der zurücklaufenden Welle in Millisekunden (größer als 0).
## Beispiel: 450.
@export var echo_delay_ms: float = 450.0
## Schaden des Rücklaufs als Anteil des Pulses (größer als 0). Beispiel: 1 = gleich stark.
@export var echo_damage_multiplier: float = 1.0

@export_group("Preis")
## Faktor auf die Zeit zwischen zwei Pulsen (mindestens 1). Beispiel: 1,25 = +25 %.
@export var interval_multiplier: float = 1.25


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.firewave_echo = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_cooldown_price(interval_multiplier)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("echo_delay_ms", echo_delay_ms))
	problems.append_array(
		ConfigChecks.find_positive_problems("echo_damage_multiplier", echo_damage_multiplier)
	)
	if not is_finite(interval_multiplier) or interval_multiplier < 1.0:
		problems.append(
			"interval_multiplier muss mindestens 1 sein (ist %s)." % interval_multiplier
		)
	return problems
