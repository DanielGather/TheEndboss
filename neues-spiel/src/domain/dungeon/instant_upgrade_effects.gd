class_name InstantUpgradeEffects
extends RefCounted
## Was eine gewählte Karte sofort bewirkt (PRD Fähigkeiten-Upgrades 6 und 4.5): Glutherz heilt einen
## Teil des fehlenden Lebens, Ersatzkarten heilen oder geben EXP. Die Heilung läuft durch
## `PlayerVitals.heal`, die EXP durch `RunLeveling.gain_xp`; die Welt zeigt das Ergebnis.

## Wie viel wirklich geheilt wurde.
var healed: float = 0.0
## Wie viele neue Level-ups die EXP ausgelöst haben.
var level_ups: int = 0


## Wendet die Sofortwirkung dieses Effekts an. Ein Effekt ohne Sofortwirkung ändert nichts.
static func apply(
	effect: AbilityUpgradeEffect, vitals: PlayerVitals, leveling: RunLeveling
) -> InstantUpgradeEffects:
	var result := InstantUpgradeEffects.new()
	var heal_fraction := effect.get_instant_heal_missing_fraction()
	if heal_fraction > 0.0:
		var missing_hp := vitals.max_hp - vitals.hp
		result.healed = vitals.heal(missing_hp * heal_fraction, effect.get_heal_source())
	var xp := effect.get_instant_xp()
	if xp > 0:
		result.level_ups = leveling.gain_xp(xp)
	return result
