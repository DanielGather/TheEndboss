class_name DungeonAbility
extends RefCounted
## Die Fähigkeiten des Dungeons (`DungeonAbilityId` in abilityUpgradeTypes.ts in TheIdle, dort ein
## Text: "fireball" | "firewave" | "flameCloak" | "meteorShower"). Der Feuerball ist die immer
## aktive Basis-Fähigkeit (`getActiveDungeonAbilityId` in activeAbility.ts); die übrigen drei
## schaltet ein Level-up frei. Eine neue Fähigkeit = ein Eintrag hier, eine Config und ein Zweig in
## `AbilityUpgradeOption.Scope` und `UnlockAbilityEffect.Unlockable`.

enum Id {
	FIREBALL,
	FIREWAVE,
	FLAME_CLOAK,
	METEOR_SHOWER,
	## Die Verschmelzung aus Feuerwelle und Flammenmantel.
	FIRESTORM,
	## Die Verschmelzung aus Meteorschauer und Feuerwelle (PRD Fähigkeiten-Wandlung 5.1).
	EMBER_QUAKE,
	## Die Verschmelzung aus Feuersturm und Meteorschauer (PRD Fähigkeiten-Wandlung 5.2).
	WORLD_BLAZE,
}

## Die Fähigkeit, die von Beginn an aktiv ist und deren Upgrades bei einem Level-up angeboten werden
## (die Referenz liest sie an einer einzigen Stelle, `getActiveDungeonAbilityId`).
const BASE_ABILITY: Id = Id.FIREBALL


## Name des Enum-Werts (z. B. "FLAME_CLOAK") für Log- und Fehlermeldungen.
static func get_key_name(ability_id: Id) -> String:
	return Id.keys()[ability_id]
