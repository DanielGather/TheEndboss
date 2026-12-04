class_name ElementConversionEffect
extends AbilityUpgradeEffect
## Die Wirkung einer Wechsel-Rune (PRD Elemente und Zustände 7): Die Fertigkeit macht Schaden dieses
## Elements statt ihres eigenen und legt damit dessen Zustand auf (Frost kühlt aus, Blitz schockt);
## ab Stufe 2 legt sie ihn stärker auf (Zuschlag auf die Zustandsstärke nur für diese Fertigkeit).
## Hat die Fertigkeit das Element schon, ändert sich nur der Zuschlag. Stecken zwei Wechsel-Runen im
## Stab, wirkt nur die vordere (`StaffLoadout`); in der Summe zählt ohnehin nur die erste.

## Das neue Element der Treffer (nie „ohne“).
@export var element: Element.Kind = Element.Kind.FROST
## Zuschlag auf die Zustandsstärke nur für diese Fertigkeit in Prozent, 0 = keiner. Beispiel: 15.
@export var status_power_bonus_percent: float = 0.0


static func create(
	new_element: Element.Kind, bonus_percent: float = 0.0
) -> ElementConversionEffect:
	var effect := ElementConversionEffect.new()
	effect.element = new_element
	effect.status_power_bonus_percent = bonus_percent
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_element_conversion(element, status_power_bonus_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	var conversion := texts.describe_element_conversion(element)
	if status_power_bonus_percent <= 0.0:
		return conversion
	return texts.combined_separator.join(
		[conversion, texts.describe_status_power_bonus(status_power_bonus_percent)]
	)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if element == Element.Kind.NONE:
		problems.append("element darf nicht „ohne“ sein.")
	problems.append_array(
		ConfigChecks.find_non_negative_problems(
			"status_power_bonus_percent", status_power_bonus_percent
		)
	)
	return problems


## Mehrere zählen nicht doppelt (es gilt die vordere Wechsel-Rune): Glaskern und Gefräßig
## verdoppeln weder Wirkung noch Preis.
func stacks_with_copies() -> bool:
	return false
