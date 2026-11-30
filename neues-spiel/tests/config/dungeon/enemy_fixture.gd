class_name EnemyFixture
extends RefCounted
## Test-Hilfe für die Gegner-Configs: je Archetyp ein gültiger Gegner mit erzeugten Sprites
## (`EnemySpriteFixture`), den ein Test gezielt kaputt macht. Die echten Gegner prüfen die Tests
## der Klassen (`ResourceScan` plus die Werte der Referenz).


static func build_drop(item_id: String = "raw_ore_copper") -> ItemDropDef:
	var drop := ItemDropDef.new()
	drop.item_id = item_id
	drop.drop_chance_percent = 50.0
	drop.quantity_min = 1
	drop.quantity_max = 1
	return drop


## Setzt die Felder, die jeder Gegner braucht (Name, Größe, Leben, Tempo, XP, ein Drop).
static func fill_common(enemy_def: EnemyDef, enemy_id: String) -> void:
	enemy_def.id = enemy_id
	enemy_def.display_name = enemy_id
	enemy_def.size_px = 48.0
	enemy_def.hp = 10.0
	enemy_def.move_speed_px = 100.0
	enemy_def.xp_reward = 12
	enemy_def.drops = [build_drop()] as Array[ItemDropDef]


static func build_melee(enemy_id: String = "skeleton_melee") -> MeleeEnemyDef:
	var enemy_def := MeleeEnemyDef.new()
	fill_common(enemy_def, enemy_id)
	enemy_def.contact_damage = 8.0
	enemy_def.contact_damage_cooldown_ms = 800.0
	enemy_def.hit_effect = MeleeEnemyDef.HitEffect.SLASH
	enemy_def.hit_effect_duration_ms = 150.0
	enemy_def.sprite = EnemySpriteFixture.build_melee()
	return enemy_def


static func build_ranged(enemy_id: String = "goblin_ranged") -> RangedEnemyDef:
	var enemy_def := RangedEnemyDef.new()
	fill_common(enemy_def, enemy_id)
	enemy_def.arrow_damage = 6.0
	enemy_def.arrow_speed_px = 280.0
	enemy_def.preferred_range_px = 850.0
	enemy_def.attack_cooldown_ms = 3000.0
	enemy_def.sprite = EnemySpriteFixture.build_ranged()
	return enemy_def


static func build_mage(enemy_id: String = "cultist_mage") -> MageEnemyDef:
	var enemy_def := MageEnemyDef.new()
	fill_common(enemy_def, enemy_id)
	enemy_def.preferred_range_px = 700.0
	enemy_def.laser_damage = 4.0
	enemy_def.laser_duration_sec = 2.5
	enemy_def.laser_length_px = 900.0
	enemy_def.laser_width_px = 12.0
	enemy_def.laser_telegraph_ms = 500.0
	enemy_def.laser_cooldown_ms = 1500.0
	enemy_def.laser_hit_interval_ms = 400.0
	enemy_def.sprite = EnemySpriteFixture.build_mage()
	return enemy_def


## Ein Spucker (Seuchen-Ghul): Schleimklumpen und Giftpfütze mit runden Testwerten.
static func build_spitter(enemy_id: String = "plague_ghoul") -> SpitterEnemyDef:
	var enemy_def := SpitterEnemyDef.new()
	fill_common(enemy_def, enemy_id)
	enemy_def.spit_range_px = 600.0
	enemy_def.preferred_range_px = 450.0
	enemy_def.attack_cooldown_ms = 3500.0
	enemy_def.glob_damage = 15.0
	enemy_def.glob_flight_ms = 700.0
	enemy_def.glob_arc_height_px = 120.0
	enemy_def.glob_hit_radius_px = 30.0
	enemy_def.puddle_radius_px = 90.0
	enemy_def.puddle_duration_ms = 2000.0
	enemy_def.puddle_damage_per_second = 16.0
	enemy_def.puddle_tick_ms = 250.0
	enemy_def.sprite = EnemySpriteFixture.build_spitter()
	enemy_def.slime_visuals = SlimeVisualConfig.new()
	return enemy_def


static func problems_of(enemy_def: EnemyDef) -> String:
	return " ".join(enemy_def.validate())
