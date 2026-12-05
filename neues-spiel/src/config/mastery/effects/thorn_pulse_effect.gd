class_name ThornPulseEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Dornenschlag" (Rang 3, PRD Talentbäume der Zauber 6): Nimmt die Figur Schaden,
## pulst der Pulsschlag sofort um sie mit einem Teil des Schadens, höchstens einmal je Sperrzeit.
## Dieser Puls zählt nicht als Wurf und nicht als Treffer für Auslöser (`AbilityHit.is_minor_tick`).
## Nur am Pulsschlag als Hauptzauber (`DungeonSpellcaster`).

@export_group("Dornenschlag")
## Schaden des Pulses in Prozent eines Wurfs (größer als 0, höchstens 100). Beispiel: 50.
@export var damage_percent: float = 50.0
## Höchstens ein Puls je so vielen Millisekunden (größer als 0). Beispiel: 1000.
@export var cooldown_ms: float = 1000.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.pulse_talents.thorn_damage_percent = damage_percent
	tally.pulse_talents.thorn_cooldown_ms = cooldown_ms


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.describe_thorn_pulse(damage_percent, cooldown_ms)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	problems.append_array(ConfigChecks.find_positive_problems("cooldown_ms", cooldown_ms))
	return problems
