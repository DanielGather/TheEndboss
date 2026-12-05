class_name RollingEmberEffect
extends AbilityUpgradeEffect
## Pulsschlag-Talent "Rollende Glut" (Rang 5, nur mit Feuerwalze, PRD Talentbäume der Zauber 6): Die
## Walze lässt vor der Figur brennenden Boden liegen (eine Feuerpfütze in der Mitte des
## Halbkreises), aus vielen Würfen wird eine Spur. Mit der Rune Verweilen liegen beide Böden.

@export_group("Rollende Glut")
## Die Werte des Bodens: Dauer, Takt und Schaden je Takt in Prozent des Treffers (Beispiel: 2 s,
## Takt 0,5 s, 10 % = 20 % je Sekunde), Lebensraub-Anteil und Aussehen. `radius_px` gilt nicht:
## Der Boden ist so groß wie `radius_percent` der Walze.
@export var puddle: FirePuddleParams
## Radius des Bodens in Prozent der Reichweite der Walze (über 0, höchstens 100). Beispiel: 50.
@export var radius_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.pulse_talents.rolling_ember = puddle
	tally.pulse_talents.rolling_ember_radius_percent = radius_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.pulse_talents.forms.describe_rolling_ember(
		puddle.duration_ms, puddle.damage_percent * 1000.0 / puddle.tick_ms
	)


func validate() -> Array[String]:
	if puddle == null:
		return ["puddle fehlt."] as Array[String]
	var problems := puddle.validate()
	problems.append_array(_find_percent_problems(radius_percent))
	return problems
