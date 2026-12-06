class_name DungeonMeterCards
extends RefCounted
## Die gewählten Karten im Damage-Meter des Dungeons (PRD Damage-Meter E2/E6): Jede Wahl kommt in
## die Liste der Karten, und die aktive Zeit der Karten-Fähigkeiten folgt dem, was freigeschaltet
## ist: Eine neue Fähigkeit zählt ab ihrer Wahl, eine in eine Verschmelzung aufgegangene nicht mehr
## (was sie bis dahin gemacht hat, bleibt stehen). Start-Zauber zählen ab Laufbeginn. Reine
## Funktionen.

## Die Fähigkeiten, die eine Karte bringt (die Start-Zauber sind von Anfang an da).
const CARD_ABILITIES: Array[DungeonAbility.Id] = [
	DungeonAbility.Id.FIREWAVE,
	DungeonAbility.Id.FLAME_CLOAK,
	DungeonAbility.Id.METEOR_SHOWER,
	DungeonAbility.Id.FIRESTORM,
	DungeonAbility.Id.EMBER_QUAKE,
	DungeonAbility.Id.WORLD_BLAZE,
]


## Bucht die gewählte Karte `option` mit ihrer Stufe `level` nach der Wahl zur Laufzeit von `run`
## und gleicht die aktive Zeit mit den Fähigkeiten in `unlocked` ab (nach `UnlockedAbilities.sync`
## aufrufen). Ohne Damage-Meter im Lauf nichts.
static func record_choice(
	run: DungeonRun, option: AbilityUpgradeOption, level: int, unlocked: UnlockedAbilities
) -> void:
	var meter := run.damage_meter
	if meter == null:
		return
	var run_ms := run.get_elapsed_seconds() * 1000.0
	meter.record_card_pick(option, level, run_ms)
	for ability_id in CARD_ABILITIES:
		var owner_id := DamageMeterSource.owner_of_ability(ability_id)
		if unlocked.is_unlocked(ability_id):
			meter.activate(owner_id, run_ms)
		else:
			meter.deactivate(owner_id, run_ms)
