class_name CorruptionBonusEffect
extends AbilityUpgradeEffect
## Der Zusatzbonus einer verderbten Rune als Effekt (PRD Barriere/Schwarzglut/Verderben 6.4): Der
## `StaffLoadout` erzeugt ihn je wirkender Rune mit Bonus; er steht in keiner `.tres`. Er trägt
## den Bonus mit dem gewürfelten Element des Stücks in die Summe ein
## (`AbilityEffectTally.corruption_shape`), die Dungeon und Boss-Kampf lesen.

## Der Bonus des Stücks.
var bonus: CorruptionBonusDef = null
## Das beim Verderben gewürfelte Element (nur „Elementgeprägt“); NONE = keins.
var element: Element.Kind = Element.Kind.NONE


static func create(
	piece_bonus: CorruptionBonusDef, rolled_element: Element.Kind
) -> CorruptionBonusEffect:
	var effect := CorruptionBonusEffect.new()
	effect.bonus = piece_bonus
	effect.element = rolled_element
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	bonus.add_to(tally.corruption_shape, element)


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	return bonus.display_name


func validate() -> Array[String]:
	if bonus == null:
		return ["bonus fehlt."] as Array[String]
	return bonus.validate()
