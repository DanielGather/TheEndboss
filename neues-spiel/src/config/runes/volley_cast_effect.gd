class_name VolleyCastEffect
extends AbilityUpgradeEffect
## Die Stabeigenschaft Salve als Effekt (PRD Stäbe/Runen/Passivbaum 4.4): Der `StaffLoadout` erzeugt
## ihn aus der `StaffTraitVolley`; er steht in keiner `.tres`. Er gibt der Fertigkeit ihren
## Schussrhythmus und den Schadensbonus der Salve, im Dungeon und in der Boss-Arena.

## Die Zahlen der Salve.
var volley: StaffTraitVolley


static func create(volley_trait: StaffTraitVolley) -> VolleyCastEffect:
	var effect := VolleyCastEffect.new()
	effect.volley = volley_trait
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_volley(volley.shots_per_volley, volley.shot_interval_ms)
	tally.add_damage_bonus(volley.damage_bonus_percent)


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	return volley.describe()


func validate() -> Array[String]:
	return volley.validate()
