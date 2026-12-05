class_name ImplosionEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Implosion" (Rang 4, Form, nach Etappe 0 angepasst, PRD Talentbäume der Zauber
## 6): Der Puls zieht jeden Getroffenen zur Mitte (mit der Rune Strudel gilt der stärkere Zug), kurz
## danach trifft ein Mittelschlag alle, die dann nahe der Mitte stehen. Kein Innen-Zuschlag (der
## wäre die Meisterschaft Brennpunkt).

@export_group("Implosion")
## So weit zieht der Puls jeden Getroffenen zur Mitte, höchstens bis dorthin, in Einheiten (größer
## als 0). Beispiel: 50.
@export var pull_px: float = 50.0
## Radius des Mittelschlags in Prozent des Pulses (größer als 0, höchstens 100). Beispiel: 40.
@export var center_radius_percent: float = 40.0
## Schaden des Mittelschlags in Prozent eines Wurfs (größer als 0, höchstens 100). Beispiel: 50.
@export var center_damage_percent: float = 50.0
## So viele Millisekunden nach dem Puls kommt der Mittelschlag (größer als 0; die Gegner sind dann
## schon gezogen). Beispiel: 150.
@export var center_delay_ms: float = 150.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.pulse_talents
	talents.form = PulseTalents.Form.IMPLOSION
	talents.implosion_pull_px = maxf(talents.implosion_pull_px, pull_px)
	talents.center_radius_percent = maxf(talents.center_radius_percent, center_radius_percent)
	talents.center_damage_percent = maxf(talents.center_damage_percent, center_damage_percent)
	talents.center_delay_ms = center_delay_ms


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_implosion(pull_px, center_damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("pull_px", pull_px)
	problems.append_array(_find_percent_problems(center_radius_percent))
	problems.append_array(_find_percent_problems(center_damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("center_delay_ms", center_delay_ms))
	return problems
