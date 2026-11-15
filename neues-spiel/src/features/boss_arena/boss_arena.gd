class_name BossArena
extends FullscreenFeature
## Die Boss-Arena (`BossArenaScreen.tsx` und `BossGame.ts` in TheIdle), Phase 7d: Boden, Spielfigur,
## Bildeinpassung, die Angriffe der Spielfigur, der Warlock und der Kampfablauf. Die Arena rechnet
## in den festen Einheiten der `ArenaConfig` (1800 x 1013); eine `Camera2D` passt sie ins Fenster
## ein (Beschluss 12, Ersatz für `computeArenaViewport`), was nicht 16:9 passt, füllt die Randfarbe
## der Config.  Der Kampfablauf (`BossEncounter`, Phase 7d): Die Arena beginnt den Kampf beim Öffnen
## (bereit, läuft). Hat der Boss 0 Leben, ist es der Sieg, hat die Spielfigur 0 Leben, die
## Niederlage; entschieden wird am Ende des Frames, ein Sieg im selben Frame schlägt eine Niederlage
## (wie `finish("victory")` der Referenz). Mit der Entscheidung ist der Kampf vorbei: keine Eingabe,
## kein Schuss, kein Blink, kein Schaden mehr, das Fadenkreuz gibt den Mauszeiger zurück. Die Figur
## spielt ihren Tod (`death`), Boss und Feuerbälle laufen weiter (außer `death_freezes_world`),
## treffen aber nicht mehr und heilen nicht; nach der Wartezeit (Tod der Figur:
## `death_result_delay_ms` der `WizardSpriteConfig`, Sieg: `BossEncounterConfig`) ist das Ergebnis
## erreicht, und die Welt steht still (nur Feuerbälle in der Luft fliegen aus).  Sie ist ein
## Echtzeit-Lauf: `run_frame` liest die Eingabe (`Input.get_vector` auf den Actions `move_*`,
## `Input.is_action_pressed` auf `fire`, `get_global_mouse_position()` als Zielpunkt), deckelt das
## Delta auf `max_frame_delta_ms` der `GameConfig` (Beschluss 24) und lässt die Figur einen Schritt
## gehen. Alle Zahlen der Fähigkeiten kommen aus den Endwerten (Regel 9): Tempo aus `move_speed`,
## Schaden aus `attack_damage`, Krit aus `crit_chance` und `crit_damage`, Abklingzeit aus
## `cooldown_reduction`; die Arena liest sie neu, wenn `GameState.stats_changed` kommt, statt Werte
## festzuhalten.  Der Feuerball: `fire` gehalten ist Dauerfeuer in Richtung der Mausposition. Der
## Befehl startet die Abklingzeit und die Cast-Animation; die Figur gibt den Feuerball an der
## Stabspitze frei, er fliegt von dort gerade auf den Zielpunkt (`Aim`). Die Waffe
## (`FireballWeapon`) meldet Treffer und Fehlschüsse; die Arena zählt den verursachten Schaden
## (`get_damage_dealt`) und zeigt die Schadenszahl. Das Fadenkreuz (`AimCursor`) ersetzt den
## Mauszeiger.  Blink (`BlinkAbility`): Die Action `blink` (Leertaste) springt in die gehaltene
## Bewegungsrichtung um die Sprungweite der `BlinkConfig`, begrenzt auf die Arena, startet die
## Abklingzeit (aus `cooldown_reduction`, derselben Quelle wie beim Feuerball) und macht die Figur
## kurz unverwundbar; während der Unverwundbarkeit flackert sie. Ohne gehaltene Richtung geschieht
## nichts.  Das Leben der Spielfigur (`PlayerVitals`): voll mit `max_hp`, geheilt von `hp_regen`
## (Leben pro Sekunde, auch im Boss-Kampf, Schalter in der `PlayerCombatConfig`) und `lifesteal`
## (Anteil des verursachten Schadens, vor dem Überlauf, also die Zahl von `get_damage_dealt`). Alles
## aus den Endwerten (Regel 9). Schaden bekommt die Figur von den Angriffen des Warlock (Arkankugel,
## Feuerwand, Strahlenkreuz: ohne Prüfung auf Unverwundbarkeit, wie in der Referenz) und vom Kontakt
## (`ContactDamage`: Berührung des Kreises, 10 Schaden, danach 1 s unverwundbar). Eine Leiste
## (`EntityHealthBar`) über der Figur zeigt das Leben. Bei 0 Leben ist der Kampf verloren (siehe
## oben).  Der Boss (`BossCharacter`, `boss_scene`; der Warlock oder der Deathknight) steht in der
## Mitte der Arena. Er bekommt das gedeckelte Delta, die Hitbox der Figur und die Größe der Arena
## und gibt den Schaden an der Figur zurück; seine Ziele (`get_targets`, Standard: sein Kreis) sind
## die Ziele des Feuerballs, der das erste auf seinem Weg trifft: Ein Treffer senkt das Leben des
## Ziels um den Schaden aus den Endwerten (Regel 9), ein Fehlschuss heilt den Boss, wenn er das tut
## (beim Warlock um 2 %), bei 0 Leben meldet die Arena `boss_defeated`. Er kann die Figur in einem
## Kreis halten (Blink nicht), mehrere Kontaktkreise haben und ihre Heilung bremsen; vor `begin`
## bekommt er ihr Profil (`PlayerCombatProfile`). Ohne `boss_scene` gibt es keinen
## Boss. Die Arena kennt nur die Schnittstelle `BossCharacter`; ein neuer Boss ist eine neue Szene
## und eine geerbte Arena-Szene, keine Änderung hier.  Im Debug-Build steht in einer Arena ohne Boss
## ein Übungsziel (`PracticeTarget`), an dem sich die Angriffe prüfen lassen, dazu oben links eine
## Anzeige (`PracticeReadout`) mit Leben, Treffern, Krit, letztem Schaden und den Abklingzeiten; mit
## Boss und im Release-Build gibt es beides nicht. Esc (Action `ui_cancel`) pausiert den laufenden
## Kampf (`get_tree().paused`) und öffnet das Pausenmenü (`PauseMenu`, derselbe Baustein wie im
## Dungeon): "Weiterspielen" (oder wieder Esc) setzt fort, "Aufgeben" beendet den Kampf als
## Niederlage (`forfeit()` der Referenz, mit Tod, Ergebnis und Buchung). Außerhalb des laufenden
## Kampfes (Nachlauf, Ergebnis-Bildschirm) meldet Esc `exit_requested`. Das Overlay mit Hitbox,
## Körpermitte, Mündungspunkt und den Trefferkreisen der Feuerbälle schaltet `debug_toggle` um, nur
## im Debug-Build.  Unten zeigt die Fähigkeitenleiste (`AbilityBar`) jede Fähigkeit mit Symbol,
## Taste und Abklingzeit: Feuerball (Linksklick) und Blink (Leertaste); Rechtsklick und 1, 2, 3 sind
## frei und für spätere Fähigkeiten vorbereitet. Sie verschwindet mit der Entscheidung. Einen
## Hinweistext mit den Tasten gibt es nicht mehr: Die Leiste nennt sie.

## Das Leben der Spielfigur hat sich geändert (Regeneration, Lebensraub, neue Ausrüstung): der neue
## Stand und das Maximum (`onPlayerHpChange` in BossGame.ts). Eine Lebensleiste hört darauf.
signal player_hp_changed(hp: float, max_hp: float)
## Der Boss hat 0 Leben (einmal je Kampf). Den Sieg entscheidet der Kampfablauf am Ende des Frames
## (`get_encounter`).
signal boss_defeated

## Die Nummer des Übungsziels in der Zielliste (es ist das einzige Ziel einer Arena ohne Boss).
const PRACTICE_TARGET_ID: int = 0
## Die Debug-Tasten des Warlock (Actions der InputMap) und was sie auslösen.
const WARLOCK_DEBUG_ACTIONS: Dictionary[StringName, WarlockBoss.DebugTrigger] = {
	&"debug_warlock_orb": WarlockBoss.DebugTrigger.ORB,
	&"debug_warlock_wall": WarlockBoss.DebugTrigger.WALL,
	&"debug_warlock_beams": WarlockBoss.DebugTrigger.BEAMS,
	&"debug_warlock_enrage": WarlockBoss.DebugTrigger.ENRAGE,
}

## Die Stufe des nächsten Kampfs (PRD Balancing-Leiter 7); die Boss-Auswahl setzt sie, bevor sie
## die Arena öffnet. Sie bleibt für "Nochmal" stehen. Außerhalb der Stufen des Bosses gilt die
## nächste gültige.
static var selected_tier: int = 1

## Größe, Farben und Startposition der Arena.
@export var arena_config: ArenaConfig
## Die Zahlen des Spielers im Kampf, die nicht aus den Charakterwerten kommen (Regeneration an oder
## aus, Flackern der Unverwundbarkeit, Kontaktschaden).
@export var player_combat_config: PlayerCombatConfig
## Sprungweite, Basis-Abklingzeit und Unverwundbarkeit von Blink.
@export var blink_config: BlinkConfig
## Die Szene einer Schadenszahl.
@export var damage_number_scene: PackedScene
## Die Szene des Übungsziels (nur im Debug-Build).
@export var practice_target_scene: PackedScene
## Die Szene der Anzeige des Übungsziels (nur im Debug-Build).
@export var practice_readout_scene: PackedScene
## Die Szene des Boss (ein `BossCharacter`: Warlock, Deathknight). Leer (`null`): kein Boss, dann
## gilt im Debug-Build das Übungsziel. Eine Arena je Boss ist eine geerbte Szene dieser mit anderem
## Boss und anderem Kampf.
@export var boss_scene: PackedScene
## Gegen wen der Kampf läuft und wie lange der Ergebnis-Bildschirm nach dem Sieg wartet. Die
## Wartezeit nach dem Tod der Figur steht in der `WizardSpriteConfig`.
@export var encounter_config: BossEncounterConfig
## Die Texte des Ergebnis-Bildschirms und der Beute-Auswahl.
@export var encounter_ui_config: BossEncounterUiConfig

## Ist das ein Debug-Build? Bestimmt, ob es das Übungsziel gibt. Ein Test setzt es vor dem
## Einhängen, um den Release-Build nachzustellen.
var is_debug_build: bool = OS.is_debug_build()

## Debug-Taste „Spieler unverwundbar“ (nur im Debug-Build gegen den Seelenhirten): Die Figur nimmt
## keinen Schaden.
var player_debug_invulnerable: bool = false

## Ersetzt die Spielzahlen des Boss (leer: die der Boss-Szene). Ein Test setzt sie vor dem
## Einhängen.
var boss_gameplay_config: WarlockGameplayConfig = null
## Die Zufallsquelle des Boss (leer: seine eigene, aus dem Zufall gesät). Ein Test setzt einen mit
## festem Seed vor dem Einhängen.
var boss_rng: RandomNumberGenerator = null
## Die Zufallsquelle der Beute nach einem Sieg (leer: aus dem Zufall gesät). Ein Test setzt einen
## mit festem Seed vor dem Einhängen.
var boss_loot_rng: RandomNumberGenerator = null

## Der Ablauf dieses Kampfes (entsteht in `_ready`): bereit, läuft, Sieg oder Niederlage, Ergebnis.
var _encounter: BossEncounter = null

## Das Tempo der Figur in Einheiten pro Sekunde, aus den Endwerten.
var _move_speed: float = 0.0
## Schaden, Krit und Abklingzeit des Feuerballs, aus den Endwerten.
var _fireball_stats: FireballCombatStats = null
## Die Abklingzeit-Verringerung aus den Endwerten, für Blink (der Feuerball hat sie in
## `_fireball_stats`).
var _cooldown_reduction: float = 0.0
## Blink mit seiner Abklingzeit (entsteht in `_ready` aus der `BlinkConfig`).
var _blink: BlinkAbility = null
## Heilung der Spielfigur: Leben pro Sekunde und Anteil des verursachten Schadens (Endwerte).
var _hp_regen: float = 0.0
var _lifesteal: float = 0.0
## Das Leben der Spielfigur in diesem Lauf (entsteht in `_refresh_stats`).
var _vitals: PlayerVitals = null
## Die Schutz-Effekte der Kunstwerke (Funkenschild, Phönixfeder); stehen zu Kampfbeginn fest.
var _defense: ArtworkDefense = ArtworkDefense.new()
## Die Schadens-Effekte der Kunstwerke (Krit-Glut, Schmelzpunkt); stehen ebenfalls fest.
var _offense: ArtworkOffense = ArtworkOffense.new()
## Die Kunstwerke der Schmiede mit eigener Wirkung (Glutorbit, Rachefeuer, Glühen des Hitzestaus).
var _actives: ArtworkActives = null
## Die Summe des verursachten Schadens dieses Laufs, vor dem Überlauf.
var _damage_dealt: float = 0.0
var _boss: BossCharacter = null
## Die Stufe dieses Kampfs und was sie ändert (ohne Stufen des Bosses: 1, neutral).
var _tier: int = 1
var _tier_modifiers: BossTierModifiers = BossTierModifiers.neutral()
var _practice_target: PracticeTarget = null
var _practice_readout: PracticeReadout = null
## Zählt die Ansagen; nur die zuletzt gezeigte blendet ihr Timer aus.
var _announcement_serial: int = 0

@onready var _camera: DungeonCamera = %Camera
@onready var _player: PlayerCharacter = %Player
@onready var _player_health_bar: EntityHealthBar = %PlayerHealthBar
@onready var _weapon: FireballWeapon = %Fireballs
@onready var _aim_cursor: AimCursor = %AimCursor
@onready var _damage_numbers: Node2D = %DamageNumbers
@onready var _floor: ColorRect = %Floor
@onready var _letterbox_fill: ColorRect = %LetterboxFill
@onready var _result_screen: BossResultScreen = %ResultScreen
@onready var _ability_bar: AbilityBar = %AbilityBar
@onready var _artwork_effect_bar: ArtworkEffectBar = %ArtworkEffectBar
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _announcement: Label = %Announcement


func _ready() -> void:
	_floor.position = Vector2.ZERO
	_floor.size = arena_config.get_size()
	_floor.color = arena_config.background_color
	_letterbox_fill.color = arena_config.letterbox_color
	_camera.position = arena_config.get_size() / 2.0
	_player.place_at(arena_config.get_player_start_position())
	# Die Endwerte zuerst: Der Boss bekommt vor `begin` das Profil der Spielfigur.
	_refresh_stats()
	_install_boss()
	BossArenaChecks.run(
		_boss, blink_config.distance, _player.get_hitbox().radius, build_player_baseline()
	)
	apply_debug_availability()
	_blink = BlinkAbility.create(blink_config)
	GameState.stats_changed.connect(_refresh_stats)
	_weapon.hit_registered.connect(_on_fireball_hit)
	_weapon.effect_hit_registered.connect(_on_effect_hit)
	_weapon.fireball_missed.connect(_on_fireball_missed)
	_player_health_bar.setup(player_combat_config.boss_fight_health_bar)
	_update_player_health_bar()
	_install_practice_target()
	_encounter = BossEncounter.create(
		encounter_config.victory_result_delay_ms, _player.config.death_result_delay_ms
	)
	_encounter.start()
	if boss_loot_rng == null:
		boss_loot_rng = RandomNumberGenerator.new()
		boss_loot_rng.randomize()
	_update_ability_bar()
	# Die Effekte stehen zu Kampfbeginn fest (PRD Crafting-Qualität 5.1).
	var artwork_effects := GameState.get_active_artwork_effects()
	_defense = ArtworkDefense.create(artwork_effects)
	_offense = ArtworkOffense.create(artwork_effects)
	_actives = ArtworkActives.create(artwork_effects, _offense)
	_damage_numbers.get_parent().add_child(_actives)
	_actives.get_parent().move_child(_actives, _damage_numbers.get_index())
	_actives.shake_requested.connect(_camera.shake)
	_actives.mirror_shot_requested.connect(_weapon.launch_echo)
	_artwork_effect_bar.show_effects(artwork_effects)
	_show_defense()
	_result_screen.retry_requested.connect(restart_requested.emit)
	_result_screen.back_requested.connect(exit_requested.emit)
	_result_screen.talents_requested.connect(
		feature_requested.emit.bind(FeatureFlags.Feature.TALENTS)
	)
	_result_screen.milestones_requested.connect(milestones_requested.emit)
	_pause_menu.resume_requested.connect(resume)
	_pause_menu.forfeit_requested.connect(forfeit)
	_offer_boss_rules()
	_install_warlock_debug_buttons()
	_install_soul_shepherd_debug_controls()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	fit_camera_to(get_viewport().get_visible_rect().size)


func _process(delta: float) -> void:
	run_frame(delta)


## Dass die Arena aus dem Baum geht (Aufgeben, Zurück, Neustart), hebt die Pause auf: Sie gehört dem
## Baum, nicht der Arena, und würde sonst das Spiel danach anhalten.
func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false


## Esc pausiert den laufenden Kampf, sonst schließt es; `debug_toggle` schaltet das Overlay um (nur
## im Debug-Build). Während der Pause erreicht die Arena keine Eingabe, das Menü fängt Esc selbst.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		# Zuerst als erledigt markieren: Wer schließt, nimmt die Arena aus dem Baum, danach gibt es
		# keinen Viewport mehr.
		get_viewport().set_input_as_handled()
		if _is_fighting():
			pause()
			return
		exit_requested.emit()
	elif event.is_action_pressed(&"blink"):
		get_viewport().set_input_as_handled()
		try_blink()
	elif event.is_action_pressed(&"debug_toggle"):
		get_viewport().set_input_as_handled()
		toggle_debug()
	else:
		_handle_warlock_debug_input(event)


## Die Debug-Tasten des Warlock (7 Kugel, 8 Feuerwand, 9 Strahlenkreuz, 0 Wut): Sie lösen im
## Debug-Build den jeweiligen Angriff aus.
func _handle_warlock_debug_input(event: InputEvent) -> void:
	for action in WARLOCK_DEBUG_ACTIONS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			trigger_warlock_debug(WARLOCK_DEBUG_ACTIONS[action])
			return


## Im Debug-Build gegen den Warlock: Knöpfe unten rechts für Kugel, Wand, Kreuz und Wut.
func _install_warlock_debug_buttons() -> void:
	if not is_debug_build or not _boss is WarlockBoss:
		return
	var buttons := WarlockDebugButtons.new()
	buttons.trigger_requested.connect(trigger_warlock_debug)
	$HudLayer.add_child(buttons)


## Löst einen Angriff oder die Wut des Warlock aus (nur im Debug-Build, nur im laufenden Kampf gegen
## den Warlock). Im Release-Build tut es nichts (Regel 10).
func trigger_warlock_debug(
	trigger: WarlockBoss.DebugTrigger, is_debug: bool = is_debug_build
) -> void:
	if not is_debug or not _boss is WarlockBoss or not _is_fighting():
		return
	(_boss as WarlockBoss).trigger_debug(trigger)


## Im Debug-Build gegen den Seelenhirten: Tasten und Knöpfe für seine Mechaniken und „Spieler
## unverwundbar“.
func _install_soul_shepherd_debug_controls() -> void:
	if not is_debug_build or not _boss is SoulShepherdBoss:
		return
	var controls := SoulShepherdDebugControls.new()
	controls.trigger_requested.connect(trigger_soul_shepherd_debug)
	controls.invulnerability_toggle_requested.connect(
		func() -> void: player_debug_invulnerable = not player_debug_invulnerable
	)
	$HudLayer.add_child(controls)


## Löst eine Mechanik des Seelenhirten aus (nur im Debug-Build und im laufenden Kampf gegen ihn).
func trigger_soul_shepherd_debug(
	trigger: SoulShepherdBoss.DebugTrigger, is_debug: bool = is_debug_build
) -> void:
	if not is_debug or not _boss is SoulShepherdBoss or not _is_fighting():
		return
	(_boss as SoulShepherdBoss).trigger_debug(trigger)


## Ein Frame mit der Mausposition der Arena als Zielpunkt: Die Kamera rechnet das Fenster in
## Arena-Einheiten zurück. `raw_delta_s` ist das Delta der Engine in Sekunden.
func run_frame(raw_delta_s: float) -> void:
	run_frame_with_aim(raw_delta_s, get_global_mouse_position())


## Ein Frame mit diesem Zielpunkt (Arena-Einheiten). Läuft der Kampf: Eingabe lesen, Delta deckeln,
## die Figur einen Schritt gehen lassen, die Feuerbälle fliegen lassen, bei gehaltener Action `fire`
## feuern. Die Reihenfolge ist die der Referenz (`BossGame.update`): erst bewegen und fliegen, dann
## feuern, so fliegt ein neuer Feuerball erst im nächsten Frame. Ist er entschieden, läuft der
## Nachlauf (`_run_aftermath_frame`), beim Ergebnis steht die Welt still.
func run_frame_with_aim(raw_delta_s: float, aim_point: Vector2) -> void:
	var max_frame_delta_ms := GameState.game_content.game_config.max_frame_delta_ms
	var delta_ms := FrameDelta.cap_ms(raw_delta_s * 1000.0, max_frame_delta_ms)
	match _encounter.get_phase():
		BossEncounter.Phase.RUNNING:
			_run_fight_frame(delta_ms, aim_point)
		BossEncounter.Phase.VICTORY, BossEncounter.Phase.DEFEAT:
			_run_aftermath_frame(delta_ms)
		BossEncounter.Phase.RESULT:
			_weapon.advance(delta_ms, arena_config.get_size(), [])


## Blink (Action `blink`): Springt in die gehaltene Bewegungsrichtung (`BossGame.tryBlink`: dieselbe
## Achse wie die Bewegung, damit Blink nie eine eigene Eingabe braucht). Ohne gehaltene Richtung
## oder während der Abklingzeit geschieht nichts, ebenso nach der Entscheidung des Kampfes (die
## Referenz sperrt `tryBlink` mit `ended` und der Niederlage). Der Sprung setzt die Figur direkt
## (nicht `place_at`): Die Figur zählt im nächsten Frame als laufend, weil sie sich schnell bewegt
## hat.
func try_blink() -> void:
	if not _is_fighting():
		return
	var walkable_rect := ArenaGeometry.get_walkable_rect(
		_player.get_hitbox().radius, arena_config.get_size()
	)
	var direction := PlayerMovement.normalize_movement_vector(_read_movement_input())
	var jump := _blink.use(_player.position, direction, walkable_rect, _cooldown_reduction)
	if jump == null:
		return
	AudioService.play(SoundEvent.Id.BLINK)
	_actives.on_blink(_player.position, jump.target_position)
	_player.position = jump.target_position
	# Ein Blink während der Kontakt-Unverwundbarkeit verkürzt sie nicht (`grant_invulnerability`
	# nimmt das Längere).
	_vitals.grant_invulnerability(jump.invulnerability_ms)


## Hat der Boss ein Regeln-Fenster (Regel 12: Warlock, Seelenhirte), bietet das Pausenmenü einen
## Knopf an, der es öffnet. Gegen andere Bosse gibt es ihn nicht.
func _offer_boss_rules() -> void:
	if _boss == null or _boss.build_rules_info() == null:
		return
	_pause_menu.show_rules_button(encounter_ui_config.rules_button_text)
	_pause_menu.rules_requested.connect(_show_boss_rules)


## Das Regeln-Fenster des Boss, beim Öffnen frisch gebaut.
func _show_boss_rules() -> void:
	(%InfoPopup as DungeonInfoPopup).show_info(_boss.build_rules_info())


## Pausiert den laufenden Kampf und zeigt das Menü. Sonst geschieht nichts.
func pause() -> void:
	if not _is_fighting():
		return
	get_tree().paused = true
	_aim_cursor.set_paused(true)
	_pause_menu.open()


## Setzt den Kampf nach der Pause fort.
func resume() -> void:
	if not is_paused():
		return
	get_tree().paused = false
	_pause_menu.close()
	_aim_cursor.set_paused(false)


## Aufgeben (`forfeit()` der Referenz): Der Kampf endet als Niederlage, mit Tod der Figur, Ergebnis
## und Buchung wie bei 0 Leben. Nur während der Pause.
func forfeit() -> void:
	if not is_paused():
		return
	resume()
	if not _encounter.report_defeat():
		return
	_vitals.take_damage(_vitals.hp)
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_finish_fight_as_defeat()


## Ist die Arena pausiert (das Menü offen)?
func is_paused() -> bool:
	return _pause_menu.visible


## Passt die Arena in eine Fläche dieser Größe ein: Die Kamera sitzt in der Mitte der Arena, ihr
## Zoom ist der größte, bei dem noch die ganze Arena zu sehen ist.
func fit_camera_to(view_size: Vector2) -> void:
	_camera.zoom = Vector2.ONE * ArenaGeometry.compute_fit_zoom(view_size, arena_config.get_size())


## Schaltet das Debug-Overlay um (Hitbox, Körpermitte und Mündungspunkt der Figur, Trefferkreise der
## Feuerbälle, alle Hitboxen des Boss). Im Release-Build tut es nichts (Regel 10).
func toggle_debug(is_debug: bool = is_debug_build) -> void:
	if not is_debug:
		return
	_set_debug_visible(not _player.is_debug_visible())


## Im Release-Build ist das Overlay aus, auch wenn die Config es einschaltet.
func apply_debug_availability(is_debug: bool = is_debug_build) -> void:
	if not is_debug:
		_set_debug_visible(false)


## Die Summe des verursachten Schadens dieses Laufs, vor dem Überlauf (dieselbe Zahl wie
## `account_stats.total_damage_dealt`, wenn der Kampf-Lauf sie bucht, und die Zahl, aus der der
## Lebensraub rechnet).
func get_damage_dealt() -> float:
	return _damage_dealt


## Der Boss (`null`, wenn die Arena keine `boss_scene` hat).
func get_boss() -> BossCharacter:
	return _boss


## Das Übungsziel (nur im Debug-Build ohne Boss, sonst `null`).
func get_practice_target() -> PracticeTarget:
	return _practice_target


## Die Anzeige des Übungsziels (nur im Debug-Build, sonst `null`).
func get_practice_readout() -> PracticeReadout:
	return _practice_readout


## Das Leben der Spielfigur in diesem Lauf.
func get_player_vitals() -> PlayerVitals:
	return _vitals


## Blink mit seiner Abklingzeit (die Anzeige liest sie).
func get_blink() -> BlinkAbility:
	return _blink


## Der Ablauf dieses Kampfes (bereit, läuft, Sieg oder Niederlage, Ergebnis).
func get_encounter() -> BossEncounter:
	return _encounter


## Alle Zahlen stehen in den Endwerten (Regel 9): Ausrüstung im aktiven Raster zählt. Ändern sie
## sich bei offener Arena (`stats_changed`), gelten die neuen ab dem nächsten Frame; ein höheres
## maximales Leben heilt nicht, ein niedrigeres begrenzt das Leben darauf.
func _refresh_stats() -> void:
	var final_stats := GameState.get_final_stats()
	_move_speed = final_stats.move_speed.total
	_fireball_stats = FireballCombatStats.from_final_stats(final_stats)
	_cooldown_reduction = final_stats.cooldown_reduction.total
	_hp_regen = final_stats.hp_regen.total
	_lifesteal = final_stats.lifesteal.total
	if _vitals == null:
		_vitals = PlayerVitals.create(final_stats.max_hp.total)
		return
	var max_hp_before := _vitals.max_hp
	_vitals.set_max_hp(final_stats.max_hp.total)
	# Ändert sich das Leben dabei (ein niedrigeres Maximum begrenzt es), hat sich auch das Maximum
	# geändert; ein höheres Maximum allein ändert das Leben nicht, die Leiste braucht es trotzdem.
	if _vitals.max_hp != max_hp_before:
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)


## Die Bewegungsrichtung der Actions `move_*` (die Eingabe der Figur, auch die Richtung von Blink).
func _read_movement_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Darf die Figur handeln (feuern, blinken)? Nur im laufenden Kampf und solange sie lebt: Mit dem
## Tod, noch im selben Frame, sperrt die Referenz `tryFireAtAim` (`beginDefeat`).
func _is_fighting() -> bool:
	return _encounter.get_phase() == BossEncounter.Phase.RUNNING and _vitals.is_alive()


## Ein Frame des laufenden Kampfes; am Ende steht fest, ob er entschieden ist.
func _run_fight_frame(delta_ms: float, aim_point: Vector2) -> void:
	_encounter.advance_fight_time(delta_ms)
	_move_player(delta_ms)
	_blink.tick(delta_ms)
	_update_life(delta_ms)
	_advance_artwork(delta_ms)
	_advance_boss(delta_ms)
	_weapon.advance(delta_ms, arena_config.get_size(), _get_targets())
	if Input.is_action_pressed(&"fire") and _is_fighting():
		_try_fire_at(aim_point)
	_update_player_health_bar()
	_update_aim_cursor(aim_point)
	_update_ability_bar()
	_update_practice_readout()
	_decide_encounter()


## Die Figur geht einen Schritt. Schränkt der Boss ihre Bewegung ein (Knochengefängnis) und stand
## sie vor dem Schritt im Kreis, bleibt ihre Hitbox darin. Wer draußen ist (hinausgeblinkt), wird
## nicht zurückgeholt: Blink ist nicht eingeschränkt.
func _move_player(delta_ms: float) -> void:
	var position_before := _player.get_hitbox().center
	_player.advance(delta_ms, _read_movement_input(), _move_speed, arena_config.get_size())
	if _boss == null:
		return
	var constraint := _boss.get_player_constraint()
	if constraint == null or not constraint.contains(position_before):
		return
	var hitbox := _player.get_hitbox()
	_player.position += constraint.clamp_center(hitbox) - hitbox.center


## Ist der Kampf zu Ende? Hat der Boss 0 Leben, ist es der Sieg (er schlägt eine Niederlage im
## selben Frame), hat die Figur 0 Leben, die Niederlage. Die Entscheidung beendet den Kampf: Das
## Fadenkreuz gibt den Mauszeiger zurück, die Figur flackert nicht mehr (und stirbt bei der
## Niederlage).
func _decide_encounter() -> void:
	var is_boss_defeated := _boss != null and _boss.is_defeated()
	if is_boss_defeated:
		_encounter.report_victory()
		_end_fight()
	elif not _vitals.is_alive():
		_encounter.report_defeat()
		_finish_fight_as_defeat()


## Die Niederlage ist gemeldet: Die Figur stirbt, der Kampf endet.
func _finish_fight_as_defeat() -> void:
	_player.play_death()
	_end_fight()


## Mit der Entscheidung endet die Eingabe: Der Mauszeiger kommt zurück, die Fähigkeitenleiste geht.
func _end_fight() -> void:
	_aim_cursor.release()
	_player.set_figure_alpha(1.0)
	_ability_bar.visible = false
	_artwork_effect_bar.visible = false


## Ein Frame nach der Entscheidung (`updateDefeatSequence`): Die Figur steht (Eingabe gesperrt),
## Boss und Feuerbälle laufen weiter, außer die Config friert die Welt beim Tod ein; Schaden und
## Treffer zählen nicht mehr. Läuft die Wartezeit ab, ist das Ergebnis erreicht.
func _run_aftermath_frame(delta_ms: float) -> void:
	var is_world_frozen := (
		_encounter.get_ending() == BossEncounter.Ending.DEFEAT
		and _player.config.death_freezes_world
	)
	_player.advance(delta_ms, Vector2.ZERO, _move_speed, arena_config.get_size())
	if not is_world_frozen:
		if _boss != null:
			# Sein Schaden an der Figur gilt nicht mehr.
			_boss.advance(
				delta_ms * _tier_modifiers.speed_multiplier,
				_player.get_hitbox(),
				arena_config.get_size()
			)
		_weapon.advance(delta_ms, arena_config.get_size(), [])
	_update_player_health_bar()
	if _encounter.advance(delta_ms):
		_enter_result()


## Das Ergebnis ist erreicht (genau einmal): Es wird gebucht (`BossRunBooking`) und der Bildschirm
## gezeigt. Gebucht wird erst jetzt, nie während des Kampfes: Ein Absturz mitten im Kampf lässt den
## Spielstand, wie er vor dem Kampf war. Nach einem Sieg zieht die Arena das Angebot der Beute und
## gibt es dem Bildschirm.
func _enter_result() -> void:
	var is_victory := _encounter.get_ending() == BossEncounter.Ending.VICTORY
	var reports := BossRunBooking.book(
		encounter_config.boss_id,
		is_victory,
		_damage_dealt,
		_encounter.get_fight_time_ms(),
		_boss.get_kill_count() if _boss != null else 0,
		_tier
	)
	_result_screen.show_mastery(reports.mastery)
	_result_screen.show_milestones(reports.milestones)
	if is_victory:
		_result_screen.show_victory(encounter_config.boss_id, _roll_loot_offer())
	else:
		_result_screen.show_defeat()


## Das Angebot der Beute nach dem Sieg (`rollBossLootOffer`); `null`, wenn der Boss keine Beute hat.
func _roll_loot_offer() -> BossLootOffer:
	var loot_table := GameState.game_content.get_boss_loot_table(encounter_config.boss_id)
	if loot_table == null:
		return null
	var tier_def := encounter_config.tiers.get_tier(_tier) if encounter_config.tiers else null
	if tier_def == null:
		return BossLootOffer.roll(loot_table, boss_loot_rng)
	return BossLootOffer.roll(
		loot_table, boss_loot_rng, tier_def.extra_offered_items, tier_def.loot_quality
	)


## Zeit vergeht für das Leben: Die Unverwundbarkeit läuft ab, `hp_regen` heilt, und die Figur
## flackert, solange sie unverwundbar ist (jeder zweite Abschnitt abgeblendet).
func _update_life(delta_ms: float) -> void:
	var hp_before := _vitals.hp
	var charges_before := _defense.get_charges()
	_defense.tick(delta_ms)
	_offense.tick(delta_ms)
	if _defense.get_charges() != charges_before:
		_show_defense()
	_vitals.tick(delta_ms)
	_vitals.regenerate(
		_hp_regen * _get_healing_multiplier(),
		delta_ms,
		player_combat_config.hp_regen_enabled_in_boss_fight
	)
	if _vitals.hp != hp_before:
		player_hp_changed.emit(_vitals.hp, _vitals.max_hp)

	var is_flickering_out := _vitals.is_flickering_out(
		player_combat_config.invulnerability_flicker_period_ms
	)
	_player.set_figure_alpha(
		player_combat_config.invulnerability_flicker_alpha if is_flickering_out else 1.0
	)


## Der Schussbefehl: Die Abklingzeit startet sofort, die Cast-Animation gibt den Feuerball frei.
## Der Zielpunkt gilt wie beim Klick, die Stabspitze wie beim Abschuss.
func _try_fire_at(aim_point: Vector2) -> void:
	if not _weapon.can_throw():
		return
	_weapon.start_cooldown(_fireball_stats.cooldown_reduction)
	_player.play_cast(aim_point.x - _player.position.x, func() -> void: _launch_fireball(aim_point))


## Der Feuerball startet an der Stabspitze und fliegt von dort GERADE auf den Zielpunkt (nicht
## parallel zur Linie Körpermitte-Ziel). Sitzt die Figur in einem Käfig (Bewegungsgrenze des
## Boss), startet er höchstens auf dessen Rand: Ihre Feuerbälle treffen die Käfigwand.
func _launch_fireball(aim_point: Vector2) -> void:
	var muzzle := _player.get_muzzle_position()
	var direction_rad := Aim.launch_angle_rad(_player.position, muzzle, aim_point)
	var constraint := _boss.get_player_constraint() if _boss != null else null
	if constraint != null and constraint.contains(_player.get_hitbox().center):
		muzzle = constraint.clamp_point(muzzle)
	_weapon.launch(muzzle, direction_rad, _fireball_stats)
	_actives.on_fireball_launched(aim_point, _fireball_stats)


## Fadenkreuz auf den Zielpunkt, höchstens am Rand der Arena (die Linie beginnt trotzdem an der
## echten Figur); weiß, wenn der Feuerball bereit ist.
func _update_aim_cursor(aim_point: Vector2) -> void:
	var crosshair_position := aim_point.clamp(Vector2.ZERO, arena_config.get_size())
	_aim_cursor.show_aim(_player.position, crosshair_position, _weapon.can_throw())


## Die Abklingzeiten von Feuerball und Blink auf ihren Plätzen der Fähigkeitenleiste.
func _update_ability_bar() -> void:
	_ability_bar.show_cooldown(AbilityBarSlotDef.Ability.FIREBALL, _weapon.get_cooldown())
	_ability_bar.show_cooldown(AbilityBarSlotDef.Ability.BLINK, _blink.cooldown)


## Die Ziele des Feuerballs: die des Boss (ein besiegter oder ausgeblendeter Boss hat keine), ohne
## Boss das Übungsziel, sonst keines.
func _get_targets() -> Array[CombatTarget]:
	if _boss != null:
		return _boss.get_targets()
	if _practice_target == null:
		return []
	return [
		CombatTarget.create(
			PRACTICE_TARGET_ID, _practice_target.get_hitbox(), CombatTarget.Kind.BOSS
		)
	]


## Der Faktor des Boss auf Regeneration und Lebensraub der Figur; ohne Boss voll.
func _get_healing_multiplier() -> float:
	if _boss == null:
		return 1.0
	return _boss.get_player_healing_multiplier() * _tier_modifiers.player_healing_multiplier


## Das Übungsziel steht zwischen Boden und Spielfigur, die Anzeige liegt in einer eigenen Ebene
## darüber; beides nur im Debug-Build.
func _install_practice_target() -> void:
	if not is_debug_build or _boss != null:
		return
	_practice_target = practice_target_scene.instantiate() as PracticeTarget
	var world := _floor.get_parent()
	world.add_child(_practice_target)
	world.move_child(_practice_target, _floor.get_index() + 1)
	_practice_readout = practice_readout_scene.instantiate() as PracticeReadout
	add_child(_practice_readout)
	_update_practice_readout()


## Die Zeilen der Anzeige frisch aus dem Stand dieses Frames: Ziel, Spielfigur und die beiden
## Abklingzeiten mit der Verringerung aus den Endwerten (Regel 9).
func _update_practice_readout() -> void:
	if _practice_readout == null:
		return
	var fireball_duration_ms := Cooldown.calculate_cooldown_ms(
		_weapon.fireball_config.base_cooldown_s, _fireball_stats.cooldown_reduction
	)
	var blink_duration_ms := Cooldown.calculate_cooldown_ms(
		blink_config.base_cooldown_s, _cooldown_reduction
	)
	var lines := PracticeReport.build_lines(
		_practice_target.state,
		_vitals,
		_weapon.get_cooldown(),
		fireball_duration_ms,
		_blink.cooldown,
		blink_duration_ms
	)
	_practice_readout.show_report(lines)


## Ein Treffer: Der verursachte Schaden zählt voll (auch der Überlauf), das Ziel nimmt den Wurf, die
## Schadenszahl erscheint an der Einschlagstelle.
func _on_fireball_hit(hit_position: Vector2, damage_roll: DamageRoll, target_id: int) -> void:
	_on_effect_hit(hit_position, damage_roll, 1.0, target_id)


## Ein Treffer des Feuerballs oder eines Kunstwerk-Effekts (zweiter Feuerball, Explosion des
## Glutkerns) auf das Ziel `target_id`: Schaden, Lebensraub (mal `lifesteal_factor`) und
## Schadenszahl.
func _on_effect_hit(
	hit_position: Vector2, damage_roll: DamageRoll, lifesteal_factor: float, target_id: int
) -> void:
	if _boss != null:
		var deflection := _boss.deflect_hit(target_id, hit_position)
		if deflection != "":
			_show_deflection(hit_position, deflection)
			return
	damage_roll = _apply_offense(damage_roll, target_id)
	# Was beim Ziel ankommt (erschöpft mehr, im Strahlenkreuz weniger): zählt als Schaden, für den
	# Lebensraub und steht in der Zahl. Der Boss wendet den Faktor beim Treffer selbst an.
	var taken_multiplier := _boss.get_damage_taken_multiplier(target_id) if _boss != null else 1.0
	var dealt_roll := DamageRoll.create(damage_roll.damage * taken_multiplier, damage_roll.is_crit)
	_damage_dealt += dealt_roll.damage
	_heal_by_lifesteal(dealt_roll.damage, lifesteal_factor)
	if _boss != null:
		_boss.take_damage_on(target_id, damage_roll.damage)
		AudioService.play(SoundEvent.Id.BOSS_HIT)
	elif _practice_target != null:
		_practice_target.take_hit(damage_roll)
	var number := damage_number_scene.instantiate() as DamageNumber
	number.show_hit(hit_position, dealt_roll)
	_damage_numbers.add_child(number)


## Ein abgewehrter Treffer: der Text des Bosses (z. B. „Immun“) an der Einschlagstelle, kein
## Schaden.
func _show_deflection(hit_position: Vector2, text: String) -> void:
	var number := damage_number_scene.instantiate() as DamageNumber
	number.show_text(hit_position, text, DamageNumberKind.Kind.HINT)
	_damage_numbers.add_child(number)


## Kunstwerk-Effekte auf einen Treffer: Im Letzten Funken ist er kritisch, Schmelzpunkt erhöht den
## Schaden auf das Ziel (je Treffer ein Stapel, je Ziel gezählt), Krit-Glut verkürzt nach einem
## Krit die Abklingzeiten von Feuerball und Blink.
func _apply_offense(damage_roll: DamageRoll, target_id: int) -> DamageRoll:
	if not _offense.has_any():
		return damage_roll
	damage_roll = _offense.force_crit(damage_roll, _fireball_stats.crit_damage)
	var amount := _offense.amplify(str(target_id), damage_roll.damage, damage_roll.is_crit)
	var reduction_ms := _offense.consume_cooldown_reduction_ms()
	if reduction_ms > 0.0:
		_weapon.get_cooldown().shorten(reduction_ms)
		_blink.cooldown.shorten(reduction_ms)
	return DamageRoll.create(amount, damage_roll.is_crit)


## Lebensraub: Der verursachte Schaden mal `lifesteal` heilt, vor dem Überlauf, nicht über das
## maximale Leben.
func _heal_by_lifesteal(damage_dealt: float, lifesteal_factor: float = 1.0) -> void:
	var hp_before := _vitals.hp
	_vitals.apply_lifesteal(damage_dealt, _lifesteal * lifesteal_factor * _get_healing_multiplier())
	if _vitals.hp == hp_before:
		return
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_show_heal_number(_vitals.hp - hp_before)


## Die grüne Heilzahl (wie im Dungeon) über der Spielfigur: knapp über der Lebensleiste.
func _show_heal_number(healed_amount: float) -> void:
	var number := damage_number_scene.instantiate() as DamageNumber
	var heal_font_size_px := number.config.get_style(DamageNumberKind.Kind.HEAL).font_size_px
	var offset_y_px := player_combat_config.boss_fight_health_bar.offset_y + heal_font_size_px / 2.0
	number.show_number(
		_player.position - Vector2(0.0, offset_y_px), healed_amount, DamageNumberKind.Kind.HEAL
	)
	_damage_numbers.add_child(number)


func _on_fireball_missed(_impact_position: Vector2) -> void:
	# Nach der Entscheidung heilt ein Fehlschuss nicht mehr (die Referenz wendet `missCount` in der
	# Todesphase nicht an).
	if _encounter.get_phase() != BossEncounter.Phase.RUNNING:
		return
	if _boss != null:
		if _boss.heals_on_player_miss():
			_boss.heal_on_player_miss(1)
	elif _practice_target != null:
		_practice_target.register_miss()


func _on_viewport_size_changed() -> void:
	fit_camera_to(get_viewport().get_visible_rect().size)


## Die Figur ohne Ausrüstung in dieser Arena: Grundwerte der `CharacterConfig`, Abklingzeit des
## Feuerballs, Sprungweite von Blink, Radius der Figur und Größe der Arena.
func build_player_baseline() -> PlayerBaseline:
	return PlayerBaseline.from_configs(
		GameState.game_content.character_config,
		_weapon.fireball_config.base_cooldown_s,
		blink_config.distance,
		_player.get_hitbox().radius,
		arena_config.get_size()
	)


## Der Boss steht zwischen Boden und Spielfigur, in der Mitte der Arena. Sein Generator ist der
## der Arena, wenn sie einen hat (ein Test); ein Boss, der besiegt wird, meldet es nach oben.
func _install_boss() -> void:
	if boss_scene == null:
		return
	_boss = boss_scene.instantiate() as BossCharacter
	if boss_gameplay_config != null and _boss is WarlockBoss:
		(_boss as WarlockBoss).gameplay_config = boss_gameplay_config
	var world := _floor.get_parent()
	world.add_child(_boss)
	world.move_child(_boss, _floor.get_index() + 1)
	if boss_rng != null:
		_boss.rng = boss_rng
	_apply_tier()
	_boss.set_player_profile(_build_player_profile())
	_boss.begin(arena_config.get_boss_start_position())
	_boss.defeated.connect(_on_boss_defeated)
	AudioService.play(SoundEvent.Id.BOSS_APPEAR)
	_boss.shake_requested.connect(_camera.shake)
	_boss.announced.connect(_show_announcement)
	if _boss is WarlockBoss:
		(_boss as WarlockBoss).enraged.connect(_camera.shake)


## Die Stufe des Kampfs: gewählt, auf die Stufen des Bosses begrenzt; ihre Werte bekommt der Boss.
func _apply_tier() -> void:
	var tiers := encounter_config.tiers
	var content := GameState.game_content
	if tiers == null or content == null:
		return
	_tier = clampi(selected_tier, 1, tiers.get_tier_count())
	_tier_modifiers = BossTierCalc.compute_modifiers(tiers, _tier, content.boss_affixes)
	_boss.tier_modifiers = _tier_modifiers


## Eine Ansage des Boss oben in der Mitte, `announcement_duration_ms` lang; eine neue ersetzt die
## alte (wie der Hinweis im Dungeon).
func _show_announcement(text: String) -> void:
	_announcement.text = text
	_announcement.visible = true
	_announcement_serial += 1
	var shown_serial := _announcement_serial
	var duration_s := encounter_ui_config.announcement_duration_ms / 1000.0
	await get_tree().create_timer(duration_s, false).timeout
	if shown_serial == _announcement_serial:
		_announcement.visible = false


## Das Profil der Spielfigur beim Kampfstart (PRD Seelenhirte, Abschnitt 4): Schaden pro Sekunde und
## Leben aus den Endwerten (Regel 9), verglichen mit den Grundwerten der `CharacterConfig`. Es steht
## für den ganzen Kampf fest, auch wenn sich die Endwerte danach ändern.
func _build_player_profile() -> PlayerCombatProfile:
	return PlayerCombatProfile.from_stats(
		GameState.get_final_stats(),
		GameState.game_content.character_config,
		_weapon.fireball_config.base_cooldown_s
	)


## Ein Frame des Boss (`BossGame.update`): Er bewegt sich und greift an, der Schaden seiner Angriffe
## geht auf die Figur (ohne Prüfung auf Unverwundbarkeit), danach prüft die Arena den Kontakt.
func _advance_boss(delta_ms: float) -> void:
	if _boss == null:
		return
	# Im Letzten Funken laufen Boss und Geschosse langsamer, die Figur nicht.
	var boss_scale := _tier_modifiers.speed_multiplier * _offense.get_world_time_scale()
	var damage_to_player := _boss.advance(
		delta_ms * boss_scale, _player.get_hitbox(), arena_config.get_size()
	)
	_damage_player(damage_to_player)
	_apply_contact_damage()


## Kontaktschaden (`updateContactDamage`): Berührt einer der Kontaktkreise des Boss
## (`get_contact_hitboxes`; ein besiegter Boss hat keine) die verwundbare Figur, bekommt sie
## `contact_damage` und ist `contact_invulnerability_s` lang unverwundbar. Höchstens einmal je
## Frame.
func _apply_contact_damage() -> void:
	for contact_hitbox in _boss.get_contact_hitboxes():
		var is_hit := ContactDamage.is_hit(
			contact_hitbox, _player.get_hitbox(), _vitals.is_invulnerable()
		)
		if not is_hit:
			continue
		_vitals.grant_invulnerability(player_combat_config.contact_invulnerability_s * 1000.0)
		_damage_player(player_combat_config.contact_damage)
		return


## Schaden an der Figur (`applyDamageToPlayer`): Das Funkenschild nimmt den Treffer auf, wenn es
## kann. Sonst sinkt das Leben höchstens bis 0, die Leiste hört auf das Signal. Fällt es auf 0,
## fängt die Phönixfeder den Tod ab; sonst entscheidet am Ende des Frames `_decide_encounter`.
func _damage_player(boss_damage: float) -> void:
	if boss_damage <= 0.0 or player_debug_invulnerable:
		return
	var amount := (
		boss_damage
		* _tier_modifiers.get_damage_multiplier_at(_encounter.get_fight_time_ms() / 1000.0)
	)
	if _defense.absorb_hit():
		_show_defense()
		return
	_vitals.take_damage(amount)
	if _actives != null:
		_actives.on_player_damaged(_vitals.hp / _vitals.max_hp)
	AudioService.play(SoundEvent.Id.PLAYER_HURT)
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_revive_with_feather()


## Glutorbit und Rachefeuer (PRD Schmiede-Kunstwerke): ihre Treffer wie Effekt-Treffer.
func _advance_artwork(delta_ms: float) -> void:
	if _actives == null:
		return
	var targets := ArtworkActives.to_candidates(_get_targets())
	for hit in _actives.advance(delta_ms, _player.position, targets, _fireball_stats.damage):
		var hit_roll := DamageRoll.create(hit.amount, false)
		var hit_position := _actives.get_target_position(hit.target_id)
		_on_effect_hit(hit_position, hit_roll, hit.lifesteal_coefficient, int(hit.target_id))


## Die Phönixfeder fängt den Tod ab: Leben und Unverwundbarkeit setzt `ArtworkDefense`, die
## Explosion gibt jedem Ziel Zusatzschaden, das im Radius ist (mit Lebensraub nach Config).
func _revive_with_feather() -> void:
	var revive := _defense.try_revive(_vitals, _fireball_stats.damage)
	if revive == null:
		return
	AudioService.play(SoundEvent.Id.PLAYER_REVIVED)
	player_hp_changed.emit(_vitals.hp, _vitals.max_hp)
	_show_defense()
	var explosion_roll := DamageRoll.create(revive.explosion_damage, false)
	for target in _get_targets():
		if revive.reaches(_player.position, target.hitbox):
			_on_effect_hit(
				target.hitbox.center, explosion_roll, revive.lifesteal_coefficient, target.target_id
			)


## Die Leiste zeigt Ladungen des Funkenschilds und die verbrauchte Feder.
func _show_defense() -> void:
	_artwork_effect_bar.show_defense(_defense, GameState.game_content.quality_config)


## Die Leiste über der Figur: auf der Körpermitte, gefüllt zum Leben.
func _update_player_health_bar() -> void:
	_player_health_bar.position = _player.position
	_player_health_bar.show_health(_vitals.hp, _vitals.max_hp)


func _set_debug_visible(should_show: bool) -> void:
	_player.set_debug_visible(should_show)
	_weapon.set_debug_visible(should_show)
	if _boss != null:
		_boss.set_debug_visible(should_show)


func _on_boss_defeated() -> void:
	AudioService.play(SoundEvent.Id.BOSS_DEFEATED)
	boss_defeated.emit()
