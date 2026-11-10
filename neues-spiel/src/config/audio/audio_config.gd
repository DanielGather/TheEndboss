class_name AudioConfig
extends Resource
## Alles zum Ton an einer Stelle (PRD Sound-System): Hauptschalter, Stimmen-Grenzen, ein Eintrag je
## Ereignis, ein Loop je Bildschirm und die Standard-Lautstärken. Ein neuer Sound ist ein Eintrag in
## `audio_config.tres` (Datei ziehen, Ereignis wählen), ohne Code. Ereignisse ohne Datei bleiben
## still; das ist erlaubt.

@export_group("Allgemein")
## Hauptschalter. Aus = der `AudioService` spielt nichts, das Spiel läuft normal weiter.
@export var enabled: bool = true
## Wie viele Stimmen insgesamt gleichzeitig klingen dürfen (höchstens `pool_size`).
@export var global_max_voices: int = 24
## Wie viele Abspieler der `AudioService` bereithält (mindestens `global_max_voices`).
@export var pool_size: int = 32

@export_group("Ereignisse")
## Ein Eintrag je Ereignis (jedes höchstens einmal).
@export var events: Array[SoundEventDef] = []

@export_group("Ambiente")
## Ein Loop je Bildschirm (jeder höchstens einmal).
@export var ambiences: Array[AmbienceDef] = []
## Im Pausenmenü wird das Ambiente um so viele dB leiser statt aus (0 oder negativ).
@export var pause_ambience_volume_db: float = -8.0
## So lange dauert das Leiser- und Wieder-Lauterwerden des Ambientes beim Pausenmenü, in
## Millisekunden. 0 = sofort.
@export var pause_ducking_fade_ms: int = 250

@export_group("Standard-Lautstärken")
## Standard für "Gesamt", linear von 0 bis 1 (Knopf "Standard", erster Start).
@export_range(0.0, 1.0, 0.05) var default_master: float = 0.8
## Standard für "Ambiente", linear von 0 bis 1.
@export_range(0.0, 1.0, 0.05) var default_ambience: float = 0.6
## Standard für "Effekte", linear von 0 bis 1.
@export_range(0.0, 1.0, 0.05) var default_sfx: float = 0.8
## Standard für "Oberfläche", linear von 0 bis 1.
@export_range(0.0, 1.0, 0.05) var default_ui: float = 0.7


## Die Lautstärken, die ohne gespeicherte Einstellung und nach "Standard" gelten.
func create_default_settings() -> AudioSettings:
	return AudioSettings.create(default_master, default_ambience, default_sfx, default_ui)


## Meldungen zu ungültigen Werten (leer = gültig). Ein Ereignis ohne Datei ist kein Fehler.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if pool_size < 1:
		problems.append("pool_size muss mindestens 1 sein (ist %d)." % pool_size)
	if global_max_voices < 1:
		problems.append("global_max_voices muss mindestens 1 sein (ist %d)." % global_max_voices)
	if global_max_voices > pool_size:
		problems.append(
			(
				"global_max_voices (%d) darf nicht größer sein als pool_size (%d)."
				% [global_max_voices, pool_size]
			)
		)
	if not is_finite(pause_ambience_volume_db):
		problems.append(
			"pause_ambience_volume_db muss eine Zahl sein (ist %s)." % pause_ambience_volume_db
		)
	if pause_ducking_fade_ms < 0:
		problems.append(
			"pause_ducking_fade_ms muss mindestens 0 sein (ist %d)." % pause_ducking_fade_ms
		)
	problems.append_array(_find_default_volume_problems())
	problems.append_array(_find_event_problems())
	problems.append_array(_find_ambience_problems())
	return problems


func _find_default_volume_problems() -> Array[String]:
	var problems: Array[String] = []
	var default_volumes: Dictionary[String, float] = {
		"default_master": default_master,
		"default_ambience": default_ambience,
		"default_sfx": default_sfx,
		"default_ui": default_ui,
	}
	for property_name in default_volumes:
		problems.append_array(
			ConfigChecks.find_range_problems(
				property_name, default_volumes[property_name], 0.0, 1.0
			)
		)
	return problems


func _find_event_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_events: Dictionary[SoundEvent.Id, bool] = {}
	for event_def in events:
		if event_def == null:
			problems.append("events enthält einen leeren Eintrag.")
			continue
		if seen_events.has(event_def.event):
			problems.append(
				(
					"Das Ereignis %s steht mehrfach in events."
					% SoundEvent.get_key_name(event_def.event)
				)
			)
		seen_events[event_def.event] = true
		problems.append_array(event_def.validate())
	return problems


func _find_ambience_problems() -> Array[String]:
	var problems: Array[String] = []
	var seen_scenes: Dictionary[AmbienceScene.Id, bool] = {}
	for ambience_def in ambiences:
		if ambience_def == null:
			problems.append("ambiences enthält einen leeren Eintrag.")
			continue
		if seen_scenes.has(ambience_def.scene):
			problems.append(
				(
					"Das Ambiente %s steht mehrfach in ambiences."
					% AmbienceScene.get_key_name(ambience_def.scene)
				)
			)
		seen_scenes[ambience_def.scene] = true
		problems.append_array(ambience_def.validate())
	return problems
