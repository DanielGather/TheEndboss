class_name CardStrengthTexts
extends Resource
## Die Stärke-Texte der Karten aus dem PRD Karten, Builds und Entwicklungen (Mehr-Topf, Preise,
## Bedingungs-Karten). Ein eigener Teil der `UpgradeStrengthTexts`, damit deren Datei nicht weiter
## wächst. Platzhalter wie dort: `{percent}`, `{amount}`, `{count}`, `{threshold}`.

@export_group("Mehr-Topf und Preise")
## Topf „mehr Schaden“ (multiplikativ, PRD 4.7); Platzhalter `{percent}`.
@export var more_damage_format: String = "{percent} % mehr Schaden"
## Zusatz, wenn der Bonus nur mit einem einzigen Element gilt (Reinheit).
@export var single_element_suffix: String = ", solange alle Fähigkeiten ein Element haben"
## Preis: ein Geschoss weniger (Einzahl); Platzhalter `{count}`.
@export var fewer_projectile_format: String = "−{count} Geschoss je Wurf (mindestens 1)"
## Preis: mehrere Geschosse weniger (Mehrzahl); Platzhalter `{count}`.
@export var fewer_projectiles_format: String = "−{count} Geschosse je Wurf (mindestens 1)"
## Preis: weniger maximales Leben; Platzhalter `{percent}`.
@export var max_life_price_format: String = "−{percent} % maximales Leben"

@export_group("Bedingungen am Treffer")
## Schwelbrand; Platzhalter `{amount}`.
@export var damage_vs_burning_format: String = "+{amount} % erhöhter Schaden gegen Brennende"
## Hinrichtung; Platzhalter `{amount}` und `{threshold}`.
@export var low_life_format: String = "+{amount} % erhöhter Schaden unter {threshold} % Leben"
## Spannungsspitze; Platzhalter `{amount}`.
@export var crit_vs_shocked_format: String = "+{amount} Punkte Krit-Chance gegen Geschockte"
## Auftakt.
@export var first_hit_crit_text: String = "Der erste Treffer auf jeden Gegner ist kritisch"
## Funkenzünder; Platzhalter `{amount}` (Faktor).
@export var crit_status_format: String = "Krits legen Zustände {amount}-mal so stark auf"
## Lebensfunke; Platzhalter `{amount}` (Faktor).
@export var crit_lifesteal_format: String = "Lebensraub bei Krits {amount}-mal so hoch"


func describe_more_damage(percent: float, single_element: bool) -> String:
	var text := more_damage_format.format({"percent": UpgradeStrengthTexts.format_number(percent)})
	return text + single_element_suffix if single_element else text


func describe_fewer_projectiles(count: int) -> String:
	var template := fewer_projectile_format if count == 1 else fewer_projectiles_format
	return template.format({"count": str(count)})


func describe_max_life_price(percent: float) -> String:
	return max_life_price_format.format({"percent": UpgradeStrengthTexts.format_number(percent)})


func describe_hit_rule(
	rule: CardHitRuleEffect.Rule, amount: float, threshold_percent: float
) -> String:
	var values := {
		"amount": UpgradeStrengthTexts.format_number(amount),
		"threshold": UpgradeStrengthTexts.format_number(threshold_percent),
	}
	match rule:
		CardHitRuleEffect.Rule.DAMAGE_VS_BURNING:
			return damage_vs_burning_format.format(values)
		CardHitRuleEffect.Rule.DAMAGE_VS_LOW_LIFE:
			return low_life_format.format(values)
		CardHitRuleEffect.Rule.CRIT_CHANCE_VS_SHOCKED:
			return crit_vs_shocked_format.format(values)
		CardHitRuleEffect.Rule.FIRST_HIT_CRIT:
			return first_hit_crit_text
		CardHitRuleEffect.Rule.CRIT_STATUS_FACTOR:
			return crit_status_format.format(values)
	return crit_lifesteal_format.format(values)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for property: Dictionary in get_property_list():
		var property_name: String = property.name
		if not property_name.ends_with("_format") and not property_name.ends_with("_text"):
			continue
		if str(get(property_name)).is_empty():
			problems.append("%s fehlt." % property_name)
	return problems
