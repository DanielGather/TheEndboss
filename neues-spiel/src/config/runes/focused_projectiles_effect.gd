class_name FocusedProjectilesEffect
extends AbilityUpgradeEffect
## Die Stabeigenschaft Brennglas als Effekt (PRD Stäbe/Runen/Passivbaum 4.4): Der `StaffLoadout`
## erzeugt ihn aus der `StaffTraitFocusedProjectiles`; er steht in keiner `.tres`. Zusätzliche
## Geschosse fliegen damit nicht im Fächer oder Ring, sondern nacheinander in die Richtung des
## ersten, im Dungeon und in der Boss-Arena.

## Die Zahlen der Eigenschaft.
var focus: StaffTraitFocusedProjectiles


static func create(focus_trait: StaffTraitFocusedProjectiles) -> FocusedProjectilesEffect:
	var effect := FocusedProjectilesEffect.new()
	effect.focus = focus_trait
	return effect


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.set_focused_projectiles(focus.shot_delay_ms, focus.extra_damage_percent / 100.0)


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	return focus.describe()


func validate() -> Array[String]:
	return focus.validate()


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE
