class_name EmberSeedEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Glutsamen" (Rang 4, PRD Feuerball-Talentbaum 5, neu): Jeder direkte Treffer des
## Feuerballs hinterlässt eine Feuerpfütze. Sie macht eine Zeit lang in festen Takten jedem Gegner
## in ihr einen Anteil des Treffers als Schaden (`EmberPuddleField`).

@export_group("Glutsamen")
## Wie lange eine Pfütze brennt, in Millisekunden (größer als 0). Beispiel: 2000 = 2 s.
@export var duration_ms: float = 2000.0
## Radius der Pfütze in Einheiten (größer als 0). Beispiel: 50.
@export var radius_px: float = 50.0
## Schaden je Takt in Prozent des Treffers (größer als 0, höchstens 100). Beispiel: 20.
@export var damage_percent: float = 20.0
## Abstand der Takte in Millisekunden (größer als 0). Beispiel: 500.
@export var tick_ms: float = 500.0
## Wie stark der Pfützenschaden Lebensraub auslöst, 0 bis 1. PRD-Startwert: 0,1.
@export var lifesteal_coefficient: float = 0.1
## Höchstens so viele Pfützen zugleich; darüber geht die älteste (mindestens 1). Beispiel: 40.
@export var max_puddles: int = 40

@export_group("Aussehen")
## Füllfarbe einer frischen Pfütze (die Deckkraft sinkt mit der verbleibenden Zeit).
@export var fill_color: Color = Color(1.0, 0.42, 0.1, 0.45)
## Farbe des Randes.
@export var edge_color: Color = Color(1.0, 0.7, 0.25, 0.7)
## Breite des Randes in Einheiten (mindestens 0).
@export var edge_width_px: float = 2.0
## Zeichenreihenfolge (`z_index`), negativ = unter den Gegnern. Beispiel: -1.
@export var z_index: int = -1


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.ember_seed = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_ember_seed(duration_ms, radius_px, damage_percent, tick_ms)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("duration_ms", duration_ms))
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(_find_percent_problems(damage_percent))
	problems.append_array(ConfigChecks.find_positive_problems("tick_ms", tick_ms))
	problems.append_array(
		ConfigChecks.find_range_problems("lifesteal_coefficient", lifesteal_coefficient, 0.0, 1.0)
	)
	if max_puddles < 1:
		problems.append("max_puddles muss mindestens 1 sein (ist %d)." % max_puddles)
	problems.append_array(ConfigChecks.find_non_negative_problems("edge_width_px", edge_width_px))
	return problems
