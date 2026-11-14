class_name KoronaEffect
extends AbilityUpgradeEffect
## Meisterkarte "Korona" (Rang 5 nach Sonnenfeuer, PRD Feuerball-Talentbaum 5, neu): Der Feuerball
## zieht einen Flammenschweif hinter sich her, Pfützen entlang seiner Bahn, die eine Zeit lang jedem
## Gegner in ihnen Schaden machen. Jede Stufe der Karte hat ihren eigenen Effekt; es gilt der der
## höchsten Stufe.

@export_group("Korona")
## Die Werte der Pfützen des Schweifs (Dauer, Radius, Schaden je Takt in Prozent des Feuerballs,
## Aussehen).
@export var trail: FirePuddleParams
## Strecke zwischen zwei Pfützen des Schweifs in Einheiten (größer als 0). Beispiel: 60.
@export var drop_interval_px: float = 60.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_korona(trail, drop_interval_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_korona(trail.duration_ms, trail.damage_percent, trail.tick_ms)


func validate() -> Array[String]:
	if trail == null:
		return ["trail fehlt."] as Array[String]
	var problems := trail.validate()
	problems.append_array(ConfigChecks.find_positive_problems("drop_interval_px", drop_interval_px))
	return problems
