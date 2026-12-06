class_name DungeonConfigFixture
extends RefCounted
## Test-Hilfe für die Dungeon-Config: eine kleine, gültige Config (Welt 3000 x 1688) und ein
## kleiner, gültiger Dungeon (zwei Wellen bis 60 s, "alle besiegen" ab 60 s), die ein Test
## gezielt kaputt macht. Die echte Config prüft `test_dungeon_config.gd`, den echten Dungeon
## `test_dungeon_def.gd`.


static func build_entry(enemy_id: String = "skeleton_melee") -> WaveSpawnEntryDef:
	var entry := WaveSpawnEntryDef.new()
	entry.enemy_id = enemy_id
	entry.count = 5
	entry.interval_ms = 500.0
	return entry


static func build_wave(start_at_sec: float, end_at_sec: float) -> DungeonWaveDef:
	var wave := DungeonWaveDef.new()
	wave.start_at_sec = start_at_sec
	wave.end_at_sec = end_at_sec
	wave.spawns = [build_entry()] as Array[WaveSpawnEntryDef]
	return wave


static func build_dungeon(dungeon_id: String = "test_dungeon") -> DungeonDef:
	var defeat_all := DefeatAllEnemiesEndCondition.new()
	defeat_all.last_wave_ends_at_sec = 60.0

	var dungeon := DungeonDef.new()
	dungeon.id = dungeon_id
	dungeon.display_name = dungeon_id
	dungeon.scripted_waves = (
		[build_wave(0.0, 30.0), build_wave(30.0, 60.0)] as Array[DungeonWaveDef]
	)
	dungeon.end_condition = defeat_all
	# Die meisten Tests wollen, dass ein geschaffter Lauf einfach endet; die Frage zum Weiterspielen
	# prüfen eigene Tests.
	dungeon.allows_endless_continuation = false
	return dungeon


static func build_config() -> DungeonConfig:
	var exp_orb := ExpOrbLootConfig.new()
	exp_orb.texture = EnemySpriteFixture.build_sheet(1)
	exp_orb.motion = LootMotionConfig.new()
	var item_drop := ItemDropLootConfig.new()
	item_drop.motion = LootMotionConfig.new()
	item_drop.glow = LootGlowConfig.new()
	var magnet := MagnetPickupConfig.new()
	magnet.motion = LootMotionConfig.new()
	magnet.texture = EnemySpriteFixture.build_sheet(1)

	var config := DungeonConfig.new()
	config.xp_per_level = [10, 15, 22] as Array[int]
	config.upgrade_limits = UpgradeLimits.new()
	config.blink = BlinkConfig.new()
	config.exp_orb = exp_orb
	config.item_drop = item_drop
	config.magnet = magnet
	return config
