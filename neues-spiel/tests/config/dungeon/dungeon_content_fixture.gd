class_name DungeonContentFixture
extends RefCounted
## Test-Hilfe: ein kleiner, gültiger `DungeonContent` zum gezielten Kaputtmachen (Ablehnungsfälle).
## Passt zum `ContentFixture` (Items `raw_ore_copper` und `ingot_copper`, Ausrüstung `iron_hat`):
## ein Nahkämpfer `skeleton_melee` mit einem Kupfererz-Drop, zwei Wellen, die ihn nennen, und ein
## paar Optionen, davon eine mit Voraussetzung. Die echten Werte prüfen die Tests der Klassen.


static func build_abilities() -> DungeonAbilitiesConfig:
	var abilities := DungeonAbilitiesConfig.new()
	abilities.fireball = AbilityStatsFixture.build_fireball()
	abilities.firewave = FirewaveConfig.new()
	abilities.flame_cloak = FlameCloakConfig.new()
	abilities.meteor_shower = MeteorShowerConfig.new()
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
	content.abilities = build_abilities()
	content.enemies = [EnemyFixture.build_melee("skeleton_melee")] as Array[EnemyDef]
	content.dev_config = DungeonDevConfig.new()
	return content
