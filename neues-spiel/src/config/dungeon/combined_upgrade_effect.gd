class_name CombinedUpgradeEffect
extends AbilityUpgradeEffect
## Mehrere Effekte in einer Stufe (PRD Fähigkeiten-Wandlung 3.4): Eine Stufe einer Option trägt
## sonst genau einen Effekt (`AbilityUpgradeOption.later_stack_effects`). Der Meteorschauer
## bekommt so je Stufe Meteore, AOE-Radius und Schaden zugleich. Alle Teile tragen sich in die
## Summe ein, die Stärke-Zeile verbindet ihre Texte. Teile mit eigener Tag-Regel
## (`AreaBonusEffect`) gehören in Level-up-Optionen nicht hinein: Der Sammel-Effekt gilt für jede
## Fähigkeit. In einer Rune dürfen sie stehen (Sammellinse, Pulsieren): Runen wirken nur auf den
## Zauber im Stab, und sie passen nur, wenn er die Tags hat.

@export_group("Teile")
## Die Effekte dieser Stufe, in der Reihenfolge der Stärke-Zeile (mindestens einer). Beispiel:
## +2 Meteore, +20 % AOE-Radius, +20 % Schaden.
@export var effects: Array[AbilityUpgradeEffect] = []


func accumulate_into(tally: AbilityEffectTally) -> void:
	for part in effects:
		part.accumulate_into(tally)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	var part_texts: PackedStringArray = []
	for part in effects:
		part_texts.append(part.describe_strength(texts))
	return texts.combined_separator.join(part_texts)


## Ohne die Teile, die nur Preis sind (`is_price`: Radius-Abzug der Sammellinse und von Pulsieren),
## die übrigen ohne ihre Abzüge.
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as CombinedUpgradeEffect
	var free_parts: Array[AbilityUpgradeEffect] = []
	for part in effects:
		if not part.is_price():
			free_parts.append(part.without_price())
	free.effects = free_parts
	return free


## Zählt mehrfach, wenn jeder Teil es tut.
func stacks_with_copies() -> bool:
	for part in effects:
		if not part.stacks_with_copies():
			return false
	return true


## Die stärkste Art der Teile (neue Fähigkeit vor Verbesserung vor Wert).
func get_kind() -> UpgradeKind.Kind:
	if effects.is_empty():
		return super()
	var strongest := effects[0].get_kind()
	for part in effects:
		strongest = mini(strongest, part.get_kind()) as UpgradeKind.Kind
	return strongest


func validate() -> Array[String]:
	var problems: Array[String] = []
	if effects.is_empty():
		problems.append("effects ist leer (mindestens ein Effekt).")
	for part_index in effects.size():
		var part := effects[part_index]
		if part == null:
			problems.append("effects[%d] fehlt." % part_index)
			continue
		for part_problem in part.validate():
			problems.append("effects[%d]: %s" % [part_index, part_problem])
	return problems
