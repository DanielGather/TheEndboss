class_name SkillDamageSource
extends RefCounted
## Eine Quelle, die den Schaden pro Treffer der Fertigkeit des Stabs ändert (eine Rune, ein Knoten
## des Passivbaums, ein Talent, ein Relikt, die Karten des Laufs): ihr Name und was sie beiträgt.
## Die Zahlen kommen aus der Summe ihrer Effekte (`AbilityEffectTally`), also aus derselben
## Rechnung wie im Kampf. Nach dem Erzeugen nie verändert.

## Name der Quelle für die Anzeige.
var label: String
## Zuschlag auf den Schaden in Prozent (negativ = Abzug); alle Quellen addieren sich.
var damage_percent: float
## Zuschlag auf den Grundschaden (wirkt vor Angriffsschaden und Prozenten).
var flat_damage: float
## Was der Schadens-Preis dieser Quelle vom Schaden übrig lässt (1 = kein Preis); Preise
## multiplizieren sich.
var price_factor: float
## Wirkt die Quelle nur im Dungeon (Talente, Relikte, Karten) und nicht im Boss-Kampf?
var is_dungeon_only: bool


static func create(
	source_label: String, percent: float, flat: float, price: float, dungeon_only: bool
) -> SkillDamageSource:
	var source := SkillDamageSource.new()
	source.label = source_label
	source.damage_percent = percent
	source.flat_damage = flat
	source.price_factor = price
	source.is_dungeon_only = dungeon_only
	return source


## Die Quelle aus ihren Effekten: Zuschlag, Grundschaden und Preis aus deren Summe.
static func from_effects(
	source_label: String, effects: Array[AbilityUpgradeEffect], dungeon_only: bool
) -> SkillDamageSource:
	var tally := AbilityEffectTally.from_effects(effects)
	return create(
		source_label,
		tally.damage_bonus_percent,
		tally.flat_damage_bonus,
		tally.damage_price_factor,
		dungeon_only
	)


## Ändert die Quelle den Schaden pro Treffer überhaupt?
func has_damage() -> bool:
	return damage_percent != 0.0 or flat_damage != 0.0 or price_factor != 1.0
