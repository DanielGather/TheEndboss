class_name ArenaCombatTestCase
extends UiStateTestCase
## Gemeinsame Hilfen der Arena-Tests zum Kampf der Spielfigur (Feuerball, Blink, Leben, Übungsziel):
## eine frische Arena mit Fälschung für den Mauszeiger und einem Generator mit festem Seed, die
## Knoten der Arena unter kurzen Namen und das Abspielen von Frames. Die Eingabe läuft über die
## echten Actions (`Input.action_press`); den Zielpunkt gibt der Test mit (`run_frame_with_aim`),
## denn die Mausposition lässt sich in einem Lauf ohne Fenster nicht vorgeben.
##
## Erwartete Werte der Tests sind von Hand gerechnet: Start der Figur (900, 893), Stabspitze
## (972, 902) beim Blick nach rechts (72 und 9 vom Körper), Hitbox-Radius der Figur 18, Übungsziel
## bei (900, 300) mit Radius 60 und Leben 100, Feuerball 700 Einheiten pro Sekunde mit Basis-
## Abklingzeit 0,5 s und Trefferradius 22,5, Basis-Charakterwerte aus `character_config.tres`.

const BossArenaScene = preload("res://src/features/boss_arena/boss_arena.tscn")
const PLAYER_START: Vector2 = Vector2(900.0, 893.0)
const MUZZLE_RIGHT: Vector2 = Vector2(972.0, 902.0)
const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const FRAME_S: float = 0.016
const COMBAT_ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right", &"fire", &"blink"
]

var fake_cursor: FakeCursorAdapter
## Ersetzt die Config des Kampfes (Boss-ID, Wartezeit nach dem Sieg), bevor die Arena eingehängt
## wird (die Arena legt den Kampf in `_ready` an). Leer: die Config der Szene.
var encounter_config_override: BossEncounterConfig = null
## Ersetzt die Config der Spielfigur (Wartezeit und Einfrieren beim Tod) vor dem Einhängen.
var player_config_override: WizardSpriteConfig = null


func after_each() -> void:
	for action in COMBAT_ACTIONS:
		Input.action_release(action)
	encounter_config_override = null
	player_config_override = null
	super.after_each()


## Eine Arena mit Fälschung für den Mauszeiger. `is_debug_build` false = wie im Release-Build (kein
## Übungsziel). `blink_override` ersetzt die `BlinkConfig` vor `_ready()` (die Fähigkeit liest sie
## beim Anlegen). Der Generator der Waffe hat den Seed 14 (erster Wurf 0,9965: kein Krit bei den
## 5 % der Basis-Krit-Chance), sonst würfelte `_ready()` ihn zufällig.
func build_arena(is_debug_build: bool = true, blink_override: BlinkConfig = null) -> BossArena:
	return _instantiate_arena(is_debug_build, blink_override, null, false)


## Eine Arena mit dem Warlock. Der Boss steht still (`quiet_gameplay_config`: kein Geschoss in
## absehbarer Zeit), wenn `gameplay` leer ist; sonst gilt diese Config. Sein Generator hat den Seed
## 1. Ein Übungsziel gibt es mit Boss nicht.
func build_arena_with_boss(
	gameplay: WarlockGameplayConfig = null, is_debug_build: bool = true
) -> BossArena:
	var boss_config := gameplay if gameplay != null else WarlockBossFixture.quiet_gameplay_config()
	return _instantiate_arena(is_debug_build, null, boss_config, true)


func _instantiate_arena(
	is_debug_build: bool,
	blink_override: BlinkConfig,
	boss_gameplay: WarlockGameplayConfig,
	with_boss: bool
) -> BossArena:
	fake_cursor = FakeCursorAdapter.new()
	var arena := BossArenaScene.instantiate() as BossArena
	arena.is_debug_build = is_debug_build
	if blink_override != null:
		arena.blink_config = blink_override
	if not with_boss:
		arena.boss_scene = null
	arena.boss_gameplay_config = boss_gameplay
	arena.boss_rng = seeded(1) if with_boss else null
	arena.boss_loot_rng = seeded(3)
	if encounter_config_override != null:
		arena.encounter_config = encounter_config_override
	if player_config_override != null:
		(arena.get_node("%Player") as PlayerCharacter).config = player_config_override
	(arena.get_node("%AimCursor") as AimCursor).cursor_adapter = fake_cursor
	add_child_autofree(arena)
	weapon_of(arena).rng = seeded(14)
	return arena


func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func player_of(arena: BossArena) -> PlayerCharacter:
	return arena.get_node("%Player") as PlayerCharacter


func weapon_of(arena: BossArena) -> FireballWeapon:
	return arena.get_node("%Fireballs") as FireballWeapon


func cursor_of(arena: BossArena) -> AimCursor:
	return arena.get_node("%AimCursor") as AimCursor


func numbers_of(arena: BossArena) -> Node2D:
	return arena.get_node("%DamageNumbers") as Node2D


## Das Übungsziel der Arena (`null` im Release-Build).
func target_of(arena: BossArena) -> PracticeTarget:
	return arena.get_practice_target()


## `count` Frames zu 16 ms mit diesem Zielpunkt.
func run_frames(arena: BossArena, count: int, aim_point: Vector2) -> void:
	for frame in count:
		arena.run_frame_with_aim(FRAME_S, aim_point)


## Lässt die volle Abklingzeit von Blink vergehen (fünf Frames zu 1000 ms, der Deckel eines Frames).
func wait_for_the_blink_cooldown(arena: BossArena) -> void:
	for second in 5:
		arena.run_frame_with_aim(1.0, Vector2(100.0, 902.0))


## Frames mit diesem Zielpunkt, bis der Feuerball das Ziel getroffen oder verfehlt hat (höchstens
## `limit` Frames).
func run_until_resolved(arena: BossArena, aim_point: Vector2, limit: int = 200) -> void:
	var target := target_of(arena)
	for frame in limit:
		arena.run_frame_with_aim(FRAME_S, aim_point)
		var state := target.state
		if state.hit_count + state.miss_count > 0:
			return


## Das Spiel mit eigenen Basiswerten: Jeder Wert in `base_values` ersetzt den Basiswert
## (`default_value`) in der `CharacterConfig`; Untergrenze und Obergrenze der Config bleiben. So
## lässt sich ein Wert wie 100 % Krit-Chance herstellen, den echte Ausrüstung nicht erreicht.
## Ändert den Inhalt, den `GameState` benutzt; `after_each` der Basisklasse stellt ihn wieder her.
func use_base_stats(base_values: Dictionary[Stats.StatKey, float]) -> void:
	var content := game_content.duplicate() as GameContent
	var config := game_content.character_config.duplicate() as CharacterConfig
	for stat_key: Stats.StatKey in base_values:
		var original := game_content.character_config.get_range(stat_key)
		var replacement := StatRange.new()
		replacement.default_value = base_values[stat_key]
		replacement.min_value = original.min_value
		replacement.max_value = original.max_value
		config.set(Stats.get_key_name(stat_key).to_lower(), replacement)
	content.character_config = config
	GameState.setup(content, SaveService)


## Der Schaden, den der zuletzt gestartete Feuerball beim Abschuss gewürfelt hat.
func last_launch_damage(arena: BossArena) -> DamageRoll:
	var projectiles := weapon_of(arena).get_projectiles()
	return projectiles[projectiles.size() - 1].flight.damage_roll


## Ein laufendes Spiel mit einem neuen Charakter: Das Ende eines Kampfes bucht sein Ergebnis in den
## `GameState`, der dafür geladen sein muss.
func start_a_new_game() -> void:
	start_game_with(SaveData.create_new(game_content))


## Die Spielfigur verliert ihr ganzes Leben (der Kampf ist am Ende des nächsten Frames verloren).
func kill_the_player(arena: BossArena) -> void:
	var vitals := arena.get_player_vitals()
	vitals.take_damage(vitals.max_hp)


## Der Boss verliert sein ganzes Leben (der Kampf ist am Ende des nächsten Frames gewonnen).
func defeat_the_boss(arena: BossArena) -> void:
	arena.get_boss().take_damage(arena.get_boss().get_max_hp())


## Die Config der Spielfigur mit dieser Wartezeit nach dem Tod und diesem Einfrieren.
func player_config_with_death(delay_ms: int, freezes_world: bool) -> WizardSpriteConfig:
	var config := (
		load("res://src/config/wizard_sprite_config.tres").duplicate() as WizardSpriteConfig
	)
	config.death_result_delay_ms = delay_ms
	config.death_freezes_world = freezes_world
	return config


## Die Config des Kampfes mit dieser Wartezeit nach dem Sieg.
func encounter_config_with_victory_delay(delay_ms: int) -> BossEncounterConfig:
	var config := (
		load("res://src/config/boss_encounter_config.tres").duplicate() as BossEncounterConfig
	)
	config.victory_result_delay_ms = delay_ms
	return config


## Ein neuer Charakter mit diesem Ausrüstungsstück im aktiven Raster, geladen (`stats_changed`
## wirkt danach auf eine schon offene Arena nur, wenn der Test es selbst auslöst).
func start_game_with_active_item(item_id: String) -> void:
	var base := new_character_with_inventory({})
	var item := GridItemEntry.create("test-%s" % item_id, item_id, 0, 0, 0)
	start_game_with(base.with_active_grid([item] as Array[GridItemEntry]))
