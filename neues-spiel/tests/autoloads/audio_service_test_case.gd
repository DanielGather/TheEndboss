class_name AudioServiceTestCase
extends GutTest
## Gemeinsame Hilfen der `AudioService`-Tests (PRD Sound-System 8): eine eigene Instanz des
## Autoload-Skripts im Szenenbaum, eine eigene Config mit im Test erzeugten Klängen (Stille, nie
## `audio_config.tres`), eine Fälschung als Repository und ein fester Zufall. Die Pegel der Busse
## werden nach jedem Test zurückgesetzt.

const AudioServiceScript = preload("res://src/autoloads/audio_service.gd")

var _service: AudioServiceScript
var _config: AudioConfig
var _repository: FakeSettingsRepository
var _original_bus_state: Dictionary[AudioBus.Id, Array] = {}


func before_each() -> void:
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		var bus_index := AudioServer.get_bus_index(AudioBus.bus_name(bus_id))
		_original_bus_state[bus_id] = [
			AudioServer.get_bus_volume_db(bus_index), AudioServer.is_bus_mute(bus_index)
		]
	_config = AudioConfig.new()
	_repository = FakeSettingsRepository.new()
	_service = AudioServiceScript.new()
	add_child_autofree(_service)


func after_each() -> void:
	for bus_id: AudioBus.Id in AudioBus.Id.values():
		var bus_index := AudioServer.get_bus_index(AudioBus.bus_name(bus_id))
		AudioServer.set_bus_volume_db(bus_index, _original_bus_state[bus_id][0])
		AudioServer.set_bus_mute(bus_index, _original_bus_state[bus_id][1])


func _start_service() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	_service.setup(_config, rng)
	_service.use_settings_repository(_repository)


func _silence() -> AudioStreamWAV:
	var silence := AudioStreamWAV.new()
	silence.format = AudioStreamWAV.FORMAT_16_BITS
	silence.mix_rate = 44100
	var silent_bytes := PackedByteArray()
	silent_bytes.resize(44100)
	silence.data = silent_bytes
	return silence


func _add_event(event: SoundEvent.Id, with_sound: bool = true) -> SoundEventDef:
	var event_def := SoundEventDef.new()
	event_def.event = event
	if with_sound:
		event_def.streams = [_silence()]
	_config.events.append(event_def)
	return event_def


func _add_ambience(scene: AmbienceScene.Id) -> AmbienceDef:
	var ambience_def := AmbienceDef.new()
	ambience_def.scene = scene
	ambience_def.stream = _silence()
	ambience_def.fade_in_ms = 0
	ambience_def.fade_out_ms = 0
	_config.ambiences.append(ambience_def)
	return ambience_def


func _bus_index(bus_id: AudioBus.Id) -> int:
	return AudioServer.get_bus_index(AudioBus.bus_name(bus_id))
