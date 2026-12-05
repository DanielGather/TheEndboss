class_name CompanionInheritEffect
extends AbilityUpgradeEffect
## Kernregel Erbe des Seelenrufers (PRD Zauber, Auslöser, Runenwörter 4.8): Die Begleiter
## übernehmen, was die Geschoss-Runen im Stab eintragen (`CompanionShape.inherit_from`). Der Aufbau
## des Stabs (`StaffLoadout`) legt den Effekt an, wenn Erbe vergeben ist und der Stab Begleiter
## zaubert; ohne ihn übernehmen die Geister nichts, auch nicht von Features des Passivbaums.


static func create() -> CompanionInheritEffect:
	return CompanionInheritEffect.new()


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.companion_shape.inherits = true


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.companion_inherit_text


func validate() -> Array[String]:
	return []


## Wirkt nur mit Begleitern (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.COMPANION
