class_name DamageMeterCardPick
extends RefCounted
## Eine gewählte Karte des Laufs für die Auswertung (PRD Damage-Meter E6, A6 „Gewählte Karten“):
## was, welche Stufe, wie selten und wann. Verschmelzung und Wandlung folgen aus der Seltenheit.
## Dazu, welche Zeile des Meters die Karte freischaltet und welche Karte eine Wandlung umbaut: Daran
## zeigt die Auswertung Stufe und Wandlung einer Karten-Fähigkeit (`DamageMeterCardProgress`).
## Nach `create` nie verändert.

## Die ID der Option (`AbilityUpgradeOption.id`).
var option_id: String
## Ihr Name in der Auswahl.
var label: String
## Ihre Seltenheit (auch Verschmelzung und Wandlung).
var rarity: UpgradeRarity.Rarity
## Die Stufe nach dieser Wahl (1 = erste Wahl).
var level: int
## Wann sie gewählt wurde (Laufzeit in ms).
var run_ms: float
## Die Zeile des Meters, die die Karte freischaltet (`DamageMeterSource.owner_of_ability`); leer,
## wenn sie keine Fähigkeit freischaltet.
var granted_owner_id: StringName = &""
## Bei einer Wandlung: die ID der Option, die sie umbaut
## (`AbilityUpgradeOption.transforms_option_id`); sonst leer.
var transforms_option_id: String = ""


static func create(
	option: AbilityUpgradeOption, picked_level: int, picked_at_ms: float
) -> DamageMeterCardPick:
	var pick := DamageMeterCardPick.new()
	pick.option_id = option.id
	pick.label = option.label
	pick.rarity = option.rarity
	pick.level = picked_level
	pick.run_ms = picked_at_ms
	pick.transforms_option_id = option.transforms_option_id
	if option.effect == null:
		return pick
	var granted := option.effect.get_granted_ability_id()
	if granted != AbilityUpgradeEffect.NO_ABILITY:
		pick.granted_owner_id = DamageMeterSource.owner_of_ability(granted as DungeonAbility.Id)
	return pick


## Eine Verschmelzung (Feuerwelle + Flammenmantel → Feuersturm)?
func is_fusion() -> bool:
	return rarity == UpgradeRarity.Rarity.FUSION


## Eine Wandlung?
func is_transformation() -> bool:
	return rarity == UpgradeRarity.Rarity.TRANSFORMATION
