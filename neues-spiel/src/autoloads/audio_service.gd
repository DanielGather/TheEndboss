extends Node
## AudioService (Autoload, PRD Sound-System 2.5): Der Spielcode sagt nur "Ereignis X ist passiert"
## (`play`) oder "dieser Bildschirm ist jetzt offen" (`set_ambience`); welche Datei, wie laut, auf
## welchem Kanal und wie oft gleichzeitig, steht in der `AudioConfig`. Die Entscheidung, ob ein Ton
## jetzt klingen darf, trifft der `VoiceLimiter` (Domain, reine Mathematik); der Service führt sie
## aus: ein Pool aus `AudioStreamPlayer` (kein Player je Gegner oder Geschoss), zwei Player für das
## Ambiente (Überblenden) und die Pegel der vier Busse aus den `AudioSettings`.
##
## Ein Ereignis ohne Datei, `enabled = false` oder "Ton aus" kehren sofort zurück, vor jeder
## Limiter- oder Node-Arbeit und ohne Fehlermeldung. Die Zeit für den Limiter kommt aus
## `Time.get_ticks_msec()` (nur hier, nicht in der Domain).
##
## Läuft auch im Pausenmenü (`PROCESS_MODE_ALWAYS`): Klicks dort sollen klingen. Die Lautstärken
## gehören dem Gerät: Das `SettingsRepository` kommt von der Hauptszene (`use_settings_repository`),
## der Autoload legt keines selbst an (Tests bleiben so von der echten Datei fern).
##
## Der Service hat bewusst keinen `class_name`: Ein Autoload-Skript mit `class_name` verdeckt den
## Autoload-Namen. Tests laden das Skript und erzeugen eine eigene Instanz.

## Die Lautstärken haben sich geändert (Regler, "Standard", geladene Werte).
signal settings_changed(settings: AudioSettings)

const AUDIO_CONFIG_PATH: String = "res://src/config/audio/audio_config.tres"
## Technischer Wert für "unhörbar" beim Ein- und Ausblenden (kein Spielwert).
const SILENT_DB: float = -80.0
const NO_VOICE: int = -1

## Alle Ton-Einstellungen des Spiels; Tests und `setup` setzen eine eigene.
var audio_config: AudioConfig = null

var _settings: AudioSettings = null
var _settings_repository: SettingsRepository = null
var _rng: RandomNumberGenerator = null
var _limiter: VoiceLimiter = null
## Nur Ereignisse mit mindestens einer Datei: Ein Ereignis ohne Datei findet hier nichts.
var _event_defs: Dictionary[SoundEvent.Id, SoundEventDef] = {}
## Nur Ambiente mit Datei.
var _ambience_defs: Dictionary[AmbienceScene.Id, AmbienceDef] = {}
var _voice_players: Array[AudioStreamPlayer] = []
var _is_voice_busy: Array[bool] = []
var _voice_tweens: Array[Tween] = []
var _ambience_players: Array[AudioStreamPlayer] = []
var _ambience_tweens: Array[Tween] = []
var _active_ambience_index: int = 0
var _current_scene: AmbienceScene.Id = AmbienceScene.Id.NONE
var _current_ambience_def: AmbienceDef = null
var _is_ducked: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var production_rng := RandomNumberGenerator.new()
	production_rng.randomize()
	setup(load(AUDIO_CONFIG_PATH) as AudioConfig, production_rng)


## Setzt Config und Zufall (Produktion: `_ready`; Tests geben eigene) und baut Pool, Limiter und
## Nachschlagetabellen neu. Die Lautstärken beginnen mit den Standardwerten der Config (ein
## Repository kommt danach mit `use_settings_repository`).
func setup(config: AudioConfig, rng: RandomNumberGenerator) -> void:
	_clear_players()
	audio_config = config
	_rng = rng
	_settings_repository = null
	_current_scene = AmbienceScene.Id.NONE
	_current_ambience_def = null
	_is_ducked = false
	_index_config()
	if config != null and config.enabled:
		_limiter = VoiceLimiter.new(config.global_max_voices)
		_build_players(config.pool_size)
	apply_settings(get_default_settings())


## Verdrahtet das Repository für die Lautstärken (Aufruf der Hauptszene) und übernimmt die
## gespeicherten Werte; ohne gespeicherte gelten die Standardwerte.
func use_settings_repository(repository: SettingsRepository) -> void:
	_settings_repository = repository
	var stored_settings := repository.load_audio_settings(get_default_settings())
	if stored_settings != null:
		apply_settings(stored_settings)


## Die Lautstärken gelten sofort auf den vier Bussen. Gespeichert wird mit `save_settings`.
func apply_settings(settings: AudioSettings) -> void:
	_settings = settings
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		_apply_bus_volume(bus_id)
	settings_changed.emit(settings)


func get_settings() -> AudioSettings:
	return _settings


## Die Standard-Lautstärken aus der Config (Knopf "Standard", erster Start).
func get_default_settings() -> AudioSettings:
	if audio_config == null:
		return AudioConfig.new().create_default_settings()
	return audio_config.create_default_settings()


## Schreibt die Lautstärken über das `SettingsRepository`. Fehlschlag: SETTINGS_WRITE_FAILED (die
## Werte gelten trotzdem bis zum Beenden). Ohne Repository gibt es nichts zu schreiben.
func save_settings() -> Outcome:
	if _settings_repository == null:
		return Outcome.success()
	return _settings_repository.save_audio_settings(_settings)


## Spielt den Ton zu diesem Ereignis, wenn die Config eine Datei dafür hat und die Grenzen es
## erlauben. `pitch_factor` verschiebt die Tonhöhe (1 = unverändert).
func play(event: SoundEvent.Id, pitch_factor: float = 1.0) -> void:
	var event_def: SoundEventDef = _event_defs.get(event)
	if event_def == null or _settings.is_muted:
		return
	var now_ms := Time.get_ticks_msec()
	var plan := _limiter.plan_play(event_def, now_ms, _rng)
	if not PlayPlan.plays_sound(plan.decision):
		return
	var voice_index := _take_voice_index(plan)
	if voice_index == NO_VOICE:
		return
	_start_voice(voice_index, event_def, plan, pitch_factor)
	_limiter.apply_play(plan, event_def, voice_index, now_ms)


## Der Loop zu diesem Bildschirm (`NONE` blendet aus). Ohne Datei in der Config ist der Bildschirm
## still. Derselbe Bildschirm noch einmal ändert nichts.
func set_ambience(scene: AmbienceScene.Id) -> void:
	if audio_config == null or not audio_config.enabled or scene == _current_scene:
		return
	_current_scene = scene
	var next_def: AmbienceDef = _ambience_defs.get(scene)
	var previous_def := _current_ambience_def
	var previous_player := _ambience_players[_active_ambience_index]
	_current_ambience_def = next_def
	if next_def == null:
		_fade_out_ambience(_active_ambience_index, previous_def)
		return
	_active_ambience_index = 1 - _active_ambience_index
	var is_waiting_for_previous := (
		previous_def != null and previous_player.playing and not next_def.crossfade
	)
	var delay_s := previous_def.fade_out_ms / 1000.0 if is_waiting_for_previous else 0.0
	_start_ambience(_active_ambience_index, next_def, delay_s)
	if previous_def != null:
		_fade_out_ambience(1 - _active_ambience_index, previous_def)


## Die Bildschirm-Szene, deren Ambiente gerade angefordert ist (auch ohne Datei).
func get_current_ambience_scene() -> AmbienceScene.Id:
	return _current_scene


## Pausenmenü auf oder zu: Das Ambiente wird leiser statt aus und danach wieder lauter.
func set_paused_ducking(is_paused: bool) -> void:
	if is_paused == _is_ducked:
		return
	_is_ducked = is_paused
	if _current_ambience_def == null or audio_config == null:
		return
	var player := _ambience_players[_active_ambience_index]
	if not player.playing:
		return
	_tween_ambience_volume(
		_active_ambience_index, _get_ambience_target_db(_current_ambience_def), _duck_fade_s()
	)


func _index_config() -> void:
	_event_defs = {}
	_ambience_defs = {}
	if audio_config == null or not audio_config.enabled:
		return
	for event_def in audio_config.events:
		if event_def != null and event_def.has_sound():
			_event_defs[event_def.event] = event_def
	for ambience_def in audio_config.ambiences:
		if ambience_def != null and ambience_def.stream != null:
			_ambience_defs[ambience_def.scene] = ambience_def


func _clear_players() -> void:
	for voice_tween in _voice_tweens:
		_kill_tween(voice_tween)
	for ambience_tween in _ambience_tweens:
		_kill_tween(ambience_tween)
	for child_player in _voice_players + _ambience_players:
		remove_child(child_player)
		child_player.queue_free()
	_voice_players = []
	_is_voice_busy = []
	_voice_tweens = []
	_ambience_players = []
	_ambience_tweens = []
	_active_ambience_index = 0
	_limiter = null


func _build_players(pool_size: int) -> void:
	for voice_index in pool_size:
		var voice_player := AudioStreamPlayer.new()
		voice_player.finished.connect(_release_voice.bind(voice_index))
		add_child(voice_player)
		_voice_players.append(voice_player)
		_is_voice_busy.append(false)
		_voice_tweens.append(null)
	for ambience_index in 2:
		var ambience_player := AudioStreamPlayer.new()
		ambience_player.bus = AudioBus.bus_name(AudioBus.Id.AMBIENCE)
		add_child(ambience_player)
		_ambience_players.append(ambience_player)
		_ambience_tweens.append(null)


## Linear 0 bis 1 in dB; bei 0 (oder "Ton aus") ist der Bus stumm geschaltet statt auf minus
## unendlich gestellt.
func _apply_bus_volume(bus_id: AudioBus.Id) -> void:
	var bus_index := AudioServer.get_bus_index(AudioBus.bus_name(bus_id))
	assert(bus_index >= 0, "Der Bus fehlt in default_bus_layout.tres: %s" % bus_id)
	if bus_index < 0:
		return
	var volume := _settings.get_volume(bus_id)
	var is_silent := volume <= 0.0 or (_settings.is_muted and bus_id == AudioBus.Id.MASTER)
	AudioServer.set_bus_mute(bus_index, is_silent)
	AudioServer.set_bus_volume_db(bus_index, SILENT_DB if volume <= 0.0 else linear_to_db(volume))


## Der Pool-Index für den neuen Ton: bei einer Verdrängung der des Opfers, sonst ein freier.
func _take_voice_index(plan: PlayPlan) -> int:
	if plan.decision == PlayPlan.Decision.PLAY_STEAL:
		_stop_voice(plan.steal_voice_id)
		return plan.steal_voice_id
	for voice_index in _is_voice_busy.size():
		if not _is_voice_busy[voice_index]:
			return voice_index
	return NO_VOICE


func _start_voice(
	voice_index: int, event_def: SoundEventDef, plan: PlayPlan, pitch_factor: float
) -> void:
	var voice_player := _voice_players[voice_index]
	voice_player.stream = event_def.streams[plan.stream_index]
	voice_player.bus = AudioBus.bus_name(event_def.bus)
	voice_player.volume_db = event_def.volume_db
	voice_player.pitch_scale = plan.pitch * pitch_factor
	voice_player.play()
	_is_voice_busy[voice_index] = true
	if event_def.max_length_ms > 0:
		_schedule_cutoff(voice_index, event_def)


## Nach `max_length_ms` ausblenden, dann stoppen und die Stimme freigeben.
func _schedule_cutoff(voice_index: int, event_def: SoundEventDef) -> void:
	var cutoff_tween := create_tween()
	cutoff_tween.tween_interval(event_def.max_length_ms / 1000.0)
	cutoff_tween.tween_property(
		_voice_players[voice_index], "volume_db", SILENT_DB, event_def.fade_out_ms / 1000.0
	)
	cutoff_tween.tween_callback(_cut_off_voice.bind(voice_index))
	_voice_tweens[voice_index] = cutoff_tween


func _cut_off_voice(voice_index: int) -> void:
	_stop_voice(voice_index)
	_limiter.release(voice_index)


## Stoppt die Stimme (Verdrängung, Abschneiden); der Limiter gibt sie über `apply_play` oder
## `_cut_off_voice` frei.
func _stop_voice(voice_index: int) -> void:
	_kill_tween(_voice_tweens[voice_index])
	_voice_tweens[voice_index] = null
	_voice_players[voice_index].stop()
	_is_voice_busy[voice_index] = false


## Der Ton ist von selbst verklungen (`finished`).
func _release_voice(voice_index: int) -> void:
	_kill_tween(_voice_tweens[voice_index])
	_voice_tweens[voice_index] = null
	_is_voice_busy[voice_index] = false
	_limiter.release(voice_index)


## Der Loop beginnt leise und blendet ein, nach `delay_s` (ohne Überblenden: erst wenn das alte
## ausgeblendet ist).
func _start_ambience(player_index: int, ambience_def: AmbienceDef, delay_s: float) -> void:
	var ambience_player := _ambience_players[player_index]
	_kill_tween(_ambience_tweens[player_index])
	if not ambience_player.playing or ambience_player.stream != ambience_def.stream:
		ambience_player.stream = ambience_def.stream
		ambience_player.volume_db = SILENT_DB
		ambience_player.play()
	var fade_in_s := ambience_def.fade_in_ms / 1000.0
	var fade_in_tween := create_tween()
	if delay_s > 0.0:
		fade_in_tween.tween_interval(delay_s)
	fade_in_tween.tween_property(
		ambience_player, "volume_db", _get_ambience_target_db(ambience_def), fade_in_s
	)
	_ambience_tweens[player_index] = fade_in_tween


func _fade_out_ambience(player_index: int, ambience_def: AmbienceDef) -> void:
	var ambience_player := _ambience_players[player_index]
	if not ambience_player.playing or ambience_def == null:
		return
	_kill_tween(_ambience_tweens[player_index])
	var fade_out_tween := create_tween()
	fade_out_tween.tween_property(
		ambience_player, "volume_db", SILENT_DB, ambience_def.fade_out_ms / 1000.0
	)
	fade_out_tween.tween_callback(ambience_player.stop)
	_ambience_tweens[player_index] = fade_out_tween


func _tween_ambience_volume(player_index: int, target_db: float, duration_s: float) -> void:
	_kill_tween(_ambience_tweens[player_index])
	var volume_tween := create_tween()
	volume_tween.tween_property(_ambience_players[player_index], "volume_db", target_db, duration_s)
	_ambience_tweens[player_index] = volume_tween


## Die Lautstärke des Loops, im Pausenmenü um `pause_ambience_volume_db` leiser.
func _get_ambience_target_db(ambience_def: AmbienceDef) -> float:
	if _is_ducked:
		return ambience_def.volume_db + audio_config.pause_ambience_volume_db
	return ambience_def.volume_db


func _duck_fade_s() -> float:
	return audio_config.pause_ducking_fade_ms / 1000.0


func _kill_tween(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
