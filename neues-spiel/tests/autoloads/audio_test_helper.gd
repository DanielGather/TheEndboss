class_name AudioTestHelper
extends RefCounted
## Hilfen für Tests von Features, die Töne auslösen (PRD Sound-System 8): Der echte Autoload
## `AudioService` bekommt eine Config, in der die genannten Ereignisse eine Datei haben (im Test
## erzeugte Stille), und der Test fragt danach, welche Ereignisse klingen. `restore` stellt die
## echte Config wieder her.


## Alle genannten Ereignisse haben ab jetzt einen Klang.
static func install_probe(sounding_events: Array[SoundEvent.Id]) -> void:
	var probe_config := AudioConfig.new()
	for sounding_event in sounding_events:
		var event_def := SoundEventDef.new()
		event_def.event = sounding_event
		event_def.streams = [_build_silence()]
		probe_config.events.append(event_def)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	AudioService.setup(probe_config, rng)


## Die echte `audio_config.tres` wieder einsetzen.
static func restore() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	AudioService.setup(load(AudioService.AUDIO_CONFIG_PATH) as AudioConfig, rng)


## Wie viele Stimmen dieses Ereignisses klingen gerade.
static func count_voices(event: SoundEvent.Id) -> int:
	return AudioService._limiter.get_event_voice_count(event)


static func _build_silence() -> AudioStreamWAV:
	var silence := AudioStreamWAV.new()
	silence.format = AudioStreamWAV.FORMAT_16_BITS
	silence.mix_rate = 44100
	var silent_bytes := PackedByteArray()
	silent_bytes.resize(44100)
	silence.data = silent_bytes
	return silence
