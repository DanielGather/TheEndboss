class_name LoadoutRune
extends RefCounted
## Eine Unterstützungs-Rune im Aufbau eines Stabs (`StaffLoadout`): welche Rune in welchem Platz
## steckt, auf welcher Stufe sie wirkt und ob sie zur Fertigkeit passt. Nach `create` nie verändert.

## Die Rune.
var rune: SupportRuneDef
## Ihr Platz im Stab (ab 0).
var slot_index: int
## Die Stufe der Rune selbst.
var socketed_level: int
## Die Stufe, auf der sie in diesem Stab wirkt (Zuschläge wie die Stabeigenschaft Lehrmeister heben
## sie an).
var level: int
## Wie sich `level` aus der Stufe der Rune und den Zuschlägen ergibt.
var level_derivation: RuneLevel
## Wirkt sie? Eine Rune, die nicht zu den Tags der Fertigkeit passt oder deren Wechsel eine vordere
## Wechsel-Rune schon übernimmt, steckt im Stab, wirkt aber nicht.
var is_active: bool
## Wirkt sie nicht, weil eine Wechsel-Rune in einem vorderen Platz das Element schon wechselt?
var is_overridden: bool = false
## Die verderbte Rune mit ihrem Bonus (PRD Barriere/Schwarzglut/Verderben 6.6); `null` bei einer
## gewöhnlichen Rune.
var corrupted: CorruptedRune = null
## Der Zusatzbonus des Stücks (`RuneCorruptionConfig.get_bonus`); `null` ohne Stück, ohne Bonus
## oder bei einer unbekannten Kennung.
var bonus: CorruptionBonusDef = null
## Ist sie eine Leitrune (Zusatzbonus)? Dann wirkt sie selbst nicht (`is_active` falsch), hebt aber
## die Rune rechts daneben.
var is_guide: bool = false
## Wie viele Kopien wirken (Wirkung und Preis): 2 mit Glaskern oder Gefräßig, wenn ihre Wirkung sich
## stapelt (`AbilityUpgradeEffect.stacks_with_copies`), sonst 1.
var copies: int = 1


static func create(
	support_rune: SupportRuneDef,
	slot: int,
	rune_level: RuneLevel,
	fits: bool,
	overridden: bool = false,
	corrupted_rune: CorruptedRune = null
) -> LoadoutRune:
	var loadout_rune := LoadoutRune.new()
	loadout_rune.rune = support_rune
	loadout_rune.slot_index = slot
	loadout_rune.socketed_level = rune_level.item_level
	loadout_rune.level = rune_level.effective_level
	loadout_rune.level_derivation = rune_level
	loadout_rune.is_active = fits and not overridden
	loadout_rune.is_overridden = overridden
	loadout_rune.corrupted = corrupted_rune
	return loadout_rune


## Hat die Rune keinen Preis (Zusatzbonus Entfesselt)?
func is_unleashed() -> bool:
	return bonus != null and bonus.removes_rune_price()
