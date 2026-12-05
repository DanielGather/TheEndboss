class_name FrostCascadeEffect
extends AbilityUpgradeEffect
## Meisterkarte "Frostkaskade" (nach Frostkern und Meisterkarte, PRD Talentbäume der Zauber 7.1):
## Friert die Kälte des Frostkerns einen Gegner ein, platzt er ein Bild später selbst wie ein
## kleiner Frostkern, höchstens so viele je Wurf. Stufe 2: größerer Umkreis, mehr je Wurf.

@export_group("Frostkaskade")
## Umkreis des kleinen Frostkerns in Einheiten (größer als 0). Beispiel: 70.
@export var radius_px: float = 70.0
## Höchstens so viele kleine Frostkerne je Wurf (mindestens 1). Beispiel: 4.
@export var max_count: int = 4


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.cascade_radius_px = maxf(talents.cascade_radius_px, radius_px)
	talents.cascade_max = maxi(talents.cascade_max, max_count)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.forms.describe_frost_cascade(radius_px, max_count)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("radius_px", radius_px)
	if max_count < 1:
		problems.append("max_count muss mindestens 1 sein (ist %d)." % max_count)
	return problems


## Ein Frost-Talent: Mit Blitzwechsel wirkt es nicht (der Talente-Screen sagt es).
func get_required_element() -> Element.Kind:
	return Element.Kind.FROST
