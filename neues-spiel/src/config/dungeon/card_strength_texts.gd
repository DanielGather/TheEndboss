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

@export_group("Mechanik-Karten")
## Mehrfachschuss, ein Geschoss; Platzhalter `{count}`.
@export var extra_projectile_format: String = "+{count} Geschoss je Wurf"
## Mehrfachschuss, mehrere Geschosse; Platzhalter `{count}`.
@export var extra_projectiles_format: String = "+{count} Geschosse je Wurf"
## Gabelung; Platzhalter `{count}` (Zahl der Äste mehr).
@export var fork_format: String = "Der erste Sprung teilt sich (+{count} Ast)"
## Kettenwucht; Platzhalter `{percent}`.
@export var jump_growth_format: String = "Jeder Sprung +{percent} % stärker als der davor"
## Prellschuss; Platzhalter `{count}` (Einzahl).
@export var bounce_format: String = "Geschosse prallen {count}-mal ab (mit Abpraller doppelt)"
## Spürsinn; Platzhalter `{amount}` (Grad je Sekunde).
@export var seek_format: String = "Geschosse lenken {amount}° je s (mit Zielsuche doppelt)"
## Wirbelsog; Platzhalter `{amount}`.
@export var area_pull_format: String = "Flächen ziehen {amount} px zur Mitte (mit Strudel doppelt)"
## Bebenecho; Platzhalter `{percent}` und `{seconds}`.
@export var area_echo_format: String = "Flächen wiederholen sich nach {seconds} s mit {percent} %"
## Fernsprung; Platzhalter `{amount}`.
@export var jump_range_format: String = "+{amount} % Sprungweite"
## Rückkopplung; Platzhalter `{amount}`.
@export var feedback_format: String = "Heilt {amount} % Leben je getroffenem Gegner"
## Zweite Schicht; Platzhalter `{percent}`.
@export var second_layer_format: String = "Zweiter Ring außen mit {percent} % Schaden"
## Vergeltung; Platzhalter `{seconds}`.
@export
var retaliation_format: String = "Nahkampftreffer: sofort ein Takt (höchstens alle {seconds} s)"
## Zähe Luft; Platzhalter `{amount}`.
@export var aura_slow_format: String = "Gegner in der Aura {amount} % langsamer"

@export_group("Element-Karten")
## Langer Brand; Platzhalter `{seconds}`.
@export var burn_duration_format: String = "Brand +{seconds} s"
## Flugfeuer; Platzhalter `{count}` und `{radius}`.
@export var flying_fire_format: String = "Brandtod: Brand springt auf {count} Gegner ({radius} px)"
## Aschenexplosion; Platzhalter `{factor}` und `{radius}`.
@export var ash_explosion_format: String = "Brandtod: Explosion mit {factor}× Takt ({radius} px)"
## Starkstrom; Platzhalter `{amount}`.
@export var shock_power_format: String = "Schock +{amount} % stärker"
## Kurzschluss; Platzhalter `{count}` und `{amount}`.
@export var short_circuit_format: String = "Schocktod: Blitz auf {count} Gegner mit {amount} %"
## Stromfluss; Platzhalter `{count}` und `{amount}`.
@export var current_flow_format: String = "Schock springt auf {count} Gegner ({amount} % Stärke)"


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


func describe_extra_projectiles(count: int) -> String:
	var template := extra_projectile_format if count == 1 else extra_projectiles_format
	return template.format({"count": str(count)})


func describe_fork(count: int) -> String:
	return fork_format.format({"count": str(count)})


func describe_jump_growth(percent: float) -> String:
	return jump_growth_format.format({"percent": UpgradeStrengthTexts.format_number(percent)})


func describe_mechanic(card: CardMechanicEffect) -> String:
	var values := {
		"amount": UpgradeStrengthTexts.format_number(card.amount),
		"count": str(roundi(card.amount)),
		"percent": UpgradeStrengthTexts.format_number(card.share_percent),
		"seconds": UpgradeStrengthTexts.format_number(card.delay_ms / 1000.0),
	}
	var formats: Dictionary[CardMechanicEffect.Mechanic, String] = {
		CardMechanicEffect.Mechanic.BOUNCE: bounce_format,
		CardMechanicEffect.Mechanic.SEEK: seek_format,
		CardMechanicEffect.Mechanic.AREA_PULL: area_pull_format,
		CardMechanicEffect.Mechanic.AREA_ECHO: area_echo_format,
		CardMechanicEffect.Mechanic.JUMP_RANGE: jump_range_format,
		CardMechanicEffect.Mechanic.FEEDBACK: feedback_format,
		CardMechanicEffect.Mechanic.SECOND_LAYER: second_layer_format,
		CardMechanicEffect.Mechanic.RETALIATION: retaliation_format,
		CardMechanicEffect.Mechanic.AURA_SLOW: aura_slow_format,
	}
	return formats[card.mechanic].format(values)


func describe_element_rule(card: CardElementEffect) -> String:
	var values := {
		"amount": UpgradeStrengthTexts.format_number(card.amount),
		"count": str(card.count),
		"radius": UpgradeStrengthTexts.format_number(card.radius_px),
		"seconds": UpgradeStrengthTexts.format_number(card.amount / 1000.0),
		"factor": UpgradeStrengthTexts.format_number(card.amount / 100.0 * card.count),
	}
	var formats: Dictionary[CardElementEffect.Rule, String] = {
		CardElementEffect.Rule.BURN_DURATION: burn_duration_format,
		CardElementEffect.Rule.FLYING_FIRE: flying_fire_format,
		CardElementEffect.Rule.ASH_EXPLOSION: ash_explosion_format,
		CardElementEffect.Rule.SHOCK_POWER: shock_power_format,
		CardElementEffect.Rule.SHORT_CIRCUIT: short_circuit_format,
		CardElementEffect.Rule.CURRENT_FLOW: current_flow_format,
	}
	return formats[card.rule].format(values)


func validate() -> Array[String]:
	var problems: Array[String] = []
	for property: Dictionary in get_property_list():
		var property_name: String = property.name
		if not property_name.ends_with("_format") and not property_name.ends_with("_text"):
			continue
		if str(get(property_name)).is_empty():
			problems.append("%s fehlt." % property_name)
	return problems
