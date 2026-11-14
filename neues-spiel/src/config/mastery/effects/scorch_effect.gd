class_name ScorchEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Versengen" (Rang 2, PRD Feuerball-Talentbaum 5, neu): Jeder Treffer des
## Feuerballs versengt den Gegner; versengt nimmt er eine Zeit lang mehr Schaden aus allen Quellen.
## Ein neuer Treffer frischt die Zeit auf, der Zuschlag stapelt nicht.

@export_group("Versengen")
## Wie lange ein getroffener Gegner versengt bleibt, in Millisekunden (größer als 0). Beispiel:
## 3000 = 3 s.
@export var duration_ms: float = 3000.0
## Wie viel mehr Schaden ein versengter Gegner nimmt, in Prozent (größer als 0, höchstens 100).
## Beispiel: 10 = 10 % mehr.
@export var damage_taken_percent: float = 10.0
## Farbton des versengten Gegners (mal das Bild, Weiß = unverändert).
@export var tint_color: Color = Color(1.0, 0.7, 0.45)


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_scorch(duration_ms, damage_taken_percent, tint_color)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_scorch(duration_ms, damage_taken_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	problems.append_array(_find_percent_problems(damage_taken_percent))
	return problems
