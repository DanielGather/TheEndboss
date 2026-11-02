class_name DungeonWorld
extends FullscreenFeature
## Ein Dungeon-Lauf (`DungeonWorld.ts` und `DungeonScreen.tsx` in TheIdle,
## PRD_Dungeon_Survival_Modus): feste, nicht scrollende Welt (3000 x 1688, eine `Camera2D` passt
## sie ganz ins Fenster ein, Beschluss 12), Wellen von Gegnern, die am Rand erscheinen, die
## Spielfigur und der automatische Feuerball aus Phase 7 (nicht neu gebaut: `PlayerCharacter`,
## `FireballFlight`, `FireballProjectile`), EXP und Level-ups mit Pause, Endbedingung. Die Welt ist
## dünn:
## Entscheidungen treffen die Domain-Bausteine (`DungeonRun`, `SpawnSchedule`, `EdgeSpawn`,
## `EnemyHorde`, `FireballAutoCast`, `FireballVolley`, `LevelUpChoices`, `AbilityStats`), die Welt
## liest die Eingabe, ruft sie in der Reihenfolge der Referenz (`update`) und zeigt das Ergebnis.
##
## Der Ablauf (Phase 8c): bereit → läuft → Ende. "Bereit" zeigt den Start-Bildschirm
## (`DungeonStartScreen`) über der stillen Welt; "Dungeon betreten" beginnt den Lauf (`start_run`),
## "Zurück" und Esc schließen. Öffnet die Hauptszene die Welt als Neustart ("Wiederholen",
## `opened_as_restart`), beginnt der Lauf sofort. Im Lauf zeigt das HUD (`DungeonHud`) Leben, Level,
## EXP, Zeit, Welle, Kills und Gegner. Esc pausiert mit dem Pausenmenü des Boss-Kampfs
## (`PauseMenu`): "Weiterspielen" setzt fort, "Aufgeben" beendet den Lauf sofort wie mit dem Tod.
## Das Ende ist ein Sieg, wenn die Endbedingung erfüllt ist (alle Wellen besiegt), sonst eine
## Niederlage (Tod der Figur mit ihrer `death`-Animation und `death_result_delay_ms`, oder
## Aufgeben). Dann steht die Welt, der Ergebnis-Bildschirm (`DungeonResultScreen`) zeigt das
## Ergebnis, "Wiederholen" meldet `restart_requested`, "Zurück" und Esc `exit_requested`. Während
## des Todes tut Esc nichts (das Ergebnis kommt nach der Wartezeit).
##
## Ein Frame (`run_frame`): das Delta auf `max_frame_delta_ms` deckeln (Beschluss 24), dann je nach
## Phase des Laufs: Läuft er, vergeht Laufzeit, die Figur geht, regeneriert, Gegner spawnen nach dem
## Wellenplan (höchstens `max_total_alive_enemies`), die Gegner bewegen sich und greifen an, der
## Feuerball zielt und trifft, am Ende wird die Endbedingung geprüft. Stirbt die Figur, wartet der
## Lauf auf ihre Todesanimation; Gegner und schon fliegende Feuerbälle laufen weiter (außer
## `death_freezes_world`), treffen die Figur aber nicht mehr. Bereit und nach dem Ende geschieht
## nichts.
##
## Alle Zahlen der Figur kommen aus den Endwerten (Regel 9): Leben, Tempo, Regeneration, Lebensraub,
## Schaden, Krit und Abklingzeit (über `AbilityCharacterStats`); sie werden bei `stats_changed` neu
## gelesen. Ein Level-up pausiert den Baum (`get_tree().paused`, `pause_on_level_up`) und zeigt das
## Overlay (`LevelUpOverlay`, `PROCESS_MODE_WHEN_PAUSED`) mit der Auswahl aus
## `LevelUpChoices.select`; `choose_upgrade` setzt den Lauf fort. Gebucht wird genau einmal am Ende
## (`collect_dungeon_loot`, `record_combat_totals`) auf das Ergebnis aus `DungeonRun.take_result`;
## während des Laufs speichert nichts, ein Absturz lässt den Spielstand, wie er vor dem Lauf war.
## `debug_toggle` zeigt die Hitboxen, nur im Debug-Build; die Dev-Schalter (`DungeonDevConfig`)
## wirken nur dort, die Start-EXP mit dem Beginn des Laufs.

## Es ist Zeit für den Boss des Dungeons (nur der Anschluss, der Boss folgt in einem eigenen PRD).
signal boss_spawn_requested(boss: DungeonBossDef)
## Der Lauf hat begonnen ("Dungeon betreten" oder ein Neustart).
signal run_started
## Das Leben der Figur hat sich geändert (Schaden, Regeneration, Lebensraub).
signal player_hp_changed(hp: float, max_hp: float)
## Eine neue Welle hat begonnen (1-basiert, nur bei Wechsel).
signal wave_changed(wave_number: int)
## Ein Level-up wartet auf die Wahl; der Lauf ist pausiert (wenn die Config es will).
signal level_up_offered(choices: Array[AbilityUpgradeOption])
## Die Wahl ist getroffen und kein weiteres Level-up wartet: Der Lauf geht weiter.
signal run_resumed
## Der Lauf ist zu Ende und gebucht (einmal); der Ergebnis-Bildschirm ist zu sehen.
signal run_finished(result: DungeonRunResult)

## Dungeon und Stufe, mit denen die nächste Welt als Neustart beginnt ("Wiederholen", "Nächste
## Stufe"): Die Hauptszene ersetzt die Welt durch eine neue Instanz, die davon liest. Leer = die
## Auswahl aus dem Spielstand. Nur ein Neustart (`opened_as_restart`) liest und leert es.
static var restart_dungeon_id: String = ""
static var restart_tier: int = 0

## Leben der Figur, Lebensleiste und Hinweise, die nicht aus den Charakterwerten kommen.
@export var player_combat_config: PlayerCombatConfig
## Die Szene einer Schadenszahl.
@export var damage_number_scene: PackedScene
## Der Stil der Schadenszahlen (hier gelesen: wie weit über der Figur ihre Zahlen beginnen).
@export var damage_number_config: DamageNumberConfig

## Ist das ein Debug-Build? Bestimmt Hitbox-Debug und Dev-Schalter. Ein Test setzt es vor dem
## Einhängen.
var is_debug_build: bool = OS.is_debug_build()
## Der Anschluss für den Boss des Dungeons: Das Boss-Framework meldet über `report_killed`, dass er
## besiegt ist. Wird beim Einstellen des Laufs neu angelegt.
var boss_hook: BossHook = null
## Ersetzt die Dungeon-Inhalte des Spiels (leer: `GameState.game_content.dungeon`). Ein Test setzt
## sie vor dem Einhängen.
var content_override: DungeonContent = null
## Die Zufallsquelle des Laufs (leer: aus dem Zufall gesät). Ein Test setzt einen mit festem Seed
## vor dem Einhängen.
var rng_override: RandomNumberGenerator = null

var _content: DungeonContent = null
var _config: DungeonConfig = null
var _dungeon: DungeonDef = null
var _tier: int = 1
var _modifiers: ActiveModifiers = null
var _is_overtime_announced: bool = false
var _rng: RandomNumberGenerator = null
## Eigener Zufall für Elite-Würfe (aus dem Seed des Laufs abgeleitet, ohne den Hauptzufall zu
## verbrauchen: Die Würfe der Gegner bleiben, wie sie waren).
var _elite_rng: RandomNumberGenerator = null
var _run: DungeonRun = null
var _schedule: SpawnSchedule = null
var _enemy_scaling: RunEnemyScaling = null
var _director: DirectorRun = null
var _horde: EnemyHorde = null
var _vitals: PlayerVitals = null
var _auto_cast: FireballAutoCast = null
## Die freigeschalteten Fähigkeiten (`null`, solange nicht gewählt; Daniel-Feature).
var _firewave: AreaPulseAbility = null
var _flame_cloak: AreaPulseAbility = null
var _meteor_shower: MeteorShowerAbility = null
var _orbs: ExpOrbField = null
var _drops: ItemDropField = null
var _move_speed: float = 0.0
var _hp_regen: float = 0.0
var _ability_character_stats: AbilityCharacterStats = null
var _current_wave: int = 0
var _offered_choices: Array[AbilityUpgradeOption] = []

@onready var _camera: Camera2D = %Camera
@onready var _floor: ColorRect = %Floor
@onready var _letterbox_fill: ColorRect = %LetterboxFill
@onready var _player: PlayerCharacter = %Player
@onready var _player_health_bar: EntityHealthBar = %PlayerHealthBar
@onready var _enemies: DungeonEnemies = %Enemies
@onready var _fireball: DungeonFireball = %Fireball
@onready var _firewave_view: FirewaveView = %Firewave
@onready var _flame_cloak_view: FlameCloakView = %FlameCloak
@onready var _meteor_shower_view: MeteorShowerView = %MeteorShower
@onready var _orbs_view: ExpOrbsView = %ExpOrbs
@onready var _drops_view: ItemDropsView = %ItemDrops
@onready var _damage_numbers: Node2D = %DamageNumbers
@onready var _hud: DungeonHud = %Hud
@onready var _ability_list: AbilityListBar = %AbilityList
@onready var _level_up_overlay: LevelUpOverlay = %LevelUpOverlay
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _start_screen: DungeonStartScreen = %StartScreen
@onready var _result_screen: DungeonResultScreen = %ResultScreen


func _ready() -> void:
	_content = content_override if content_override != null else GameState.game_content.dungeon
	_config = _content.dungeon_config
	_rng = rng_override
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		if _config.debug_rng_seed != 0:
			_rng.seed = _config.debug_rng_seed
		else:
			_rng.randomize()
	_elite_rng = RandomNumberGenerator.new()
	_elite_rng.seed = _rng.seed + 1
	_floor.position = Vector2.ZERO
	_floor.size = _config.world_size
	_floor.color = _config.background_color
	_letterbox_fill.color = _config.letterbox_color
	_camera.position = _config.world_size / 2.0
	_player.place_at(_config.player_start)
	_pick_initial_selection()
	_horde = EnemyHorde.new()
	_auto_cast = FireballAutoCast.new()
	_orbs = ExpOrbField.new()
	_drops = ItemDropField.new()
	_orbs_view.config = _config.exp_orb
	_drops_view.config = _config.item_drop
	_drops_view.game_content = GameState.game_content
	_enemies.setup(_config)
	player_hp_changed.connect(_hud.show_hp)
	_refresh_stats()
	GameState.stats_changed.connect(_refresh_stats)
	_player_health_bar.setup(player_combat_config.health_bar)
	_set_debug_visible(is_debug_build and _config.debug_show_hitboxes)
	_connect_screens()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	fit_camera_to(get_viewport().get_visible_rect().size)
	_update_player_view()
	_hud.visible = false
	_start_screen.show_ability(_content.abilities.fireball)
	_refresh_start_screen()
	if opened_as_restart:
		start_run()
	else:
		_start_screen.open()


func _process(delta: float) -> void:
	run_frame(delta)


## Dass die Welt aus dem Baum geht (Zurück, Neustart, Schließen), hebt die Pause auf: Sie gehört dem
## Baum, nicht der Welt, und hielte sonst das Spiel danach an.
func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false


## Esc: vor dem Start und nach dem Ende schließen, im Lauf pausieren, während des Todes nichts.
## `debug_toggle` schaltet die Hitboxen um (nur im Debug-Build). Während einer Pause (Menü,
## Level-up) erreicht die Welt keine Eingabe; das Menü fängt Esc selbst.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		# Zuerst als erledigt markieren: Wer schließt, nimmt die Welt aus dem Baum.
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()
	elif event.is_action_pressed(&"debug_toggle"):
		get_viewport().set_input_as_handled()
		toggle_debug()


## Ein Frame mit dem Delta der Engine in Sekunden (die testbare Stelle).
func run_frame(raw_delta_s: float) -> void:
	var max_frame_delta_ms := GameState.game_content.game_config.max_frame_delta_ms
	var delta_ms := FrameDelta.cap_ms(raw_delta_s * 1000.0, max_frame_delta_ms)
	match _run.get_phase():
		DungeonRun.Phase.READY, DungeonRun.Phase.ENDED:
			return
		DungeonRun.Phase.RUNNING:
			_run_running_frame(delta_ms)
		DungeonRun.Phase.DYING:
			_run_dying_frame(delta_ms)
	if _run.get_phase() == DungeonRun.Phase.ENDED:
		_finish()


## Beginnt den Lauf ("Dungeon betreten", `startRun` der Referenz): Der Start-Bildschirm geht, das
## HUD kommt, die Dev-Start-EXP (nur im Debug-Build) zählt. Nur einmal.
func start_run() -> void:
	if not _run.start():
		return
	_start_screen.close()
	_hud.visible = true
	_hud.show_tier(_dungeon.display_name, _tier)
	_hud.show_hp(_vitals.hp, _vitals.max_hp)
	_hud.show_run(_run, _horde.get_alive_count())
	_refresh_ability_list()
	run_started.emit()
	gain_xp(_content.dev_config.get_starting_xp(is_debug_build))


## EXP gutschreiben (EXP-Orbs, Dev-Start-EXP): Jedes erreichte Level bekommt seine Auswahl. Das HUD
## zeigt das neue Level sofort, auch wenn danach kein Frame mehr kommt (das Level-up pausiert).
func gain_xp(amount: int) -> void:
	if amount <= 0:
		return
	_run.get_leveling().gain_xp(amount)
	_hud.show_run(_run, _horde.get_alive_count())
	_offer_next_level_up()


## Die Wahl eines Upgrades beim Level-up (`chooseUpgrade`): Sie gilt ab sofort; wartet ein weiteres
## Level-up, wird es gleich angeboten, sonst geht der Lauf weiter.
func choose_upgrade(option_id: String) -> void:
	if _offered_choices.is_empty():
		return
	_offered_choices = []
	_run.get_leveling().choose_upgrade(option_id)
	_unlock_chosen_abilities()
	_level_up_overlay.hide_choices()
	_set_paused(false)
	_refresh_ability_list()
	if not _offer_next_level_up():
		run_resumed.emit()


## Pausiert den laufenden Lauf und zeigt das Menü. Vor dem Start, während des Todes, nach dem Ende
## und während eines Level-ups geschieht nichts.
func pause() -> void:
	if not _is_playing():
		return
	_set_paused(true)
	_pause_menu.open()


## Setzt den Lauf nach der Pause fort.
func resume() -> void:
	if not is_paused():
		return
	_set_paused(false)
	_pause_menu.close()


## Aufgeben (`forfeit`, "Verlassen" der Referenz): Der Lauf endet sofort wie mit dem Tod, die Beute
## wird gebucht, das Ergebnis erscheint. Nur aus dem Pausenmenü; nach dem Tod geht es nicht mehr
## (`DungeonRun.forfeit`), gebucht wird so nie zweimal.
func forfeit() -> void:
	if not is_paused():
		return
	resume()
	if _run.forfeit():
		_finish()


## Ist der Lauf pausiert (das Menü offen)?
func is_paused() -> bool:
	return _pause_menu.visible


## Passt die ganze Welt in eine Fläche dieser Größe ein (keine Kamera-Verfolgung, PRD 4).
func fit_camera_to(view_size: Vector2) -> void:
	_camera.zoom = Vector2.ONE * ArenaGeometry.compute_fit_zoom(view_size, _config.world_size)


## Schaltet die Hitboxen von Figur, Gegnern, Pfeilen und Feuerbällen um. Im Release-Build tut es
## nichts (Regel 10).
func toggle_debug() -> void:
	if not is_debug_build:
		return
	_set_debug_visible(not _player.is_debug_visible())


func get_run() -> DungeonRun:
	return _run


func get_horde() -> EnemyHorde:
	return _horde


func get_player_vitals() -> PlayerVitals:
	return _vitals


func get_player() -> PlayerCharacter:
	return _player


func get_fireball() -> DungeonFireball:
	return _fireball


## Ist diese Fähigkeit in diesem Lauf freigeschaltet? Der Feuerball ist es immer.
func is_ability_unlocked(ability_id: DungeonAbility.Id) -> bool:
	match ability_id:
		DungeonAbility.Id.FIREWAVE:
			return _firewave != null
		DungeonAbility.Id.FLAME_CLOAK:
			return _flame_cloak != null
		DungeonAbility.Id.METEOR_SHOWER:
			return _meteor_shower != null
	return ability_id == DungeonAbility.BASE_ABILITY


func get_enemy_views() -> DungeonEnemies:
	return _enemies


func get_exp_orbs() -> ExpOrbField:
	return _orbs


func get_item_drops() -> ItemDropField:
	return _drops


## Die Upgrades, die gerade zur Wahl stehen (leer, wenn kein Level-up wartet).
func get_offered_choices() -> Array[AbilityUpgradeOption]:
	return _offered_choices.duplicate()


## Die Endwerte (Regel 9): Ändern sie sich, gelten die neuen ab dem nächsten Frame; ein höheres
## maximales Leben heilt nicht, ein niedrigeres begrenzt das Leben.
func _refresh_stats() -> void:
	var final_stats := GameState.get_final_stats()
	_modifiers.apply_to_player(final_stats)
	_move_speed = final_stats.move_speed.total
	_hp_regen = final_stats.hp_regen.total
	_ability_character_stats = AbilityCharacterStats.from_final_stats(
		final_stats, GameState.game_content.character_config
	)
	if _vitals == null:
		_vitals = PlayerVitals.create(final_stats.max_hp.total)
	else:
		_vitals.set_max_hp(final_stats.max_hp.total)
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_refresh_ability_list()


## Darf gespielt (und pausiert) werden? Nur im laufenden Lauf, solange die Figur lebt und kein
## Level-up auf seine Wahl wartet.
func _is_playing() -> bool:
	return _run.is_running() and _vitals.is_alive() and _offered_choices.is_empty()


func _on_cancel_pressed() -> void:
	match _run.get_phase():
		DungeonRun.Phase.READY, DungeonRun.Phase.ENDED:
			exit_requested.emit()
		DungeonRun.Phase.RUNNING:
			pause()
		# Stirbt die Figur (DYING), kommt das Ergebnis nach der Wartezeit; Esc greift nicht vor.


## Die Bildschirme melden Wünsche, die Welt führt sie aus (Call down, signal up).
func _connect_screens() -> void:
	_start_screen.selection_changed.connect(_on_selection_changed)
	_level_up_overlay.upgrade_chosen.connect(choose_upgrade)
	_start_screen.enter_requested.connect(start_run)
	_start_screen.back_requested.connect(exit_requested.emit)
	_result_screen.retry_requested.connect(restart_requested.emit)
	_result_screen.next_tier_requested.connect(_on_next_tier_requested)
	_result_screen.back_requested.connect(exit_requested.emit)
	_pause_menu.resume_requested.connect(resume)
	_pause_menu.forfeit_requested.connect(forfeit)


func _run_running_frame(delta_ms: float) -> void:
	_run.advance_time(delta_ms)
	_update_wave()
	_update_overtime()
	_update_boss()
	_player.advance(delta_ms, _read_movement_input(), _move_speed, _config.world_size)
	_regenerate(delta_ms)
	_spawn_enemies(delta_ms)
	var step := _horde.update(delta_ms, _player.get_hitbox(), _config, _rng)
	_damage_player(step.damage_to_player)
	_run.record_kills(step.deaths.size())
	_spawn_splits(step.deaths)
	_drop_loot(step.deaths)
	if _run.is_running():
		# Zielwahl und Flug des Feuerballs sehen dieselbe Liste (`AbilityController.update`); die
		# übrigen Fähigkeiten eine neue ohne die, die der Feuerball eben getötet hat.
		var targets := _horde.get_targets()
		_fire_fireball(delta_ms, targets)
		_apply_hits(_fireball.advance(delta_ms, targets, _config.world_size))
		_advance_unlocked_abilities(delta_ms, _horde.get_targets())
		_collect_loot(delta_ms)
		_run.check_end(_horde.get_alive_count(), boss_hook.is_killed())
	_update_views()


## Die Figur ist tot (`updateDeathSequence`): Sie spielt ihren Tod; Gegner und Feuerbälle laufen
## weiter, treffen die Figur nicht mehr (ihr Schaden zählt nicht), Kills zählen weiter.
func _run_dying_frame(delta_ms: float) -> void:
	_player.advance(delta_ms, Vector2.ZERO, _move_speed, _config.world_size)
	if not _player.config.death_freezes_world:
		var step := _horde.update(delta_ms, _player.get_hitbox(), _config, _rng)
		_run.record_kills(step.deaths.size())
		_apply_hits(_fireball.advance(delta_ms, _horde.get_targets(), _config.world_size))
	_run.advance_death(delta_ms)
	_update_views()


## Jeder Tote lässt einen EXP-Orb (seine `xp_reward`) und seine ausgewürfelten Drops fallen
## (`EnemyDrops`, zwei Würfe je Eintrag).
func _drop_loot(deaths: Array[EnemyDeath]) -> void:
	for death in deaths:
		_orbs.spawn(death.position, death.enemy_def.xp_reward, _config.exp_orb, _rng)
		for rolled_drop in EnemyDrops.roll(death.enemy_def.drops, _rng):
			_drops.spawn(death.position, rolled_drop, _config.item_drop, _rng)


## Orbs und Items, die die Figur erreicht haben: EXP gutschreiben (vielleicht ein Level-up), Items
## in die Beute des Laufs (gebucht wird erst am Ende).
func _collect_loot(delta_ms: float) -> void:
	var collected_xp := _orbs.advance(delta_ms, _player.position, _config.exp_orb)
	for collected_drop in _drops.advance(delta_ms, _player.position, _config.item_drop):
		_run.collect_loot(collected_drop.item_id, collected_drop.quantity)
	gain_xp(collected_xp)


func _update_wave() -> void:
	var wave_number := _run.get_wave_number()
	if wave_number == _current_wave:
		return
	_current_wave = wave_number
	wave_changed.emit(wave_number)
	var wave_label := _dungeon.scripted_waves[wave_number - 1].label
	if not wave_label.is_empty():
		_hud.show_banner(wave_label)


## Meldet den Boss einmal, wenn seine Zeit gekommen ist.
func _update_boss() -> void:
	if boss_hook.claim_if_due(_run.get_elapsed_seconds()):
		boss_spawn_requested.emit(_dungeon.boss)


## Zeigt den Hinweis der Druckphase einmal, wenn sie beginnt.
func _update_overtime() -> void:
	var overtime := _enemy_scaling.get_overtime()
	if _is_overtime_announced or not overtime.is_active(_run.get_elapsed_seconds()):
		return
	_is_overtime_announced = true
	_hud.show_banner(overtime.banner_text)


func _read_movement_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _regenerate(delta_ms: float) -> void:
	var hp_before := _vitals.hp
	_vitals.regenerate(_hp_regen, delta_ms, _config.hp_regen_enabled)
	if _vitals.hp != hp_before:
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)


## Der Wellenplan (feste Wellen) und der Director (Pool) entscheiden, wer kommt; jeder Neue
## erscheint an einem Punkt am Rand. Feste Wellen kosten keine Credits, zählen aber zur Obergrenze.
func _spawn_enemies(delta_ms: float) -> void:
	if _dungeon.uses_scripted_waves():
		var to_spawn := _schedule.advance(
			_run.get_elapsed_seconds(), delta_ms, _horde.count_alive_by_id(), _get_max_total_alive()
		)
		var elite_chance := EliteRoll.get_chance(
			_enemy_scaling.get_elite(),
			_tier,
			_run.get_elapsed_seconds() / RunEnemyScaling.SECONDS_PER_MINUTE,
			_modifiers.get_director_multiplier(ModifierEffect.DirectorKey.ELITE_CHANCE)
		)
		for enemy_id in to_spawn:
			var spawn_point := EdgeSpawn.pick(_rng, _config.world_size, _config.spawn_margin_px)
			_spawn_enemy(enemy_id, spawn_point, EliteRoll.roll_is_elite(elite_chance, _elite_rng))
	if _director != null and not boss_hook.is_director_paused():
		_spawn_director_packs(delta_ms)


## Die Obergrenze gleichzeitig lebender Gegner mit dem Faktor der Modifikatoren.
func _get_max_total_alive() -> int:
	var factor := _modifiers.get_director_multiplier(
		ModifierEffect.DirectorKey.MAX_TOTAL_ALIVE_ENEMIES
	)
	return maxi(1, roundi(_config.max_total_alive_enemies * factor))


func _spawn_director_packs(delta_ms: float) -> void:
	var spawn_plan := _director.advance(
		_run.get_elapsed_seconds(),
		delta_ms,
		_horde.count_alive_by_id(),
		_horde.get_alive_count(),
		_get_max_total_alive(),
		_rng
	)
	var director_config := _enemy_scaling.get_director()
	for group in spawn_plan.groups:
		var positions := EdgeSpawn.pick_pack(
			group.side,
			group.along_roll,
			group.count,
			_config.world_size,
			_config.spawn_margin_px,
			director_config.pack_spread_px,
			_rng
		)
		for member_index in positions.size():
			_spawn_enemy(group.enemy_id, positions[member_index], member_index < group.elite_count)


## Spawnt einen Gegner mit den Werten dieser Laufzeit; ein Elite bekommt dazu seine Affixe.
func _spawn_enemy(enemy_id: String, spawn_point: Vector2, is_elite: bool) -> void:
	var prepared := PreparedEnemy.build(
		_enemy_scaling, _content, _tier, enemy_id, is_elite, _run.get_elapsed_seconds(), _elite_rng
	)
	_horde.spawn(prepared.enemy_def, spawn_point, _rng, prepared.elite)


## Die Kopien, die Tode abgespalten haben (Affix "Teilend"): normale Gegner mit weniger Leben und
## kleiner, solange die Obergrenze aller Gegner es zulässt.
func _spawn_splits(deaths: Array[EnemyDeath]) -> void:
	for death in deaths:
		for split in death.splits:
			if _horde.get_alive_count() >= _get_max_total_alive():
				return
			var child := _horde.spawn(
				_enemy_scaling.scale(split.enemy_id, _run.get_elapsed_seconds()),
				split.position,
				_rng
			)
			child.hp = split.hp
			child.size_scale = split.size_scale
			child.has_entered_world = split.has_entered_world


## Der Director dieses Laufs, oder `null`, wenn der Dungeon nur feste Wellen hat.
func _build_director(tier: int) -> DirectorRun:
	if not _dungeon.uses_director():
		return null
	var pool := _dungeon.get_enemy_pool(tier)
	var entry_costs := PackedFloat64Array()
	for entry in pool:
		entry_costs.append(entry.get_cost(_content.get_enemy(entry.enemy_id)))
	return DirectorRun.create(
		_enemy_scaling.get_director(),
		_enemy_scaling.get_elite(),
		pool,
		entry_costs,
		tier,
		_modifiers,
		_enemy_scaling.get_overtime()
	)


## Schaden an der Figur (`applyDamageToPlayer`): ohne Unverwundbarkeit, mit Schadenszahl über ihr.
## Bei 0 Leben beginnt der Tod.
func _damage_player(amount: float) -> void:
	if amount <= 0.0:
		return
	_vitals.take_damage(amount)
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_show_number(_player_number_position(), amount, DamageNumberKind.Kind.PLAYER_HIT)
	if not _vitals.is_alive() and _run.report_death():
		_player.play_death()


## Der Feuerball (`AbilityController.update`): zielt auf den nächsten Gegner, startet die Cast-
## Animation, und die Figur gibt die Salve an der Stabspitze frei. Ein Dev-Schalter (nur im Debug-
## Build) schaltet ihn ab.
func _fire_fireball(delta_ms: float, targets: Array[TargetCandidate]) -> void:
	var disabled := _content.dev_config.get_disabled_ability_ids(is_debug_build)
	if disabled.has(DungeonAbility.Id.FIREBALL):
		return
	var stats := _compute_fireball_stats()
	var target := _auto_cast.advance(
		delta_ms, _player.position, targets, stats, _config.cooldown_while_no_target
	)
	if target == null:
		return
	var body_center := _player.position
	_player.play_cast(
		target.position.x - body_center.x,
		func() -> void: _launch_volley(stats, body_center, target.position)
	)


func _compute_firewave_stats() -> FirewaveStats:
	return FirewaveStats.compute(
		_content.abilities.firewave,
		_ability_character_stats,
		_applicable_effects(DungeonAbility.Id.FIREWAVE),
		_config.upgrade_limits
	)


func _compute_fireball_stats() -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_content.abilities.fireball,
		_ability_character_stats,
		_applicable_effects(DungeonAbility.Id.FIREBALL),
		_config.upgrade_limits
	)


## Die Salve startet an der Stabspitze und zielt von dort GERADE auf das Ziel (`launchAngleRad`).
func _launch_volley(stats: EffectiveAbilityStats, body_center: Vector2, aim_point: Vector2) -> void:
	var muzzle := _player.get_muzzle_position()
	var angle := Aim.launch_angle_rad(body_center, muzzle, aim_point)
	_fireball.launch_volley(FireballVolley.launch(stats, angle, muzzle, _rng))


## Legt die Fähigkeiten an, die ein gewähltes Upgrade freischaltet (`unlockAbility`), jede einmal.
func _unlock_chosen_abilities() -> void:
	var tally := AbilityEffectTally.from_effects(_applicable_effects(DungeonAbility.BASE_ABILITY))
	if tally.unlocked_abilities.has(DungeonAbility.Id.FIREWAVE) and _firewave == null:
		_firewave = AreaPulseAbility.new()
	if tally.unlocked_abilities.has(DungeonAbility.Id.FLAME_CLOAK) and _flame_cloak == null:
		_flame_cloak = AreaPulseAbility.new()
	if tally.unlocked_abilities.has(DungeonAbility.Id.METEOR_SHOWER) and _meteor_shower == null:
		_meteor_shower = MeteorShowerAbility.new()


## Die freigeschalteten Fähigkeiten (`updateUnlockedAbilities`): je ihr Takt, ihre Treffer durch
## dieselbe Anwendung wie beim Feuerball. `enemies` sind die Ziele nach den Treffern des Feuerballs.
func _advance_unlocked_abilities(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	_firewave_view.advance(delta_ms)
	if _firewave != null:
		var stats := _compute_firewave_stats()
		var pulse := _firewave.advance(
			delta_ms,
			stats.cooldown_ms,
			_player.position,
			stats.radius_px,
			enemies,
			FireballCombatStats.create(
				stats.damage_per_pulse, stats.crit_chance, stats.crit_damage, 0.0
			),
			_rng
		)
		if pulse != null:
			_firewave_view.show_pulse(pulse)
			_apply_hits(pulse.hits)
	if _flame_cloak != null:
		_advance_flame_cloak(delta_ms, enemies)
	if _meteor_shower != null:
		_advance_meteor_shower(delta_ms, enemies)


## Der Meteorschauer: Schwünge in Spielernähe mit den Werten der Upgrades ("Meteorschwarm",
## "größerer Radius", "mehr Schaden"), Schaden am Basiswert von `attack_damage` (Regel 9).
func _advance_meteor_shower(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	var meteor_config := _content.abilities.meteor_shower
	var stats := MeteorShowerStats.compute(
		meteor_config,
		_ability_character_stats,
		_applicable_effects(DungeonAbility.Id.METEOR_SHOWER),
		_config.upgrade_limits
	)
	var hits := _meteor_shower.advance(
		delta_ms, stats, meteor_config, _player.position, _config.world_size, enemies, _rng
	)
	_meteor_shower_view.show_zones(_meteor_shower.get_zones())
	_apply_hits(hits)


## Der Flammenmantel: passive Aura, tickt unabhängig vom Feuerball; ihr Radius wächst mit
## "größerer Radius" (`FlameCloakStats` mit den Effekten, die für ihn gelten).
func _advance_flame_cloak(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	var stats := FlameCloakStats.compute(
		_content.abilities.flame_cloak,
		_ability_character_stats,
		_applicable_effects(DungeonAbility.Id.FLAME_CLOAK),
		_config.upgrade_limits
	)
	_flame_cloak_view.show_aura(_player.position, stats.radius_px)
	var pulse := _flame_cloak.advance(
		delta_ms,
		stats.tick_interval_ms,
		_player.position,
		stats.radius_px,
		enemies,
		FireballCombatStats.create(
			stats.damage_per_tick, stats.crit_chance, stats.crit_damage, 0.0
		),
		_rng
	)
	if pulse != null:
		_apply_hits(pulse.hits)


## Die gewählten Upgrade-Effekte, die für diese Fähigkeit gelten.
func _applicable_effects(ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]:
	return AbilityStats.select_applicable_upgrade_effects(
		ability_id, _run.get_leveling().get_chosen_upgrade_ids(), _content.abilities.upgrades
	)


## Treffer anwenden (`applyAbilityDamage`): Schaden am Gegner mit Schadenszahl an seinem Kopf;
## gezählt wird die volle Zahl jedes Treffers (wie in der Referenz), daraus heilt der Lebensraub.
func _apply_hits(hits: Array[AbilityHit]) -> void:
	if hits.is_empty():
		return
	var total_damage := 0.0
	for hit in hits:
		var enemy := _horde.get_enemy(int(hit.target_id))
		if enemy != null and _horde.apply_damage(enemy.id, hit.amount):
			var head := enemy.position - Vector2(0.0, enemy.get_def().size_px / 2.0)
			_show_number(head, hit.amount, DamageNumberKind.for_dungeon_hit(hit.is_crit))
		total_damage += hit.amount
	_run.add_damage_dealt(total_damage)
	_heal_by_lifesteal(total_damage)


func _heal_by_lifesteal(damage_dealt: float) -> void:
	var hp_before := _vitals.hp
	_vitals.apply_lifesteal(damage_dealt, _ability_character_stats.lifesteal)
	if _vitals.hp == hp_before:
		return
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_show_number(_player_number_position(), _vitals.hp - hp_before, DamageNumberKind.Kind.HEAL)


func _player_number_position() -> Vector2:
	return _player.position - Vector2(0.0, damage_number_config.player_number_offset_y_px)


func _show_number(number_position: Vector2, amount: float, kind: DamageNumberKind.Kind) -> void:
	var number := damage_number_scene.instantiate() as DamageNumber
	number.show_number(number_position, amount, kind)
	_damage_numbers.add_child(number)


## Bietet das nächste gestaute Level-up an (`resolvePendingLevelUps`): Eines ohne verfügbare
## Optionen verfällt. Gibt zurück, ob jetzt eine Auswahl wartet.
func _offer_next_level_up() -> bool:
	var leveling := _run.get_leveling()
	while leveling.take_pending_level_up():
		var choices := _build_level_up_choices()
		if choices.is_empty():
			continue
		_offered_choices = choices
		_refresh_ability_list()
		_set_paused(_config.pause_on_level_up)
		# Ohne Pause liefe das Overlay sonst nicht (`PROCESS_MODE_WHEN_PAUSED`) und nähme keine Wahl.
		_level_up_overlay.process_mode = (
			Node.PROCESS_MODE_WHEN_PAUSED if _config.pause_on_level_up else Node.PROCESS_MODE_ALWAYS
		)
		_level_up_overlay.show_choices(
			choices, leveling.get_offered_level(), leveling.get_pick_counts()
		)
		level_up_offered.emit(choices)
		return true
	return false


func _build_level_up_choices() -> Array[AbilityUpgradeOption]:
	var options := LevelUpChoices.filter_disabled_ability_options(
		_content.abilities.upgrades, _content.dev_config.get_disabled_ability_ids(is_debug_build)
	)
	return LevelUpChoices.select(
		DungeonAbility.BASE_ABILITY,
		options,
		_run.get_leveling().get_pick_counts(),
		_config.upgrade_choices_per_level_up,
		_rng
	)


func _set_paused(should_pause: bool) -> void:
	if is_inside_tree():
		get_tree().paused = should_pause


## Die Auswahl am Anfang: nach einem Neustart die vorgemerkte, sonst die letzte aus dem Spielstand
## (der erste freie Dungeon, seine zuletzt gewählte Stufe), auf die wählbaren Stufen begrenzt.
func _pick_initial_selection() -> void:
	var selection := DungeonSelection.pick_initial(
		_content,
		_config,
		_get_progress(),
		restart_dungeon_id if opened_as_restart else "",
		restart_tier if opened_as_restart else 0
	)
	if opened_as_restart:
		restart_dungeon_id = ""
		restart_tier = 0
	_select(selection.dungeon, selection.tier)


## Stellt den Lauf auf diesen Dungeon und diese Stufe ein (nur solange er bereit ist): Lauf,
## Wellenplan, Gegnerwerte und Director beginnen von vorn.
func _select(dungeon: DungeonDef, tier: int) -> void:
	_dungeon = dungeon
	_tier = tier
	_run = DungeonRun.create(_config, _dungeon, _player.config.death_result_delay_ms)
	_schedule = SpawnSchedule.create(_dungeon.scripted_waves)
	_modifiers = ActiveModifiers.create(_content.find_modifiers(_dungeon.get_modifier_ids(tier)))
	_enemy_scaling = RunEnemyScaling.create(
		_content.create_resolver(), _dungeon, _content.enemies, tier, _modifiers
	)
	_director = _build_director(tier)
	_current_wave = _run.get_wave_number()
	_is_overtime_announced = false
	boss_hook = BossHook.create(_dungeon.boss)
	if _vitals != null:
		_refresh_stats()


func _get_progress() -> Dictionary[String, DungeonProgressEntry]:
	if GameState.save_data == null:
		return {}
	return GameState.save_data.dungeon_progress


## Zeigt Dungeons, Stufenwahl und Bewertung des Start-Bildschirms für die jetzige Auswahl.
func _refresh_start_screen() -> void:
	var progress := _get_progress()
	var choices := DungeonSelection.build_choices(_content, progress)
	_start_screen.show_dungeons(choices, _dungeon)
	_start_screen.show_modifiers(_modifiers.modifiers)
	var highest := DungeonProgress.get_highest_unlocked_tier(progress, _dungeon, _config)
	_start_screen.show_tier_range(_dungeon.min_tier, maxi(highest, _dungeon.min_tier), _tier)
	var game_content := GameState.game_content
	_start_screen.show_assessment(
		TierAssessment.assess(
			_content,
			_dungeon,
			_tier,
			GameState.get_final_stats(),
			CharacterStats.compute_final_stats([], {}, game_content),
			game_content.character_config
		)
	)


func _on_selection_changed(dungeon: DungeonDef, tier: int) -> void:
	if _run.get_phase() != DungeonRun.Phase.READY:
		return
	var wanted_tier := tier
	if dungeon != _dungeon:
		wanted_tier = DungeonProgress.get_entry(_get_progress(), dungeon).last_selected_tier
	_select(dungeon, DungeonSelection.clamp_tier(_config, _get_progress(), dungeon, wanted_tier))
	_refresh_start_screen()


func _on_next_tier_requested() -> void:
	restart_dungeon_id = _dungeon.id
	restart_tier = _tier + 1
	restart_requested.emit()


## Der Lauf ist zu Ende: Das Ergebnis gibt `take_result` genau einmal heraus, es wird gebucht, das
## HUD geht, der Ergebnis-Bildschirm kommt. Gebucht wird erst jetzt, nie während des Laufs; ein
## Fehlschlag wird mit Code geloggt, nie mit Spielstandinhalten.
func _finish() -> void:
	var result := _run.take_result()
	if result == null:
		return
	var loot_outcome := GameState.collect_dungeon_loot(result.loot)
	_log_booking_failure(loot_outcome, "Beute")
	var highest_before := DungeonProgress.get_highest_unlocked_tier(
		_get_progress(), _dungeon, _config
	)
	var is_cleared := result.ending == DungeonRun.Ending.COMPLETED
	var progress_outcome := GameState.record_dungeon_result(_dungeon, _tier, is_cleared)
	_log_booking_failure(progress_outcome, "Fortschritt")
	restart_dungeon_id = _dungeon.id
	restart_tier = _tier
	var elapsed_ms := roundi(result.elapsed_seconds * 1000.0)
	var totals_outcome := GameState.record_combat_totals(
		CombatRunTotals.create(result.damage_dealt, result.kills, elapsed_ms, elapsed_ms)
	)
	_log_booking_failure(totals_outcome, "Schaden und Kills")
	_hud.visible = false
	_refresh_ability_list()
	_result_screen.show_result(result, GameState.game_content)
	var highest_after := DungeonProgress.get_highest_unlocked_tier(
		_get_progress(), _dungeon, _config
	)
	_result_screen.show_tier_outcome(
		_dungeon.display_name,
		_tier,
		is_cleared,
		highest_after if highest_after > highest_before else 0,
		(
			is_cleared
			and DungeonProgress.is_tier_unlocked(_get_progress(), _dungeon, _config, _tier + 1)
		)
	)
	run_finished.emit(result)


func _log_booking_failure(booking_outcome: Outcome, booked_part: String) -> void:
	if booking_outcome.is_ok:
		return
	push_error(
		(
			"%s: %s des Dungeon-Laufs nicht gebucht. %s"
			% [booking_outcome.code, booked_part, booking_outcome.message]
		)
	)


func _update_views() -> void:
	_update_player_view()
	_hud.show_run(_run, _horde.get_alive_count())
	_refresh_ability_list()
	_enemies.sync(_horde)
	_orbs_view.sync(_orbs, _player.position)
	_drops_view.sync(_drops, _player.position)


## Die Fähigkeiten-Leiste unten: zeigt, was die freigeschalteten Fähigkeiten gerade können (Stats
## mit Charakterwerten und gewählten Upgrades) und wie weit ihre Abklingzeit ist. Sichtbar nur im
## laufenden Lauf ohne wartende Level-up-Wahl (das Overlay deckt sie sonst); die Pause lässt sie
## stehen, damit man über die Fähigkeiten fahren kann.
func _refresh_ability_list() -> void:
	_ability_list.visible = _run.is_running() and _offered_choices.is_empty()
	if not _ability_list.visible:
		return
	_ability_list.show_abilities(_build_ability_infos())


## Die freigeschalteten Fähigkeiten in der Reihenfolge der Freischaltung, jede mit ihren aktuellen
## Zahlen (dieselben Stats wie im Kampf, Regel 9).
func _build_ability_infos() -> Array[AbilityInfo]:
	var infos: Array[AbilityInfo] = [
		AbilityInfo.from_fireball(_compute_fireball_stats(), _auto_cast.cooldown)
	]
	if _firewave != null:
		infos.append(AbilityInfo.from_firewave(_compute_firewave_stats(), _firewave.get_cooldown()))
	if _flame_cloak != null:
		var cloak_stats := FlameCloakStats.compute(
			_content.abilities.flame_cloak,
			_ability_character_stats,
			_applicable_effects(DungeonAbility.Id.FLAME_CLOAK),
			_config.upgrade_limits
		)
		infos.append(AbilityInfo.from_flame_cloak(cloak_stats, _flame_cloak.get_cooldown()))
	if _meteor_shower != null:
		var meteor_stats := MeteorShowerStats.compute(
			_content.abilities.meteor_shower,
			_ability_character_stats,
			_applicable_effects(DungeonAbility.Id.METEOR_SHOWER),
			_config.upgrade_limits
		)
		infos.append(AbilityInfo.from_meteor_shower(meteor_stats, _meteor_shower.get_cooldown()))
	return infos


## Tiefe der Figur auf derselben Skala wie die Gegner (Fuß-y), Leiste auf der Körpermitte.
func _update_player_view() -> void:
	_player.z_index = clampi(
		roundi(_player.get_foot_y()), -EnemyView.MAX_Z_INDEX, EnemyView.MAX_Z_INDEX
	)
	_player_health_bar.position = _player.position
	_player_health_bar.show_fraction(_vitals.get_hp_fraction())


func _set_debug_visible(should_show: bool) -> void:
	_player.set_debug_visible(should_show)
	_enemies.set_debug_visible(should_show)
	_fireball.set_debug_visible(should_show)


func _on_viewport_size_changed() -> void:
	fit_camera_to(get_viewport().get_visible_rect().size)
