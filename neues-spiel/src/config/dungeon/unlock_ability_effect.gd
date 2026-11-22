class_name UnlockAbilityEffect
extends AbilityUpgradeEffect
## Eine Fähigkeit freischalten (`unlockAbility`): Dieser Pick macht `ability` aktiv. Der Feuerball
## fehlt im Enum, weil er von Anfang an aktiv ist: Ihn freizuschalten ist nicht darstellbar (in
## der Referenz verbietet es nur der Typ `"firewave" | "flameCloak" | "meteorShower"`).

## Die freischaltbaren Fähigkeiten. `UNSET` ist der Ausgangswert einer neuen Resource und ungültig.
enum Unlockable {
	UNSET,
	FIREWAVE,
	FLAME_CLOAK,
	METEOR_SHOWER,
	FIRESTORM,
	EMBER_QUAKE,
	WORLD_BLAZE,
}

@export_group("Freischalten")
## Welche Fähigkeit dieser Pick freischaltet (Pflicht).
@export var ability: Unlockable = Unlockable.UNSET


## Die freigeschaltete Fähigkeit als `DungeonAbility.Id`. Nur für einen gültigen Effekt (`ability`
## gesetzt) aufrufen.
func get_unlocked_ability() -> DungeonAbility.Id:
	var ability_id: DungeonAbility.Id = DungeonAbility.Id.FIREWAVE
	match ability:
		Unlockable.FIREWAVE:
			ability_id = DungeonAbility.Id.FIREWAVE
		Unlockable.FLAME_CLOAK:
			ability_id = DungeonAbility.Id.FLAME_CLOAK
		Unlockable.METEOR_SHOWER:
			ability_id = DungeonAbility.Id.METEOR_SHOWER
		Unlockable.FIRESTORM:
			ability_id = DungeonAbility.Id.FIRESTORM
		Unlockable.EMBER_QUAKE:
			ability_id = DungeonAbility.Id.EMBER_QUAKE
		Unlockable.WORLD_BLAZE:
			ability_id = DungeonAbility.Id.WORLD_BLAZE
		_:
			assert(false, "Freischalten ohne Fähigkeit (UNSET).")
	return ability_id


func accumulate_into(tally: AbilityEffectTally) -> void:
	if ability == Unlockable.UNSET:
		return
	tally.add_unlocked_ability(get_unlocked_ability())


func get_granted_ability_id() -> int:
	return NO_ABILITY if ability == Unlockable.UNSET else get_unlocked_ability()


func unlocks(ability_id: DungeonAbility.Id) -> bool:
	return ability != Unlockable.UNSET and get_unlocked_ability() == ability_id


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_unlock()


func validate() -> Array[String]:
	var problems: Array[String] = []
	if ability == Unlockable.UNSET:
		problems.append("ability fehlt.")
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.NEW_ABILITY
