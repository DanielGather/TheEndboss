class_name UpgradeRollFixture
extends RefCounted
## Test-Hilfe für die Ziehung der Level-up-Karten: Optionen mit Seltenheit, ein Stand mit den Tags
## der echten Fähigkeiten und ein Generator mit festem Seed.

const P: int = AbilityTag.Tag.PROJECTILE
const A: int = AbilityTag.Tag.AREA
const F: int = AbilityTag.Tag.FIRE
const U: int = AbilityTag.Tag.AURA


static func option(
	option_id: String,
	rarity: UpgradeRarity.Rarity = UpgradeRarity.Rarity.COMMON,
	max_picks: int = 0
) -> AbilityUpgradeOption:
	var made := AbilityUpgradeOption.new()
	made.id = option_id
	made.label = option_id
	made.description = option_id
	made.scope = AbilityUpgradeOption.Scope.ANY
	made.effect = DamageBonusEffect.new()
	made.rarity = rarity
	made.max_picks_per_run = max_picks
	return made


## Eine Option, die diese Fähigkeit freischaltet (Neue Fähigkeit).
static func unlock_option(
	option_id: String, unlocked: UnlockAbilityEffect.Unlockable
) -> AbilityUpgradeOption:
	var made := option(option_id, UpgradeRarity.Rarity.COMMON, 1)
	var effect := UnlockAbilityEffect.new()
	effect.ability = unlocked
	made.effect = effect
	return made


static func fusion(option_id: String, required_ids: PackedStringArray) -> AbilityUpgradeOption:
	var made := option(option_id, UpgradeRarity.Rarity.FUSION, 1)
	made.fusion_requires_ids = required_ids
	return made


## Eine Wandlung der Option `base_id` (PRD Fähigkeiten-Wandlung).
static func transformation(option_id: String, base_id: String) -> AbilityUpgradeOption:
	var made := option(option_id, UpgradeRarity.Rarity.TRANSFORMATION, 1)
	made.transforms_option_id = base_id
	return made


static func tags_of_the_abilities() -> Dictionary[DungeonAbility.Id, int]:
	return {
		DungeonAbility.Id.FIREBALL: P | F,
		DungeonAbility.Id.FIREWAVE: A | F,
		DungeonAbility.Id.FLAME_CLOAK: U | A | F,
		DungeonAbility.Id.METEOR_SHOWER: A | F,
	}


static func state_for(options: Array[AbilityUpgradeOption], level: int = 1) -> RunUpgradeState:
	var state := RunUpgradeState.new()
	state.configure(options, tags_of_the_abilities())
	state.player_level = level
	return state


static func ids_of(options: Array[AbilityUpgradeOption]) -> Array[String]:
	var ids: Array[String] = []
	for each_option in options:
		ids.append(each_option.id)
	return ids


static func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
