class_name ArenaEncounterTestCase
extends ArenaCombatTestCase
## Gemeinsame Hilfen der Arena-Tests zum Kampfablauf (Phase 7d: Entscheidung, Nachlauf, Ergebnis,
## Buchen, Ergebnis-Bildschirm). Das Ende eines Kampfes bucht sein Ergebnis in den `GameState`, der
## dafür geladen sein muss: Jeder Test beginnt deshalb mit einem laufenden Spiel (neuer Charakter).
##
## Zahlen: ein Frame 16 ms (`FRAME_S`); die Entscheidung fällt am Ende eines Frames und zählt nicht
## zur Wartezeit, 1200 ms sind also 75 weitere Frames. Basis-Angriffsschaden 1 (Seed 14, kein
## Krit): Ein Boss mit 1 Leben stirbt am ersten Treffer, der rund 29 Frames nach dem Schuss auf
## (900, 506) fällt.

const AIM: Vector2 = Vector2(900.0, 300.0)
const BOSS_POINT: Vector2 = Vector2(900.0, 506.0)
const WARLOCK: String = "warlock"


func before_each() -> void:
	super.before_each()
	start_a_new_game()


## Ein laufendes Spiel mit einem neuen Charakter.
func start_a_new_game() -> void:
	start_game_with(SaveData.create_new(game_content))


## Ein laufendes Spiel, dessen Lager bis auf eine Zelle (unten rechts) mit Ringen gefüllt ist: Der
## Ring der Beute (1 Zelle) passt noch, der Helm (2 x 2) nicht.
func start_game_with_the_storage_full() -> void:
	var storage_size := game_content.inventory_grid_config.storage_grid_size
	var filled: Array[GridItemEntry] = []
	for row in storage_size.y:
		for column in storage_size.x:
			var is_free_cell := column == storage_size.x - 1 and row == storage_size.y - 1
			if is_free_cell:
				continue
			filled.append(
				GridItemEntry.create("filler-%d-%d" % [column, row], "warlock_ring", column, row, 0)
			)
	start_game_with(SaveData.create_new(game_content).with_storage_grid(filled))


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


## Eine Arena, in der ein einziger Treffer den Boss besiegt (Boss mit 1 Leben, steht still).
func arena_with_a_weak_boss() -> BossArena:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.max_hp = 1.0
	return build_arena_with_boss(gameplay)


## Ein Schuss auf den Boss, danach Frames, bis das Ergebnis da ist (höchstens `limit`).
func fight_until_the_result(arena: BossArena, limit: int = 400) -> void:
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, BOSS_POINT)
	Input.action_release(&"fire")
	for frame in limit:
		if arena.get_encounter().get_phase() == BossEncounter.Phase.RESULT:
			return
		arena.run_frame_with_aim(FRAME_S, BOSS_POINT)


## Ein Treffer auf den Boss mit 100 Leben, damit etwas Schaden zu buchen ist: Schuss, danach Frames,
## bis der verursachte Schaden gestiegen ist und kein Feuerball mehr fliegt (höchstens 120; ein
## Brand-Takt des vorigen Treffers zählt nicht als Treffer, PRD Elemente und Zustände 6.6).
func hit_the_boss_once(arena: BossArena) -> void:
	var damage_before := arena.get_damage_dealt()
	# Die Abklingzeit des vorigen Schusses (0,5 s) soll abgelaufen sein: Ein einzelner Frame mit
	# gedrückter Taste feuert sonst nicht.
	run_frames(arena, 5, BOSS_POINT)
	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, BOSS_POINT)
	Input.action_release(&"fire")
	for frame in 120:
		arena.run_frame_with_aim(FRAME_S, BOSS_POINT)
		var has_hit := arena.get_damage_dealt() > damage_before
		if has_hit and weapon_of(arena).get_projectiles().is_empty():
			return


## Die Figur stirbt, und die Wartezeit bis zum Ergebnis vergeht (1 + 75 Frames).
func lose_and_wait(arena: BossArena) -> void:
	kill_the_player(arena)
	run_frames(arena, 76, AIM)


## Der Ergebnis-Bildschirm der Arena.
func result_screen_of(arena: BossArena) -> BossResultScreen:
	return arena.get_node("%ResultScreen") as BossResultScreen
