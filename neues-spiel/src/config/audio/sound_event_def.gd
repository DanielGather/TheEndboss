class_name SoundEventDef
extends Resource
## Ein Eintrag je Ereignis der `AudioConfig`: welche Datei(en), auf welchem Kanal, wie laut, wie
## oft gleichzeitig. Ohne Dateien in `streams` bleibt das Ereignis still (das ist erlaubt).

## Was passiert, wenn `max_voices` dieses Ereignisses erreicht ist.
enum WhenFull {
	SKIP,
	STEAL_OLDEST,
}

@export_group("Ereignis")
## Zu welchem Ereignis dieser Eintrag gehört (jedes höchstens einmal).
@export var event: SoundEvent.Id = SoundEvent.Id.UI_CONFIRM
## Eine oder mehrere Varianten. Gewählt wird zufällig, nie zweimal dieselbe hintereinander
## (ab zwei). Leer = das Ereignis bleibt still.
@export var streams: Array[AudioStream] = []
## Auf welchem Kanal es klingt.
@export var bus: AudioBus.Id = AudioBus.Id.SFX

@export_group("Klang")
## Grundlautstärke dieses Ereignisses in dB (0 = unverändert, negativ = leiser).
@export var volume_db: float = 0.0
## Kleinste zufällige Tonhöhe je Abspielen (Faktor, größer als 0; 1 = unverändert).
@export var pitch_min: float = 1.0
## Größte zufällige Tonhöhe je Abspielen (Faktor, mindestens `pitch_min`). Z. B. 0,92 bis 1,08
## gegen Gleichklang.
@export var pitch_max: float = 1.0

@export_group("Begrenzung")
## Wie viele Instanzen dieses Ereignisses gleichzeitig klingen dürfen (mindestens 1).
@export var max_voices: int = 4
## Mindestabstand zwischen zwei Starts dieses Ereignisses in Millisekunden. 0 = keiner.
@export var min_interval_ms: int = 0
## Bei vollem globalem Stimmen-Limit verdrängt eine höhere Priorität die älteste niedrigere.
@export var priority: int = 0
## Verhalten, wenn `max_voices` erreicht ist: überspringen oder die älteste eigene Stimme
## verdrängen.
@export var when_full: WhenFull = WhenFull.SKIP

@export_group("Länge")
## Nach so vielen Millisekunden ausblenden (für zu lange Dateien). 0 = die ganze Datei.
@export var max_length_ms: int = 0
## Ausblendzeit in Millisekunden bei Abbruch oder nach `max_length_ms`.
@export var fade_out_ms: int = 80


## Gibt es überhaupt etwas zu spielen?
func has_sound() -> bool:
	return not streams.is_empty()


## Meldungen zu ungültigen Werten (leer = gültig); jede nennt Ereignis, Feld und Wert.
func validate() -> Array[String]:
	var event_name := SoundEvent.get_key_name(event)
	var problems: Array[String] = []
	if not is_finite(pitch_min) or not is_finite(pitch_max) or pitch_min <= 0.0 or pitch_max <= 0.0:
		problems.append(
			(
				"%s: pitch_min und pitch_max müssen endlich und größer als 0 sein (sind %s und %s)."
				% [event_name, pitch_min, pitch_max]
			)
		)
	elif pitch_min > pitch_max:
		problems.append(
			"%s: pitch_min (%s) ist größer als pitch_max (%s)." % [event_name, pitch_min, pitch_max]
		)
	if not is_finite(volume_db):
		problems.append("%s: volume_db muss eine Zahl sein (ist %s)." % [event_name, volume_db])
	if max_voices < 1:
		problems.append(
			"%s: max_voices muss mindestens 1 sein (ist %d)." % [event_name, max_voices]
		)
	if min_interval_ms < 0:
		problems.append(
			"%s: min_interval_ms muss mindestens 0 sein (ist %d)." % [event_name, min_interval_ms]
		)
	if max_length_ms < 0:
		problems.append(
			"%s: max_length_ms muss mindestens 0 sein (ist %d)." % [event_name, max_length_ms]
		)
	if fade_out_ms < 0:
		problems.append(
			"%s: fade_out_ms muss mindestens 0 sein (ist %d)." % [event_name, fade_out_ms]
		)
	for stream_index in streams.size():
		if streams[stream_index] == null:
			problems.append("%s: streams[%d] ist leer." % [event_name, stream_index])
	return problems
