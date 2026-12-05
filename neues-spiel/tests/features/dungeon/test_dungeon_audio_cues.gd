extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 4): Die Töne des Dungeons an ihren Stellen: Tod eines
# Gegners, Treffer- und Schadenszahlen, Feuerball, Tod der Figur und das Pausenmenü (Ton und
# Leiserwerden des Ambientes). Der echte `AudioService` bekommt eine Probe-Config
# (`AudioTestHelper`).

const FIREBALL_SCENE: PackedScene = preload(
	"res://src/features/dungeon/abilities/dungeon_fireball.tscn"
)
const PLAYER_SCENE: PackedScene = preload("res://src/features/player/player_character.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://src/ui/pause_menu.tscn")

const PROBED_EVENTS: Array[SoundEvent.Id] = [
	SoundEvent.Id.ENEMY_HIT,
	SoundEvent.Id.ENEMY_DEATH,
	SoundEvent.Id.ELITE_DEATH,
	SoundEvent.Id.PLAYER_HURT,
	SoundEvent.Id.FIREBALL_CAST,
	SoundEvent.Id.PLAYER_DEATH,
	SoundEvent.Id.UI_POP,
]


func before_each() -> void:
	AudioTestHelper.install_probe(PROBED_EVENTS)


func after_each() -> void:
	AudioService.set_paused_ducking(false)
	AudioTestHelper.restore()


func _skeleton() -> EnemyDef:
	return load("res://src/config/dungeon/enemies/skeleton_melee.tres") as EnemyDef


func _voices(event: SoundEvent.Id) -> int:
	return AudioTestHelper.count_voices(event)


func test_a_normal_death_plays_the_enemy_death_event() -> void:
	var enemy_def := _skeleton()

	DungeonAudioCues.play_death(EnemyDeath.create(Vector2.ZERO, enemy_def))

	assert_eq(_voices(SoundEvent.Id.ENEMY_DEATH), 1)
	assert_eq(_voices(SoundEvent.Id.ELITE_DEATH), 0)


func test_an_elite_death_plays_the_elite_death_event() -> void:
	var enemy_def := _skeleton()

	DungeonAudioCues.play_death(EnemyDeath.create(Vector2.ZERO, enemy_def, [], true))

	assert_eq(_voices(SoundEvent.Id.ELITE_DEATH), 1)
	assert_eq(_voices(SoundEvent.Id.ENEMY_DEATH), 0)


func test_a_hit_number_on_an_enemy_plays_the_enemy_hit_event() -> void:
	DungeonAudioCues.play_number(DamageNumberKind.Kind.DUNGEON_NORMAL)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.DUNGEON_CRIT)

	assert_eq(_voices(SoundEvent.Id.ENEMY_HIT), 2)


func test_a_hit_on_a_weakness_or_resistance_plays_the_enemy_hit_event_too() -> void:
	DungeonAudioCues.play_number(DamageNumberKind.Kind.DUNGEON_WEAK)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.DUNGEON_WEAK_CRIT)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.DUNGEON_RESISTED)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.DUNGEON_RESISTED_CRIT)

	assert_eq(_voices(SoundEvent.Id.ENEMY_HIT), 4)


func test_a_player_hit_number_plays_the_player_hurt_event() -> void:
	DungeonAudioCues.play_number(DamageNumberKind.Kind.PLAYER_HIT)

	assert_eq(_voices(SoundEvent.Id.PLAYER_HURT), 1)


func test_heals_hints_and_boss_numbers_play_nothing_here() -> void:
	DungeonAudioCues.play_number(DamageNumberKind.Kind.HEAL)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.HEAL_REDUCED)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.HINT)
	DungeonAudioCues.play_number(DamageNumberKind.Kind.BOSS_NORMAL)

	assert_eq(_voices(SoundEvent.Id.ENEMY_HIT), 0)
	assert_eq(_voices(SoundEvent.Id.PLAYER_HURT), 0)


func test_a_fireball_shot_plays_the_fireball_cast_event() -> void:
	var fireball := add_child_autofree(FIREBALL_SCENE.instantiate()) as DungeonFireball
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	var stats := EffectiveAbilityStats.create(
		10.0, 500.0, 750.0, 350.0, 0.0, 2.0, 0.0, plans, 0, 0.0, 0.6
	)

	fireball.launch_shot(stats, 0.0, Vector2(100.0, 500.0), RandomNumberGenerator.new())

	assert_eq(_voices(SoundEvent.Id.FIREBALL_CAST), 1)


func test_the_death_of_the_figure_plays_the_player_death_event_once() -> void:
	var player := add_child_autofree(PLAYER_SCENE.instantiate()) as PlayerCharacter

	player.play_death()
	player.play_death()

	assert_eq(_voices(SoundEvent.Id.PLAYER_DEATH), 1)


func test_opening_the_pause_menu_ducks_the_ambience_and_plays_a_pop() -> void:
	var menu := add_child_autofree(PAUSE_MENU_SCENE.instantiate()) as PauseMenu

	menu.open()

	assert_true(AudioService._is_ducked)
	assert_eq(_voices(SoundEvent.Id.UI_POP), 1)


func test_closing_the_pause_menu_restores_the_ambience() -> void:
	var menu := add_child_autofree(PAUSE_MENU_SCENE.instantiate()) as PauseMenu
	menu.open()

	menu.close()

	assert_false(AudioService._is_ducked)
