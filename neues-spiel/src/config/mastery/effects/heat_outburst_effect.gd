class_name HeatOutburstEffect
extends AbilityUpgradeEffect
## Glutstrahl-Talent "Glutausbruch" (Rang 3, nach Überhitzen, PRD Talentbäume der Zauber 7.2):
## Erreicht der Strahl an einem Ziel die volle Hitze, bricht sie einmal je Ziel aus: Alle Gegner im
## Umkreis um das Ziel (es selbst auch) nehmen den Schaden mehrerer Takte mit Hitze als vollen
## Treffer mit eigenem Krit-Wurf.

@export_group("Glutausbruch")
## Umkreis um das Ziel in Einheiten (größer als 0). Beispiel: 90.
@export var radius_px: float = 90.0
## Schaden in Takten mit Hitze (mindestens 1). Beispiel: 5.
@export var tick_count: int = 5


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.beam_talents
	talents.outburst_radius_px = maxf(talents.outburst_radius_px, radius_px)
	talents.outburst_tick_count = maxi(talents.outburst_tick_count, tick_count)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_beam_talents.describe_outburst(radius_px, tick_count)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	if tick_count < 1:
		problems.append("tick_count muss mindestens 1 sein (ist %d)." % tick_count)
	return problems
