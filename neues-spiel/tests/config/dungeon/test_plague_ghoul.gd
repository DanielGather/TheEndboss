extends GutTest

# Seuchen-Ghul (Wunsch von Daniel vom 29.11.2026, Werte von ihm bestätigt): ein großer Ghul, der
# grünen Schleim spuckt. Eigene Gegnerart (Spucker), kein Elite-Affix-System. Werte ausgehend vom
# Ghul: 6-mal so viel Leben, langsamer; Spuck-Reichweite 600, Abklingzeit 3,5 s; Pfütze Radius 90,
# 2 s, Schaden pro Sekunde wie ein Ghul-Treffer. Nur im Friedhof, einzeln, ab Minute 1, nicht in den
# Ghul-Horden. Bringt Eisenerz (30 %, 2-4) und sehr selten einen Eisenbarren.

const PLAGUE_GHOUL_PATH: String = "res://src/config/dungeon/enemies/plague_ghoul.tres"
const GHOUL_PATH: String = "res://src/config/dungeon/enemies/ghoul.tres"

var _plague: SpitterEnemyDef
var _ghoul: MeleeEnemyDef


func before_each() -> void:
	_plague = load(PLAGUE_GHOUL_PATH) as SpitterEnemyDef
	_ghoul = load(GHOUL_PATH) as MeleeEnemyDef


func test_it_is_valid_and_part_of_the_content() -> void:
	assert_eq(_plague.validate(), [] as Array[String])
	assert_eq(_plague.id, "plague_ghoul")
	assert_eq(_plague.display_name, "Seuchen-Ghul")
	var content := load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent
	assert_eq(content.get_enemy("plague_ghoul"), _plague)
	assert_eq(content.validate(), [] as Array[String])


func test_its_values_follow_the_ghoul() -> void:
	assert_eq(_plague.hp, _ghoul.hp * 6.0)
	assert_lt(_plague.move_speed_px, _ghoul.move_speed_px)
	assert_eq(_plague.spit_range_px, 600.0)
	assert_eq(_plague.attack_cooldown_ms, 3500.0)
	assert_eq(_plague.puddle_radius_px, 90.0)
	assert_eq(_plague.puddle_duration_ms, 2000.0)
	assert_eq(_plague.puddle_damage_per_second, _ghoul.contact_damage)
	assert_false(_plague.can_become_elite())


func test_its_pixel_art_sprites() -> void:
	var sprite := _plague.sprite
	assert_eq(sprite.frame_size, 300)
	assert_eq(sprite.scale, 2.0)
	assert_eq(sprite.anchor_px, Vector2(150.0, 200.0))
	assert_false(sprite.smooth_filter)
	assert_eq(sprite.walk.frames.size(), 8)
	assert_true(sprite.walk.loop)
	assert_eq(sprite.cast.frames.size(), 8)
	assert_false(sprite.cast.loop)
	assert_eq(sprite.death.frames.size(), 8)
	assert_eq(sprite.release_frame, 5)
	assert_eq(sprite.mouth_offset_px, Vector2(28.0, -41.0))
	assert_eq(sprite.hitbox_radius_px, 28.0)
	assert_eq(sprite.hitbox_offset_px, Vector2(0.0, -45.0))


func test_it_drops_iron_ore_and_very_rarely_an_iron_ingot() -> void:
	var chances: Dictionary[String, float] = {}
	for drop in _plague.drops:
		chances[drop.item_id] = drop.drop_chance_percent
	assert_eq(chances.get("raw_ore_iron"), 30.0)
	assert_lte(chances.get("ingot_iron"), 1.0)


func test_it_comes_alone_into_the_graveyard_after_the_first_minute() -> void:
	var graveyard := load("res://src/config/dungeon/dungeons/graveyard.tres") as DungeonDef
	var entry: EnemyPoolEntry = null
	for pool_entry in graveyard.enemy_pool:
		if pool_entry.enemy_id == "plague_ghoul":
			entry = pool_entry
	assert_not_null(entry)
	assert_eq(entry.pack_min, 1)
	assert_eq(entry.pack_max, 1)
	assert_eq(entry.available_from_sec, 60.0)
	assert_lt(entry.weight, 10.0, "seltener als der Ghul")
	for wave in graveyard.scripted_waves:
		for spawn in wave.spawns:
			assert_ne(spawn.enemy_id, "plague_ghoul", "nicht in den Ghul-Horden")
	var crypt := load("res://src/config/dungeon/dungeons/crypt.tres") as DungeonDef
	for pool_entry in crypt.enemy_pool:
		assert_ne(pool_entry.enemy_id, "plague_ghoul")


func test_a_rolled_elite_stays_a_normal_plague_ghoul() -> void:
	var content := SaveFixture.load_content().dungeon
	var graveyard := content.get_dungeon("graveyard")
	var scaling := RunEnemyScaling.create(
		content.create_resolver(), graveyard, content.enemies, 1, ActiveModifiers.create([])
	)

	var prepared := PreparedEnemy.build(
		scaling, content, 1, "plague_ghoul", true, 0.0, RandomNumberGenerator.new()
	)

	assert_null(prepared.elite)


## Der Director bringt ihn wirklich: fünf Minuten Friedhof auf Stufe 1, jeder Gegner stirbt sofort
## (keine Obergrenze bremst). Mit 6 Credits kam er nie: Der Director spart nur, wenn er ihn gerade
## würfelt, und gibt das Konto im nächsten Takt für Ghule aus.
func test_the_director_really_spawns_him_in_the_graveyard() -> void:
	var content := SaveFixture.load_content().dungeon
	var graveyard := content.get_dungeon("graveyard")
	var modifiers := ActiveModifiers.create([])
	var scaling := RunEnemyScaling.create(
		content.create_resolver(), graveyard, content.enemies, 1, modifiers
	)
	var director := DirectorRun.create_for_dungeon(graveyard, 1, content, scaling, modifiers)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var alive: Dictionary[String, int] = {}
	var plague_count := 0
	var ghoul_count := 0
	var elapsed_ms := 0.0
	while elapsed_ms < 300000.0:
		elapsed_ms += 100.0
		var spawn_plan := director.advance(elapsed_ms / 1000.0, 100.0, alive, 0, 60, rng)
		plague_count += spawn_plan.get_count_of("plague_ghoul")
		ghoul_count += spawn_plan.get_count_of("ghoul")

	assert_gt(plague_count, 3, "Seuchen-Ghule in 5 Minuten (Ghule: %d)" % ghoul_count)
