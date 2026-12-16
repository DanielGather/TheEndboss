class_name DungeonWorld
extends FullscreenFeature
## Ein Dungeon-Lauf (`DungeonWorld.ts` und `DungeonScreen.tsx` in TheIdle,
## PRD_Dungeon_Survival_Modus): feste, nicht scrollende Welt (3000 x 1688, eine `Camera2D` passt
## sie ganz ins Fenster ein, Beschluss 12), Wellen von Gegnern, die am Rand erscheinen, die
## Spielfigur und der automatische Feuerball aus Phase 7 (nicht neu gebaut: `PlayerCharacter`,
## `FireballFlight`, `FireballProjectile`), EXP und Level-ups mit Pause, Endbedingung. Die Welt ist
## dünn: Entscheidungen treffen die Domain-Bausteine (`DungeonRun`, `SpawnSchedule`, `EdgeSpawn`,
## `EnemyHorde`, `StartSpell`, `FireballVolley`, `LevelUpChoices`, `AbilityStats`), die Welt liest
## die Eingabe, ruft sie in der Reihenfolge der Referenz (`update`) und zeigt das Ergebnis.
##
## Der Ablauf: bereit → läuft → Ende. Dungeon und Stufe wählt das Dungeon-Fenster der Hauptszene
## (`DungeonPanel`) vor; es öffnet die Welt mit `opened_as_restart`, und der Lauf beginnt sofort
## (`start_run`), ebenso nach "Wiederholen" und "Nächste Stufe". Esc schließt eine Welt, die noch
## nicht läuft. Im Lauf zeigt das HUD (`DungeonHud`) Leben, Level,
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
## dem `UpgradeRoller`; `choose_upgrade` setzt den Lauf fort. Gebucht wird genau einmal am Ende
## (`collect_dungeon_loot`, `record_combat_totals`) auf das Ergebnis aus `DungeonRun.take_result`;
## während des Laufs speichert nichts, ein Absturz lässt den Spielstand, wie er vor dem Lauf war.
## `debug_toggle` zeigt die Hitboxen, nur im Debug-Build; die Dev-Schalter (`DungeonDevConfig`)
## wirken nur dort, die Start-EXP mit dem Beginn des Laufs.

## Es ist Zeit für den Boss des Dungeons (nur der Anschluss, der Boss folgt in einem eigenen PRD).
signal boss_spawn_requested(boss: DungeonBossDef)
## Der Lauf hat begonnen ("Dungeon betreten" oder ein Neustart).
signal run_started
## Die Werte des Laufs haben sich geändert (Upgrade, Ausrüstung); das Charakterfenster zeigt sie.
signal run_stats_changed(character: AbilityCharacterStats, bonuses: AbilityEffectTally)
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
## Die vom Spieler zugeschalteten Modifikatoren (IDs); gelesen und geleert wie `restart_tier`.
static var restart_modifier_ids: PackedStringArray = PackedStringArray()
## Die beim Betreten eingesetzten Verbrauchsgüter (schon verbraucht; PRD_Verbrauchsgueter_Verbannen
## 7). Die Welt baut daraus ihre `RunModifiers` und leert die Liste (ein Neustart setzt keine ein).
static var start_consumables: Dictionary[String, int] = {}

## Leben der Figur, Lebensleiste und Hinweise, die nicht aus den Charakterwerten kommen.
@export var player_combat_config: PlayerCombatConfig
## Die Szene einer Schadenszahl.
@export var damage_number_scene: PackedScene
## Der Stil der Schadenszahlen (hier gelesen: wie weit über der Figur ihre Zahlen beginnen).
@export var damage_number_config: DamageNumberConfig
## Das Damage-Meter (Werte der Auswertung); leer = der Lauf zählt nicht.
@export var damage_meter_config: DamageMeterConfig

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
var _chosen_modifier_ids: PackedStringArray = PackedStringArray()
var _endless: EndlessContinuation = null
var _is_overtime_announced: bool = false
var _rng: RandomNumberGenerator = null
## Eigener Zufall für Elite-Würfe (aus dem Seed des Laufs abgeleitet, ohne den Hauptzufall zu
## verbrauchen: Die Würfe der Gegner bleiben, wie sie waren).
var _elite_rng: RandomNumberGenerator = null
var _run: DungeonRun = null
var _spawner: RunSpawner = null
var _enemy_scaling: RunEnemyScaling = null
var _horde: EnemyHorde = null
var _vitals: PlayerVitals = null
## Der Start-Zauber der Figur (`DungeonSpellcaster`, heute der Feuerball).
var _caster: DungeonSpellcaster = null
## Die freigeschalteten Fähigkeiten (`null`, solange nicht gewählt; Daniel-Feature).
var _unlocked: UnlockedAbilities
var _behaviors: UpgradeBehaviors
var _blink: DungeonBlink = null
var _lifesteal_budget: LifestealBudget = LifestealBudget.new()
var _numbers: DungeonDamageNumbers = null
var _hit_applier: DungeonHitApplier = null
var _loot: DungeonRunLoot = null
var _goblin: DungeonTreasureGoblin = null
var _run_end: DungeonRunEnd = null
var _relic_behaviors: DungeonRelicBehaviors = null
var _loot_dev_tools: DungeonLootDevTools = null
## Was Verbrauchsgüter und Relikte an diesem Lauf ändern (zu Laufbeginn gebaut).
var _run_modifiers: RunModifiers = RunModifiers.create_neutral()
var _character_rules: CharacterRules = GameState.get_character_rules()
var _move_speed: float = 0.0
var _hp_regen: float = 0.0
## Die Summe aller gewählten Effekte, für Werte des ganzen Laufs (Aufsammelradius, Regeneration).
var _run_bonuses: AbilityEffectTally = AbilityEffectTally.new()
## Der Schadensbonus der Relikte je Fähigkeit (PRD_Sockel_Praegen 4.3).
var _relic_damage: Dictionary[DungeonAbility.Id, DamageBonusEffect] = {}
var _ability_character_stats: AbilityCharacterStats = null
var _current_wave: int = 0
var _level_ups: DungeonLevelUps = null
var _arena: DungeonArena = null

@onready var _camera: DungeonCamera = %Camera
@onready var _floor: ColorRect = %Floor
@onready var _letterbox_fill: ColorRect = %LetterboxFill
@onready var _player: PlayerCharacter = %Player
@onready var _player_health_bar: PlayerHealthBar = %PlayerHealthBar
@onready var _enemies: DungeonEnemies = %Enemies
@onready var _fireball: DungeonFireball = %Fireball
@onready var _damage_numbers: Node2D = %DamageNumbers
@onready var _hud: DungeonHud = %Hud
@onready var _damage_meter_panel: DamageMeterPanel = %DamageMeterPanel
@onready var _ability_list: AbilityListBar = %AbilityList
@onready var _upgrade_bar: UpgradeBar = %UpgradeBar
@onready var _dev_panel: DevUpgradePanel = %DevPanel
@onready var _level_up_overlay: LevelUpOverlay = %LevelUpOverlay
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _result_screen: DungeonResultScreen = %ResultScreen
@onready var _endless_offer: EndlessOfferOverlay = %EndlessOffer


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
	_arena = DungeonArena.create(_config, _camera, _floor, _letterbox_fill)
	_player.place_at(_config.player_start)
	_horde = EnemyHorde.new()
	_numbers = DungeonDamageNumbers.create(_damage_numbers, damage_number_scene)
	_hit_applier = DungeonHitApplier.create(_horde, _numbers, _lifesteal_budget, _content)
	_hit_applier.warns_unattributed = is_debug_build
	_hit_applier.card_effects = CardHitEffects.create(_rng)
	_behaviors = UpgradeBehaviors.create(%Sparks as SparkView, %Phoenix as PhoenixView)
	var ability_views := UnlockedAbilityViews.create(
		%Firewave as FirewaveView,
		%FlameCloak as FlameCloakView,
		%MeteorShower as MeteorShowerView,
		%Firestorm as FirestormView
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, _config.upgrade_limits, ability_views)
	var run_modifiers := RunModifiersBuilder.build(
		start_consumables, _get_consumables(), GameState.get_active_relics()
	)
	start_consumables = {}
	_relic_damage = run_modifiers.get_damage_effects()
	_run_modifiers = run_modifiers
	_pick_initial_selection()
	_caster = DungeonSpellcaster.create(
		_fireball, _player, _behaviors, _content, _applicable_effects, _rng
	)
	_caster.life_paid.connect(player_hp_changed.emit)
	_caster.bond_source = _run.get_leveling().get_upgrades().waypoints
	_loot = DungeonRunLoot.create(
		_content,
		GameState.game_content,
		%ExpOrbs as ExpOrbsView,
		%ItemDrops as ItemDropsView,
		%Chests as ChestsView,
		%Magnets as DungeonMagnets,
		_numbers,
		_rng.seed
	)
	_loot.set_run(_dungeon, _tier, _modifiers, GameState.get_meta_progression().loot_pity)
	(%Magnets as DungeonMagnets).play_area = _horde.play_area
	_loot.run_modifiers = run_modifiers
	_relic_behaviors = DungeonRelicBehaviors.create(
		run_modifiers,
		(%Firewave as Node).get_parent(),
		_fireball,
		_behaviors,
		_hud,
		func() -> float: return _compute_spell_stats().damage_per_hit
	)
	_level_ups = DungeonLevelUps.create(
		_content, _run, _level_up_overlay, _rng, is_debug_build, _set_paused, _apply_chosen_option
	)
	_level_ups.offered.connect(func(_choices: Array) -> void: _refresh_ability_list())
	_level_ups.offered.connect(level_up_offered.emit)
	_level_ups.resumed.connect(run_resumed.emit)
	_level_ups.attach_waypoints(%WaypointOverlay as WaypointOverlay)
	_goblin = DungeonTreasureGoblin.create(
		_content,
		_dungeon,
		_tier,
		_run,
		_horde,
		_enemy_scaling,
		boss_hook,
		_loot.get_pity(),
		_numbers,
		_rng.seed
	)
	_goblin.apply_run_modifiers(run_modifiers)
	_loot_dev_tools = DungeonLootDevTools.create(
		_dev_panel.get_loot_section(),
		_loot,
		_goblin,
		_player,
		_content,
		_dungeon,
		_tier,
		_run.get_leveling().get_upgrades()
	)
	_run_end = DungeonRunEnd.create(_loot, _goblin, _result_screen, _content, _config)
	_enemies.setup(_config)
	player_hp_changed.connect(_hud.show_hp)
	_refresh_stats()
	_blink = DungeonBlink.create(
		_config.blink, _player, _vitals, _config.world_size, _behaviors.actives
	)
	_blink.play_area = _horde.play_area
	_fireball.play_area = _horde.play_area
	_ability_list.set_trailing(%BlinkBar as AbilityBar)
	GameState.stats_changed.connect(_refresh_stats)
	_player_health_bar.setup(player_combat_config.health_bar)
	_set_debug_visible(is_debug_build and _config.debug_show_hitboxes)
	_connect_screens()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	fit_camera_to(get_viewport().get_visible_rect().size)
	_update_player_view()
	_hud.visible = false
	if opened_as_restart:
		start_run()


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
	elif event.is_action_pressed(&"blink"):
		get_viewport().set_input_as_handled()
		_try_blink()
	elif event.is_action_pressed(&"debug_toggle"):
		get_viewport().set_input_as_handled()
		toggle_debug()
	elif is_debug_build and event.is_action_pressed(&"dev_upgrade_panel"):
		get_viewport().set_input_as_handled()
		_dev_panel.visible = not _dev_panel.visible


## Ein Frame mit dem Delta der Engine in Sekunden (die testbare Stelle).
func run_frame(raw_delta_s: float) -> void:
	var max_frame_delta_ms := GameState.game_content.game_config.max_frame_delta_ms
	var delta_ms := FrameDelta.cap_ms(raw_delta_s * 1000.0, max_frame_delta_ms)
	match _run.get_phase():
		DungeonRun.Phase.READY, DungeonRun.Phase.ENDED:
			return
		DungeonRun.Phase.RUNNING:
			_run_running_frame(delta_ms * _level_ups.advance_waypoint(delta_ms))
		DungeonRun.Phase.DYING:
			_run_dying_frame(delta_ms)
	if _run.get_phase() == DungeonRun.Phase.ENDED:
		_finish()


## Beginnt den Lauf (`startRun` der Referenz): Das HUD kommt, die Dev-Start-EXP (nur im
## Debug-Build) zählt. Nur einmal.
func start_run() -> void:
	if not _run.start():
		return
	_run.damage_meter = DamageMeterTally.from_config(damage_meter_config)
	_vitals.damage_meter = _run.damage_meter
	var form_element := _run.get_leveling().get_upgrades().build.get_form_element()
	_unlocked.use_form_element(form_element, _run.damage_meter)
	_damage_meter_panel.bind(
		_run.damage_meter, func() -> float: return _run.get_elapsed_seconds() * 1000.0
	)
	_hud.visible = true
	_hud.show_tier(_dungeon.display_name, _tier)
	_hud.show_hp(_vitals.hp, _vitals.max_hp)
	_hud.show_run(_run, _horde.get_alive_count())
	_refresh_ability_list()
	run_started.emit()
	gain_xp(_content.dev_config.get_starting_xp(is_debug_build))
	for start_option in StartUpgrades.pick(
		_run_modifiers.start_upgrades,
		_run.get_leveling().get_upgrades(),
		_content.abilities,
		_content.upgrade_pool
	):
		_apply_chosen_option(start_option)
	if _run_modifiers.start_level_ups > 0:
		_run.get_leveling().add_start_level_ups(_run_modifiers.start_level_ups)
		_hud.show_run(_run, _horde.get_alive_count())
		_level_ups.offer_next()


## EXP gutschreiben (EXP-Orbs, Dev-Start-EXP): Jedes erreichte Level bekommt seine Auswahl. Das HUD
## zeigt das neue Level sofort, auch wenn danach kein Frame mehr kommt (das Level-up pausiert).
func gain_xp(amount: int) -> void:
	if amount <= 0:
		return
	_run.get_leveling().gain_xp(amount)
	_hud.show_run(_run, _horde.get_alive_count())
	_level_ups.offer_next()


## Die Wahl eines Upgrades beim Level-up (`chooseUpgrade`, `DungeonLevelUps.choose`).
func choose_upgrade(option_id: String) -> void:
	_level_ups.choose(option_id)


## Wendet eine gewählte Option an: Stufe merken, Sofortwirkung (Heilung, EXP), Werte und
## Fähigkeiten neu rechnen, die Leiste der Fähigkeiten nachziehen (`DungeonLevelUps` ruft es).
func _apply_chosen_option(chosen_option: AbilityUpgradeOption) -> void:
	var leveling := _run.get_leveling()
	leveling.choose_upgrade(chosen_option)
	var stack := leveling.get_upgrades().get_stacks(chosen_option.id)
	var instant := InstantUpgradeEffects.apply(
		chosen_option.get_effect_for_stack(stack), _vitals, leveling
	)
	if instant.healed > 0.0:
		_numbers.show_number(_player_number_position(), instant.healed, DamageNumberKind.Kind.HEAL)
	_refresh_stats()
	_unlocked.sync(_run_bonuses.unlocked_abilities)
	DungeonMeterCards.record_choice(_run, chosen_option, stack, _unlocked)
	_refresh_ability_list()


## Dev-Panel: Geisterbrand auslösen (die Heilungsreduktion des ersten Magiers der Inhalte).
func _dev_afflict_ghostfire() -> void:
	var debuff := _content.find_first_on_hit_debuff()
	if debuff != null:
		_afflict(debuff)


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


## Passt die ganze Welt in eine Fläche dieser Größe ein (Kamera-Verfolgung nur auf der Karte).
func fit_camera_to(view_size: Vector2) -> void:
	_arena.fit_camera_to(view_size)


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


## Blink (Action `blink`, Leertaste; `DungeonBlink`): nur, solange gespielt wird.
func _try_blink() -> void:
	if _is_playing():
		if _blink.try_blink(_read_movement_input(), _ability_character_stats.cooldown_reduction):
			_caster.on_blink()


## Ist diese Fähigkeit in diesem Lauf freigeschaltet? Der Feuerball ist es immer.
func is_ability_unlocked(ability_id: DungeonAbility.Id) -> bool:
	return _unlocked.is_unlocked(ability_id)


func get_enemy_views() -> DungeonEnemies:
	return _enemies


func get_loot() -> DungeonRunLoot:
	return _loot


## Die Upgrades, die gerade zur Wahl stehen (leer, wenn kein Level-up wartet).
func get_offered_choices() -> Array[AbilityUpgradeOption]:
	return _level_ups.get_offered()


## Die Endwerte (Regel 9): Ändern sie sich, gelten die neuen ab dem nächsten Frame; ein höheres
## maximales Leben heilt nicht, ein niedrigeres begrenzt das Leben.
func _refresh_stats() -> void:
	var final_stats := DungeonStatCalc.compute_dungeon_stats(
		GameState.get_final_stats(), GameState.game_content, _dungeon, _tier
	)
	_modifiers.apply_to_player(final_stats)
	_run_bonuses = AbilityEffectTally.from_effects(
		_run.get_leveling().get_upgrades().get_chosen_effects()
	)
	_ability_character_stats = AbilityCharacterStats.from_final_stats(
		final_stats, GameState.game_content.character_config
	)
	_ability_character_stats = _ability_character_stats.with_run_bonuses(_run_bonuses)
	_move_speed = _ability_character_stats.move_speed
	_hp_regen = _ability_character_stats.hp_regen * _caster.get_regen_heal_factor()
	run_stats_changed.emit(_ability_character_stats, _run_bonuses)
	var max_hp := maxf(
		1.0,
		final_stats.max_hp.total * _run_modifiers.max_hp_mult * _run_bonuses.get_max_life_factor()
	)
	if _vitals == null:
		_vitals = PlayerVitals.create(max_hp, player_combat_config.barrier, _character_rules)
		_vitals.debuffs.max_reduction = _run_modifiers.max_healing_reduction
		_hit_applier.attach_player(_vitals)
	_vitals.set_maximums(max_hp, final_stats.barrier.total)
	_vitals.healing_factor = _run_bonuses.healing_factor
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	var start_id := _run.get_leveling().get_upgrades().build.get_start_ability_id()
	_hit_applier.element_effects.configure(
		_run_bonuses.card_element_rules, DungeonAbility.get_source_id(start_id)
	)
	_hit_applier.card_effects.configure_from(
		_applicable_effects, _run.get_leveling().get_upgrades().build, _ability_character_stats
	)
	_refresh_ability_list()


## Darf gespielt (und pausiert) werden? Nur im laufenden Lauf, solange die Figur lebt und kein
## Level-up auf seine Wahl wartet.
func _is_playing() -> bool:
	return _run.is_running() and _vitals.is_alive() and not _level_ups.is_waiting()


func _on_cancel_pressed() -> void:
	match _run.get_phase():
		DungeonRun.Phase.READY, DungeonRun.Phase.ENDED:
			exit_requested.emit()
		DungeonRun.Phase.RUNNING:
			pause()
		# Stirbt die Figur (DYING), kommt das Ergebnis nach der Wartezeit; Esc greift nicht vor.


## Die Bildschirme melden Wünsche, die Welt führt sie aus (Call down, signal up).
func _connect_screens() -> void:
	_endless_offer.continue_requested.connect(_on_endless_continue_requested)
	_endless_offer.finish_requested.connect(_on_endless_finish_requested)
	_level_up_overlay.upgrade_chosen.connect(choose_upgrade)
	_result_screen.retry_requested.connect(restart_requested.emit)
	_result_screen.next_tier_requested.connect(_on_next_tier_requested)
	_result_screen.back_requested.connect(exit_requested.emit)
	_result_screen.talents_requested.connect(
		feature_requested.emit.bind(FeatureFlags.Feature.TALENTS)
	)
	_result_screen.passive_tree_requested.connect(
		feature_requested.emit.bind(FeatureFlags.Feature.PASSIVE_TREE)
	)
	_pause_menu.resume_requested.connect(resume)
	_pause_menu.forfeit_requested.connect(forfeit)
	_pause_menu.show_rules_button(_content.info_ui.pause_rules_button_text)
	_pause_menu.rules_requested.connect(_show_rules)
	(%Firestorm as FirestormView).shake_requested.connect(_camera.shake)
	(%MeteorShower as MeteorShowerView).shake_requested.connect(_camera.shake)
	_behaviors.actives.shake_requested.connect(_camera.shake)
	_dev_panel.setup(_content, _horde, is_debug_build, _caster)
	_dev_panel.attach_level_ups(_level_ups)
	_dev_panel.give_requested.connect(_level_ups.give_dev)
	_dev_panel.level_up_requested.connect(
		func() -> void: gain_xp(_run.get_leveling().get_xp_threshold())
	)
	_dev_panel.only_legendary_toggled.connect(
		func(is_enabled: bool) -> void: _level_ups.only_legendary = is_enabled
	)
	_dev_panel.ghostfire_requested.connect(_dev_afflict_ghostfire)
	_dev_panel.magnet_spawn_requested.connect((%Magnets as DungeonMagnets).spawn_now)
	_dev_panel.magnet_pull_requested.connect((%Magnets as DungeonMagnets).pull_now)


func _run_running_frame(delta_ms: float) -> void:
	_run.advance_time(delta_ms)
	_update_wave()
	_update_overtime()
	_update_boss()
	_player.advance_in(delta_ms, _read_movement_input(), _move_speed, _horde.play_area.rect)
	_update_life(delta_ms)
	PhoenixRevive.advance_recharge(_run_bonuses, _run.get_leveling().get_upgrades(), delta_ms)
	_blink.ability.tick(delta_ms)
	_show_debuff()
	_behaviors.advance_views(delta_ms)
	_lifesteal_budget.refill(delta_ms, _vitals.max_hp, _content.lifesteal_rules)
	_spawner.spawn_enemies(_run.get_elapsed_seconds(), delta_ms)
	if _goblin.advance(_player.position, _endless.is_continued()):
		_hud.show_banner(_content.treasure_goblin.banner_text)
	# Letzter Funke (Kunstwerk) und Zeitsand (Relikt) verlangsamen die Gegner.
	var world_ms := delta_ms * _relic_behaviors.get_world_time_scale(_run.get_elapsed_seconds())
	var step := _horde.update(world_ms, _player.get_hitbox(), _config, _rng)
	_hit_applier.element_effects.advance(world_ms)
	_damage_player(step.damage_to_player * _unlocked.player_damage_taken_factor)
	for debuff in step.debuffs:
		_afflict(debuff)
	_apply_hits(step.burn_hits)
	_run.record_deaths(step.deaths)
	_spawner.spawn_splits(step.deaths, _run.get_elapsed_seconds())
	_drop_loot(step)
	_behaviors.on_deaths(step.deaths)
	_unlocked.note_horde_step(step)
	_apply_hits(
		_relic_behaviors.on_deaths(step.deaths, _horde.get_targets(), _run.get_elapsed_seconds())
	)
	if _run.is_running():
		# Zielwahl und Flug des Start-Zaubers sehen dieselbe Liste (`AbilityController.update`);
		# die übrigen Fähigkeiten eine neue ohne die, die er eben getötet hat.
		var targets := _horde.get_targets()
		_caster.cast(delta_ms, targets, _ability_character_stats, _vitals, is_debug_build)
		_apply_hits(_caster.advance(delta_ms, targets, _config.world_size, true))
		_advance_unlocked_abilities(delta_ms, _horde.get_targets())
		_advance_sparks(delta_ms, _collect_loot(delta_ms))
		_check_end()
	_update_views()


## Prüft die Endbedingung. Ist die Stufe geschafft, fragt der Lauf zuerst, ob es endlos weitergeht
## (`EndlessContinuation`); im Endlos-Modus gilt nur noch der Tod.
func _check_end() -> void:
	if _endless.is_continued():
		return
	var alive_count := _horde.get_alive_count()
	var is_met := _dungeon.end_condition.is_met(
		_run.get_elapsed_seconds(), alive_count, boss_hook.is_killed()
	)
	if _endless.should_offer(is_met):
		_set_paused(true)
		_endless_offer.open()
		return
	_run.check_end(alive_count, boss_hook.is_killed())


func _on_endless_continue_requested() -> void:
	_endless.accept(_run.get_elapsed_seconds())
	_enemy_scaling.start_overtime(_endless.get_started_at_sec())
	_spawner.set_overtime(_enemy_scaling.get_overtime())
	_is_overtime_announced = false
	_endless_offer.close()
	_set_paused(false)


func _on_endless_finish_requested() -> void:
	_endless.decline()
	_endless_offer.close()
	_set_paused(false)


## Die Figur ist tot (`updateDeathSequence`): Sie spielt ihren Tod; Gegner und Feuerbälle laufen
## weiter, treffen die Figur nicht mehr (ihr Schaden zählt nicht), Kills zählen weiter.
func _run_dying_frame(delta_ms: float) -> void:
	_player.advance_in(delta_ms, Vector2.ZERO, _move_speed, _horde.play_area.rect)
	if not _player.config.death_freezes_world:
		var step := _horde.update(delta_ms, _player.get_hitbox(), _config, _rng)
		_run.record_deaths(step.deaths)
		_apply_hits(step.burn_hits)
		_apply_hits(_caster.advance(delta_ms, _horde.get_targets(), _config.world_size, false))
	_run.advance_death(delta_ms)
	_update_views()


## Jeder Tote ist zu hören und lässt seine Beute fallen (`DungeonRunLoot`); der Schatz-Goblin zählt
## mit (`DungeonTreasureGoblin`).
func _drop_loot(step: HordeStep) -> void:
	for death in step.deaths:
		DungeonAudioCues.play_death(death)
	_loot.drop_from(step, _rng)
	_goblin.on_step(step)


## Sammelt ein (`DungeonRunLoot.collect`) und schreibt die EXP gut (vielleicht ein Level-up). Gibt
## zurück, wie viele Orbs eingesammelt wurden.
func _collect_loot(delta_ms: float) -> int:
	var radius_factor := 1.0 + _run_bonuses.pickup_radius_bonus_percent / 100.0
	gain_xp(
		_loot.collect(delta_ms, _run.get_elapsed_seconds(), _player.position, radius_factor, _run)
	)
	return _caster.on_loot_collected(_loot.get_exp_orbs().get_last_collected_count(), _run, _loot)


## "Funkenseelen": Jeder eingesammelte Orb schießt Funken auf die nächsten Gegner; ihre Treffer
## wirken wie die des Feuerballs.
func _advance_sparks(delta_ms: float, collected_orbs: int) -> void:
	_apply_hits(
		_behaviors.advance_sparks(
			delta_ms,
			collected_orbs,
			_player.position,
			_horde.get_targets(),
			_compute_spell_stats(),
			_run_bonuses,
			_rng
		)
	)
	if _behaviors.heal_by_ember_heart(_vitals, _numbers, _player_number_position()):
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)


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


func _update_life(delta_ms: float) -> void:
	var hp_before := _vitals.hp
	_vitals.tick(delta_ms)
	_vitals.regenerate(_hp_regen, delta_ms, _config.hp_regen_enabled)
	if _vitals.hp != hp_before:
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)


## Schaden an der Figur (`applyDamageToPlayer`) mit Schadenszahl; bei 0 Leben beginnt der Tod,
## auch wenn verteilter Schaden (Kaltes Blut) sie in diesem Bild schon vorher getötet hat.
func _damage_player(amount: float) -> void:
	if amount > 0.0 and not _vitals.is_invulnerable() and not _behaviors.absorb_hit():
		_vitals.take_damage(amount)
		_behaviors.on_player_damaged(_vitals.hp / _vitals.max_hp)
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
		_numbers.show_number(_player_number_position(), amount, DamageNumberKind.Kind.PLAYER_HIT)
	if not _vitals.is_alive() and not _revive_with_phoenix_ash() and _run.report_death():
		_player.play_death()
		_fireball.end_steady_hand()


## Eine Heilungsreduktion trifft die Figur (Treffer des Strahls); unverwundbar ist sie davor sicher.
## Beim ersten Treffer eines Laufs erscheint ein kurzer Hinweis über der Figur.
func _afflict(debuff: HealingReductionDef) -> void:
	if _vitals.is_invulnerable():
		return
	if _vitals.debuffs.apply(debuff):
		_numbers.show_hint(_player_number_position(), debuff.describe_hint())
	_show_debuff()


## HUD, Farbton der Figur und Rand der Lebensleiste folgen der stärksten aktiven Reduktion.
func _show_debuff() -> void:
	var strongest := _vitals.debuffs.get_strongest()
	_hud.show_debuff(strongest)
	_player.set_figure_tint(strongest.def.tint_color if strongest != null else Color.WHITE)


## Phönixasche fängt den ersten Tod ab. Gibt zurück, ob die Figur wiederbelebt wurde.
func _revive_with_phoenix_ash() -> bool:
	var revive := _behaviors.revive_with_phoenix_ash(
		_run_bonuses,
		_run.get_leveling().get_upgrades(),
		_vitals,
		_player.position,
		_compute_spell_stats().damage_per_hit
	)
	if revive == null:
		return false
	_apply_hits(revive.create_hits(_player.position, _horde.get_targets()))
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_show_debuff()
	return true


## Die Werte des Start-Zaubers (`DungeonSpellcaster.compute_stats`).
func _compute_spell_stats() -> EffectiveAbilityStats:
	return _caster.compute_stats(_ability_character_stats)


## Die freigeschalteten Fähigkeiten laufen lassen; ihre Treffer wirken wie die des Feuerballs.
func _advance_unlocked_abilities(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	_apply_hits(_unlocked.advance(delta_ms, enemies, _make_ability_frame()))
	_caster.throw_fusions(_unlocked)
	_apply_hits(_relic_behaviors.advance(delta_ms, _unlocked, enemies))
	for enemy_id in _unlocked.pulls:
		var pulled_enemy := _horde.get_enemy(int(enemy_id))
		if pulled_enemy != null:
			pulled_enemy.position += _unlocked.pulls[enemy_id]


## Was die freigeschalteten Fähigkeiten in diesem Bild von der Welt brauchen.
func _make_ability_frame() -> AbilityFrame:
	return AbilityFrame.create(
		_ability_character_stats,
		_applicable_effects,
		_run_bonuses,
		_player.position,
		_config.world_size,
		_rng,
		_horde.play_area.get_origin()
	)


## Die gewählten Upgrade-Effekte, die für diese Fähigkeit gelten, und der Bonus der Relikte.
func _applicable_effects(ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]:
	var build := _run.get_leveling().get_upgrades().build
	var effects := AbilityStats.select_applicable_upgrade_effects(
		ability_id,
		_run.get_leveling().get_chosen_upgrade_ids(),
		_content.abilities.upgrades,
		build.get_tags(ability_id),
		GameState.get_passive_effects_for(ability_id, build.get_tags(ability_id))
	)
	var waypoints := _run.get_leveling().get_upgrades().waypoints
	effects.append_array(waypoints.get_effects_for(ability_id, build.get_tags(ability_id)))
	effects = build.keep_fitting(effects)
	if _relic_damage.has(ability_id):
		effects.append(_relic_damage[ability_id])
	return effects


## Treffer: erst Kunstwerk-Effekte, dann Schaden und Zahlen (`DungeonHitApplier`) mit dem Bild der
## ausgelösten Reaktionen (Splittertod, Thermoschock), dann Lebensraub.
func _apply_hits(hits: Array[AbilityHit]) -> void:
	if hits.is_empty():
		return
	_behaviors.apply_offense(
		hits, _caster.spell.get_cooldown(), _unlocked, _ability_character_stats
	)
	var lifesteal_heal := _hit_applier.apply(
		hits, _player.position, _ability_character_stats, _unlocked, _run
	)
	_enemies.show_card_reactions(_hit_applier.element_effects.take_bursts())
	if _hit_applier.heal_by_lifesteal(lifesteal_heal, _vitals, _player_number_position()):
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)


func _player_number_position() -> Vector2:
	return _player.position - Vector2(0.0, damage_number_config.player_number_offset_y_px)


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
		restart_tier if opened_as_restart else 0,
		GameState.save_data.boss_records if GameState.save_data != null else {}
	)
	if opened_as_restart:
		_chosen_modifier_ids = restart_modifier_ids
		restart_dungeon_id = ""
		restart_tier = 0
		restart_modifier_ids = PackedStringArray()
	_select(selection.dungeon, selection.tier)


## Stellt den Lauf auf diesen Dungeon und diese Stufe ein (nur solange er bereit ist): Lauf,
## Wellenplan, Gegnerwerte und Director beginnen von vorn.
func _select(dungeon: DungeonDef, tier: int) -> void:
	_dungeon = dungeon
	_tier = tier
	_run = DungeonRun.create(_config, _dungeon, _player.config.death_result_delay_ms)
	_modifiers = ActiveModifiers.create(
		_content.find_active_modifiers(_dungeon, tier, _chosen_modifier_ids)
	)
	_run.get_leveling().get_upgrades().configure(
		_content.abilities.upgrades,
		_content.abilities.get_ability_tags(),
		GameState.get_start_ability_id(),
		GameState.get_converted_element(),
		_content.abilities.get_ability_stat_keys()
	)
	_run.get_leveling().get_upgrades().apply_run_modifiers(_run_modifiers)
	_enemy_scaling = RunEnemyScaling.create(
		_content.create_resolver(), _dungeon, _content.enemies, tier, _modifiers
	)
	_enemy_scaling.hp_mult = _run_modifiers.enemy_hp_mult
	_current_wave = _run.get_wave_number()
	_is_overtime_announced = false
	boss_hook = BossHook.create(_dungeon.boss)
	_endless = EndlessContinuation.create(_dungeon)
	_spawner = RunSpawner.create(
		_horde, _rng, _elite_rng, _content, _dungeon, tier, _enemy_scaling, _modifiers, boss_hook
	)
	_spawner.apply_spawn_rate_mult(_run_modifiers.spawn_rate_mult)
	_horde.play_area = _arena.prepare(_dungeon, _player.position, _rng.seed)
	if _vitals != null:
		_refresh_stats()


func _get_consumables() -> ConsumableCatalog:
	return GameState.game_content.consumables if GameState.game_content else ConsumableCatalog.new()


func _get_progress() -> Dictionary[String, DungeonProgressEntry]:
	if GameState.save_data == null:
		return {}
	return GameState.save_data.dungeon_progress


## Das Pausenmenü zeigt die Regeln dieses Dungeons und dieser Stufe als angepinnte Box.
func _show_rules() -> void:
	var rules := DungeonInfoSource.build(_dungeon, _tier).for_rules_window()
	(%InfoPopup as DungeonInfoPopup).show_info(rules)


func _on_next_tier_requested() -> void:
	restart_dungeon_id = _dungeon.id
	restart_tier = _tier + 1
	restart_modifier_ids = _chosen_modifier_ids
	restart_requested.emit()


## Der Lauf ist zu Ende: Das Ergebnis gibt `take_result` genau einmal heraus, es wird gebucht, das
## HUD geht, der Ergebnis-Bildschirm kommt. Gebucht wird erst jetzt, nie während des Laufs; ein
## Fehlschlag wird mit Code geloggt, nie mit Spielstandinhalten.
func _finish() -> void:
	var result := _run_end.finish(_run, _dungeon, _tier, _endless, _chosen_modifier_ids)
	if result == null:
		return
	_hud.visible = false
	_refresh_ability_list()
	run_finished.emit(result)


func _update_views() -> void:
	_arena.follow(_player.position)
	_enemies.depth_origin_y = _arena.get_depth_origin_y()
	_update_player_view()
	var bar := %BlinkBar as AbilityBar
	bar.show_cooldown(AbilityBarSlotDef.Ability.BLINK, _blink.ability.cooldown)
	bar.show_bound_spell(_caster.trigger_state)
	_hud.show_run(_run, _horde.get_alive_count())
	_hud.show_chests(_loot.get_chest_log().collected.size())
	_refresh_ability_list()
	_enemies.sync(_horde)
	_loot.sync_views(_player.position)
	if _dev_panel.visible:
		var upgrade_state := _run.get_leveling().get_upgrades()
		_dev_panel.show_state(upgrade_state.pity_counter, _lifesteal_budget.get_budget())


## Die Fähigkeiten-Leiste unten: zeigt, was die freigeschalteten Fähigkeiten gerade können (Stats
## mit Charakterwerten und gewählten Upgrades) und wie weit ihre Abklingzeit ist. Sichtbar nur im
## laufenden Lauf ohne wartende Level-up-Wahl (das Overlay deckt sie sonst); die Pause lässt sie
## stehen, damit man über die Fähigkeiten fahren kann.
func _refresh_ability_list() -> void:
	_ability_list.visible = _run.is_running() and not _level_ups.is_waiting()
	_upgrade_bar.visible = _ability_list.visible
	if not _ability_list.visible:
		return
	_ability_list.show_abilities(_build_ability_infos())
	_upgrade_bar.show_run_upgrades(_run.get_leveling().get_upgrades(), _content.abilities)


## Die freigeschalteten Fähigkeiten in der Reihenfolge der Freischaltung, jede mit ihren aktuellen
## Zahlen (dieselben Stats wie im Kampf, Regel 9).
func _build_ability_infos() -> Array[AbilityInfo]:
	var spell_info := _caster.spell.build_info(_compute_spell_stats())
	var rank := _run.get_leveling().get_upgrades().evolutions.get_spell_rank()
	var infos: Array[AbilityInfo] = [spell_info.with_spell_rank(rank, _content.upgrade_pool)]
	infos.append_array(_unlocked.build_infos(_make_ability_frame()))
	return infos


## Tiefe der Figur auf derselben Skala wie die Gegner (Fuß-y); Leiste, Barriere und Hülle folgen.
func _update_player_view() -> void:
	_player.z_index = _arena.get_z_index(_player.get_foot_y())
	_player_health_bar.follow(_player, _vitals)
	var is_flickering_out := _vitals.is_flickering_out(
		player_combat_config.invulnerability_flicker_period_ms
	)
	_player.set_figure_alpha(
		player_combat_config.invulnerability_flicker_alpha if is_flickering_out else 1.0
	)


func _set_debug_visible(should_show: bool) -> void:
	_player.set_debug_visible(should_show)
	_enemies.set_debug_visible(should_show)
	_fireball.set_debug_visible(should_show)


## Eine Szene, die nach „Wiederholen“ schon aus dem Baum ist, aber noch nicht freigegeben, hört das
## Signal noch (es kommt auch, wenn `WorldTextOversampling` die Schrift-Auflösung ändert).
func _on_viewport_size_changed() -> void:
	if not is_inside_tree():
		return
	fit_camera_to(get_viewport().get_visible_rect().size)
