class_name DungeonContentFixture
extends RefCounted
## Test-Hilfe: ein kleiner, gültiger `DungeonContent` zum gezielten Kaputtmachen (Ablehnungsfälle).
## Passt zum `ContentFixture` (Items `raw_ore_copper` und `ingot_copper`, Ausrüstung `gear_head`):
## ein Nahkämpfer `skeleton_melee` mit einem Kupfererz-Drop, ein Dungeon mit zwei Wellen, die ihn
## nennen, die echte globale Skalierung (als Kopie) und ein paar Optionen, davon eine mit
## Voraussetzung. Die echten Werte prüfen die Tests der Klassen.

const SCALING_PATH: String = "res://src/config/dungeon/scaling/enemy_scaling.tres"
const DIRECTOR_PATH: String = "res://src/config/dungeon/scaling/director.tres"
const ELITE_PATH: String = "res://src/config/dungeon/scaling/elite.tres"
const OVERTIME_PATH: String = "res://src/config/dungeon/overtime.tres"
const BALANCING_PATH: String = "res://src/config/dungeon/balancing_ui_config.tres"
const PITY_RULES_PATH: String = "res://src/config/loot/pity_rules.tres"
const TREASURE_GOBLIN_PATH: String = "res://src/config/dungeon/treasure_goblin.tres"
const CHESTS_PATH: String = "res://src/config/loot/chests.tres"
const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const PULSE_PATH: String = "res://src/config/dungeon/pulse_config.tres"
const FROST_LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const EMBER_BEAM_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const EMBER_SPIRITS_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const RUNE_MINE_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"


static func build_abilities() -> DungeonAbilitiesConfig:
	var abilities := DungeonAbilitiesConfig.new()
	abilities.fireball = AbilityStatsFixture.build_fireball()
	abilities.firewave = FirewaveConfig.new()
	abilities.flame_cloak = FlameCloakConfig.new()
	abilities.meteor_shower = MeteorShowerConfig.new()
	abilities.firestorm = FirestormConfig.new()
	abilities.ember_quake = EmberQuakeConfig.new()
	abilities.world_blaze = WorldBlazeConfig.new()
	abilities.chain_lightning = load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	abilities.pulse = load(PULSE_PATH) as PulseConfig
	abilities.frost_lance = load(FROST_LANCE_PATH) as FrostLanceConfig
	abilities.ember_beam = load(EMBER_BEAM_PATH) as EmberBeamConfig
	abilities.ember_spirits = load(EMBER_SPIRITS_PATH) as EmberSpiritsConfig
	abilities.rune_mine = load(RUNE_MINE_PATH) as RuneMineConfig
	abilities.upgrades = (
		[
			AbilityStatsFixture.build_option(
				"fireball_piercing",
				AbilityUpgradeOption.Scope.FIREBALL,
				AbilityStatsFixture.build_piercing()
			),
			AbilityStatsFixture.build_option(
				"fireball_explosion",
				AbilityUpgradeOption.Scope.FIREBALL,
				AbilityStatsFixture.build_explosion(),
				1,
				"fireball_piercing"
			),
		]
		as Array[AbilityUpgradeOption]
	)
	return abilities


static func build_content() -> DungeonContent:
	var content := DungeonContent.new()
	content.dungeon_config = DungeonConfigFixture.build_config()
	content.dungeons = [DungeonConfigFixture.build_dungeon()] as Array[DungeonDef]
	content.scaling = load(SCALING_PATH).duplicate_deep() as EnemyScalingConfig
	content.director = load(DIRECTOR_PATH).duplicate_deep() as DirectorConfig
	content.elite = load(ELITE_PATH).duplicate_deep() as EliteConfig
	content.balancing_ui = load(BALANCING_PATH) as BalancingUiConfig
	content.power = PowerConfig.new()
	content.overtime = load(OVERTIME_PATH).duplicate_deep() as OvertimeConfig
	content.recommended_power = RecommendedPowerConfig.new()
	content.abilities = build_abilities()
	content.upgrade_pool = UpgradePoolConfig.new()
	content.stat_weights = DungeonStatWeights.new()
	content.lifesteal_rules = LifestealRules.new()
	content.status_effects = StatusEffectConfig.new()
	content.drop_display = DropDisplayConfig.new()
	content.info_ui = DungeonInfoUiConfig.new()
	content.pity_rules = load(PITY_RULES_PATH) as PityRulesConfig
	content.treasure_goblin = load(TREASURE_GOBLIN_PATH) as TreasureGoblinConfig
	content.chests = load(CHESTS_PATH) as ChestConfig
	content.enemies = [EnemyFixture.build_melee("skeleton_melee")] as Array[EnemyDef]
	content.dev_config = DungeonDevConfig.new()
	return content
