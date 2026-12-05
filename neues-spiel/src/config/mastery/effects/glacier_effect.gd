class_name GlacierEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Gletscher" (Rang 4, Form, PRD Talentbäume der Zauber 7.1): Am Ende ihrer Bahn
## (Reichweite, letzter Durchschlag oder Rand der Welt) bleibt die Lanze als Eiswand quer zur
## Flugrichtung stehen. Wer sie berührt, steht still (Elite auch) und nimmt im Takt einen Anteil
## des Treffers als Nebentakt, der den Zustand des Elements auflegt (kein Krit). Höchstens so viele
## Wände, die älteste schmilzt.

@export_group("Gletscher")
## So lange steht eine Wand in Millisekunden (größer als 0). Beispiel: 3000.
@export var duration_ms: float = 3000.0
## Länge der Wand quer zur Flugrichtung in Einheiten (größer als 0). Beispiel: 120.
@export var length_px: float = 120.0
## Breite der Wand in Einheiten (größer als 0). Beispiel: 24.
@export var width_px: float = 24.0
## Abstand der Nebentakte in Millisekunden (größer als 0). Beispiel: 500.
@export var tick_ms: float = 500.0
## Schaden je Nebentakt in Prozent des Lanzentreffers (größer als 0, höchstens 100). Beispiel: 15.
@export var tick_percent: float = 15.0
## Höchstens so viele Wände gleichzeitig (mindestens 1). Beispiel: 3.
@export var max_walls: int = 3


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.form = FrostLanceTalents.Form.GLACIER
	talents.wall_duration_ms = duration_ms
	talents.wall_length_px = length_px
	talents.wall_width_px = width_px
	talents.wall_tick_ms = tick_ms
	talents.wall_tick_percent = maxf(talents.wall_tick_percent, tick_percent)
	talents.wall_max_count = maxi(talents.wall_max_count, max_walls)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_glacier(
		duration_ms, length_px, tick_percent, max_walls
	)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("duration_ms", duration_ms)
	problems.append_array(ConfigChecks.find_positive_problems("length_px", length_px))
	problems.append_array(ConfigChecks.find_positive_problems("width_px", width_px))
	problems.append_array(ConfigChecks.find_positive_problems("tick_ms", tick_ms))
	problems.append_array(_find_percent_problems(tick_percent))
	if max_walls < 1:
		problems.append("max_walls muss mindestens 1 sein (ist %d)." % max_walls)
	return problems
