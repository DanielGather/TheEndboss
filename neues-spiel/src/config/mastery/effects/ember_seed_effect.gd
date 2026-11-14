class_name EmberSeedEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Glutsamen" (Rang 4, PRD Feuerball-Talentbaum 5, neu): Jeder direkte Treffer des
## Feuerballs hinterlässt eine Feuerpfütze. Sie macht eine Zeit lang in festen Takten jedem Gegner
## in ihr einen Anteil des Treffers als Schaden (`EmberPuddleField`).

@export_group("Glutsamen")
## Die Werte der Pfützen (Dauer, Radius, Schaden je Takt, Aussehen).
@export var puddle: FirePuddleParams


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.ember_seed = puddle


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_ember_seed(
		puddle.duration_ms, puddle.radius_px, puddle.damage_percent, puddle.tick_ms
	)


func validate() -> Array[String]:
	if puddle == null:
		return ["puddle fehlt."] as Array[String]
	return puddle.validate()
