extends GutTest

# Neu, ohne Vorbild in TheIdle: der `BossRoster` (welche Arena zu welchem Boss der Boss-Auswahl
# gehört) und seine Verweise auf die Inhalte (`GameContent.boss_encounters`). Regel 8: Das Roster
# prüft sich selbst und gegen die Inhalte; hier die echte Datei und jeder Ablehnungsfall. Die Bosse
# in den Inhalten: test_boss_encounters.gd.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"
const ROSTER_PATH: String = "res://src/features/boss_arena/boss_roster.tres"
const WARLOCK_ARENA_PATH: String = "res://src/features/boss_arena/boss_arena.tscn"
const DEATHKNIGHT_ARENA_PATH: String = "res://src/features/boss_arena/deathknight_arena.tscn"

var game_content: GameContent


func before_all() -> void:
	game_content = load(GAME_CONTENT_PATH) as GameContent


func _entry(boss_id: String, arena_scene: PackedScene) -> BossEntry:
	var entry := BossEntry.new()
	entry.boss_id = boss_id
	entry.arena_scene = arena_scene
	entry.portrait = _portrait_clip()
	return entry


func _portrait_clip() -> SpriteClipDef:
	var clip := SpriteClipDef.new()
	clip.sheet = load("res://assets/boss/Warlock_Walk.png")
	clip.frames = [1, 2] as Array[int]
	return clip


func test_the_real_roster_is_valid_against_the_real_content() -> void:
	var roster := load(ROSTER_PATH) as BossRoster
	assert_not_null(roster, "%s lässt sich nicht als BossRoster laden" % ROSTER_PATH)
	if roster == null:
		return

	assert_eq(roster.validate(game_content), [] as Array[String])


func test_the_real_roster_has_an_arena_for_each_boss() -> void:
	var roster := load(ROSTER_PATH) as BossRoster

	assert_eq(roster.get_entry("warlock").arena_scene.resource_path, WARLOCK_ARENA_PATH)
	assert_eq(roster.get_entry("deathknight").arena_scene.resource_path, DEATHKNIGHT_ARENA_PATH)
	assert_null(roster.get_entry("no_such_boss"))


func test_each_arena_fights_its_own_boss_and_has_the_matching_boss_scene() -> void:
	var warlock_arena := (load(WARLOCK_ARENA_PATH) as PackedScene).instantiate() as BossArena
	var deathknight_arena := (
		(load(DEATHKNIGHT_ARENA_PATH) as PackedScene).instantiate() as BossArena
	)

	assert_eq(warlock_arena.encounter_config.boss_id, "warlock")
	assert_eq(deathknight_arena.encounter_config.boss_id, "deathknight")
	assert_true(warlock_arena.boss_scene.instantiate() is WarlockBoss)
	assert_true(deathknight_arena.boss_scene.instantiate() is DeathknightBoss)
	warlock_arena.free()
	deathknight_arena.free()


func test_a_roster_entry_for_an_unknown_boss_is_rejected() -> void:
	var roster := BossRoster.new()
	roster.entries = [_entry("ghost", load(WARLOCK_ARENA_PATH))] as Array[BossEntry]

	assert_string_contains(" ".join(roster.validate(game_content)), "unbekannt")


func test_a_boss_of_the_content_missing_in_the_roster_is_reported() -> void:
	var roster := BossRoster.new()
	roster.entries = [_entry("warlock", load(WARLOCK_ARENA_PATH))] as Array[BossEntry]

	assert_string_contains(
		" ".join(roster.validate(game_content)), 'Boss "deathknight" steht nicht in der Auswahl'
	)


func test_a_doubled_roster_entry_is_rejected() -> void:
	var roster := BossRoster.new()
	roster.entries = (
		[_entry("warlock", load(WARLOCK_ARENA_PATH)), _entry("warlock", load(WARLOCK_ARENA_PATH))]
		as Array[BossEntry]
	)

	assert_string_contains(" ".join(roster.validate(game_content)), "doppelte boss_id")


func test_an_entry_without_an_arena_is_rejected() -> void:
	var roster := BossRoster.new()
	roster.entries = [_entry("warlock", null)] as Array[BossEntry]

	assert_string_contains(" ".join(roster.validate(game_content)), "arena_scene fehlt")


func test_an_arena_scene_that_is_no_boss_arena_is_rejected() -> void:
	var scene := PackedScene.new()
	scene.pack(Node2D.new())
	var roster := BossRoster.new()
	roster.entries = [_entry("warlock", scene)] as Array[BossEntry]

	assert_string_contains(" ".join(roster.validate(game_content)), "muss eine BossArena sein")


func test_an_arena_that_fights_another_boss_is_rejected() -> void:
	var roster := BossRoster.new()
	roster.entries = [_entry("deathknight", load(WARLOCK_ARENA_PATH))] as Array[BossEntry]

	assert_string_contains(
		" ".join(roster.validate(game_content)), "die Arena kämpft gegen warlock"
	)


func test_a_missing_roster_entry_is_rejected() -> void:
	var roster := BossRoster.new()
	roster.entries = [null] as Array[BossEntry]

	assert_string_contains(" ".join(roster.validate(game_content)), "entries[0] fehlt")


# --- Kacheln (PRD UI-Überarbeitung, Etappe 5; Regel 14) ---


func test_every_boss_has_a_portrait_and_an_opaque_accent_color() -> void:
	var roster := load(ROSTER_PATH) as BossRoster

	for entry in roster.entries:
		assert_not_null(entry.portrait, entry.boss_id)
		assert_eq(entry.portrait.validate(entry.portrait_frame_size), [] as Array[String])
		assert_eq(entry.accent_color.a, 1.0, entry.boss_id)


func test_the_accent_colors_follow_the_choice_of_daniel() -> void:
	# Warlock Violett, Deathknight Eisblau, Seelenhirte Geistergrün (21.11.2026), Archivar Gold.
	var roster := load(ROSTER_PATH) as BossRoster
	var hue_ranges: Dictionary[String, Vector2] = {
		"warlock": Vector2(0.70, 0.82),
		"deathknight": Vector2(0.52, 0.62),
		"soul_shepherd": Vector2(0.36, 0.48),
		"archivist": Vector2(0.08, 0.15),
	}

	for boss_id in hue_ranges:
		var hue := roster.get_entry(boss_id).accent_color.h
		assert_between(hue, hue_ranges[boss_id].x, hue_ranges[boss_id].y, boss_id)


func test_every_boss_shows_his_portrait_enlarged_by_whole_numbers() -> void:
	var roster := load(ROSTER_PATH) as BossRoster

	for entry in roster.entries:
		assert_gte(entry.portrait_scale, 1.0, entry.boss_id)
		assert_eq(entry.portrait_scale, floorf(entry.portrait_scale), "ganzzahlig: scharf")


func test_a_portrait_scale_below_one_is_rejected() -> void:
	var roster := load(ROSTER_PATH).duplicate(true) as BossRoster
	roster.entries[0].portrait_scale = 0.0

	assert_string_contains(" ".join(roster.validate(game_content)), "portrait_scale")


func test_an_entry_without_a_portrait_is_rejected() -> void:
	var roster := load(ROSTER_PATH).duplicate(true) as BossRoster
	roster.entries[0].portrait = null

	assert_string_contains(" ".join(roster.validate(game_content)), "portrait")


func test_a_portrait_that_does_not_fit_its_sheet_is_rejected() -> void:
	var roster := load(ROSTER_PATH).duplicate(true) as BossRoster
	roster.entries[0].portrait.frames = [99] as Array[int]

	assert_string_contains(" ".join(roster.validate(game_content)), "portrait")
