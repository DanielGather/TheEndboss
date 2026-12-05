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
	## Ein Start-Zauber der Fertigkeits-Rune Kettenblitz (PRD Kettenblitz/Pulsschlag 5.1); keine
	## Karte schaltet ihn frei.
	CHAIN_LIGHTNING,
	## Ein Start-Zauber der Fertigkeits-Rune Pulsschlag (PRD Kettenblitz/Pulsschlag 5.2); keine Karte
	## schaltet ihn frei.
	PULSE,
	## Ein Start-Zauber der Fertigkeits-Rune Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1);
	## keine Karte schaltet ihn frei.
	FROST_LANCE,
	## Ein Start-Zauber der Fertigkeits-Rune Glutstrahl (PRD Zauber, Auslöser, Runenwörter 4.2);
	## keine Karte schaltet ihn frei.
	EMBER_BEAM,
	## Ein Start-Zauber der Fertigkeits-Rune Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3);
	## keine Karte schaltet ihn frei.
	EMBER_SPIRITS,
	## Ein Start-Zauber der Fertigkeits-Rune Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4);
	## keine Karte schaltet ihn frei.
	RUNE_MINE,
}

## Die Fähigkeit, die von Beginn an aktiv ist und deren Upgrades bei einem Level-up angeboten werden
## (die Referenz liest sie an einer einzigen Stelle, `getActiveDungeonAbilityId`).
const BASE_ABILITY: Id = Id.FIREBALL

## Die Start-Zauber und die Quelle ihrer Treffer (`AbilityHit.source_ability_id`). Die Quelle ist
## zugleich die ID der Fertigkeits-Rune und der Schlüssel des Talentbaums.
const START_SPELL_SOURCES: Dictionary[Id, StringName] = {
	Id.FIREBALL: AbilityHit.SOURCE_FIREBALL,
	Id.CHAIN_LIGHTNING: AbilityHit.SOURCE_CHAIN_LIGHTNING,
	Id.PULSE: AbilityHit.SOURCE_PULSE,
	Id.FROST_LANCE: AbilityHit.SOURCE_FROST_LANCE,
	Id.EMBER_BEAM: AbilityHit.SOURCE_EMBER_BEAM,
	Id.EMBER_SPIRITS: AbilityHit.SOURCE_EMBER_SPIRITS,
	Id.RUNE_MINE: AbilityHit.SOURCE_RUNE_MINE,
}


## Taugt diese Fähigkeit als Start-Zauber (die Fertigkeits-Rune im Stab, PRD Kettenblitz 4.1)? Der
## Feuerball, der Kettenblitz, der Pulsschlag, die Frostlanze, der Glutstrahl, die Glutgeister und
## die Runenmine.
## Karten mit `AbilityUpgradeOption.Scope.START_SPELL` gelten für jede Fähigkeit, für die das
## stimmt: Ein Lauf hat genau einen Start-Zauber. `SkillRuneDef.validate` lässt nur solche
## Fähigkeiten zu.
static func can_be_start_spell(ability_id: Id) -> bool:
	return START_SPELL_SOURCES.has(ability_id)


## Wem Treffer und Kills dieses Start-Zaubers gehören (`AbilityHit.source_ability_id`, Talentbaum,
## Kills je Zauber); leer für eine Fähigkeit, die kein Start-Zauber ist.
static func get_source_id(ability_id: Id) -> StringName:
	return START_SPELL_SOURCES.get(ability_id, &"")


## Name des Enum-Werts (z. B. "FLAME_CLOAK") für Log- und Fehlermeldungen.
static func get_key_name(ability_id: Id) -> String:
	return Id.keys()[ability_id]
