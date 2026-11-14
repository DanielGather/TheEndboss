class_name BurnEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Brand" (Rang 3, PRD Feuerball-Talentbaum 5, neu): Jeder Treffer des Feuerballs
## entzündet den Gegner; er brennt eine Zeit lang und nimmt in festen Takten Schaden, je Sekunde
## einen Anteil des entzündenden Treffers. Ein neuer Treffer frischt die Zeit auf, es gilt der
## stärkere Brand. Der Brandschaden zählt als Feuerball (Kills für seinen Baum).

@export_group("Brand")
## Wie lange ein getroffener Gegner brennt, in Millisekunden (größer als 0). Beispiel: 3000 = 3 s.
@export var duration_ms: float = 3000.0
## Schaden je Sekunde in Prozent des entzündenden Treffers (größer als 0, höchstens 100). Beispiel:
## 15 = 15 % pro Sekunde.
@export var damage_per_s_percent: float = 15.0
## Abstand der Schadenstakte in Millisekunden (größer als 0); je Takt der passende Anteil. Beispiel:
## 500 = zwei Takte pro Sekunde.
@export var tick_ms: float = 500.0
## Wie stark der Brandschaden Lebensraub auslöst, 0 bis 1 (1 = voll). PRD-Startwert: 0,1.
@export var lifesteal_coefficient: float = 0.1
## Farbton des brennenden Gegners (mal das Bild, Weiß = unverändert).
@export var tint_color: Color = Color(1.0, 0.55, 0.3)


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_burn(
		duration_ms, damage_per_s_percent, tick_ms, lifesteal_coefficient, tint_color
	)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_burn(duration_ms, damage_per_s_percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	problems.append_array(_find_percent_problems(damage_per_s_percent))
	problems.append_array(ConfigChecks.find_positive_problems("tick_ms", tick_ms))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	return problems
