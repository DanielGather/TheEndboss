class_name SoulHarvestEffect
extends AbilityUpgradeEffect
## Die Stabeigenschaft Seelenernte als Effekt (Daniel, 30.11.2026): Der `StaffLoadout` erzeugt ihn
## aus der `StaffTraitSoulHarvest`; er steht in keiner `.tres`. Er meldet der Fertigkeit, dass
## Kills (Dungeon) und Treffer (Boss-Arena) Stapel mit mehr Schaden geben (`SoulHarvestStacks`).

## Die Zahlen der Eigenschaft.
var harvest: StaffTraitSoulHarvest


static func create(harvest_trait: StaffTraitSoulHarvest) -> SoulHarvestEffect:
	var effect := SoulHarvestEffect.new()
	effect.harvest = harvest_trait
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.soul_harvest = harvest


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	return harvest.describe()


func validate() -> Array[String]:
	return harvest.validate()
