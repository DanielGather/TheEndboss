class_name AudioSettings
extends RefCounted
## Die Lautstärken des Spielers (gehören dem Gerät, nicht dem Charakter): vier Kanäle linear von
## 0 bis 1 und "Ton aus". Nach `create` wird das Objekt nie verändert; ein Regler erzeugt ein neues.
## Die Umrechnung in Dezibel macht der `AudioService`.

var master: float
var ambience: float
var sfx: float
var ui: float
## "Ton aus": alles still, die Regler behalten ihren Wert.
var is_muted: bool


## Werte außerhalb von 0 bis 1 werden geklemmt; keine Zahl (NAN) wird 0.
static func create(
	master_volume: float,
	ambience_volume: float,
	sfx_volume: float,
	ui_volume: float,
	muted: bool = false
) -> AudioSettings:
	var settings := AudioSettings.new()
	settings.master = _clamp_volume(master_volume)
	settings.ambience = _clamp_volume(ambience_volume)
	settings.sfx = _clamp_volume(sfx_volume)
	settings.ui = _clamp_volume(ui_volume)
	settings.is_muted = muted
	return settings


## Die Lautstärke dieses Kanals (linear, 0 bis 1).
func get_volume(bus_id: AudioBus.Id) -> float:
	var volume := 1.0
	match bus_id:
		AudioBus.Id.MASTER:
			volume = master
		AudioBus.Id.AMBIENCE:
			volume = ambience
		AudioBus.Id.SFX:
			volume = sfx
		AudioBus.Id.UI:
			volume = ui
	return volume


## Dieselben Einstellungen mit einem anderen Wert für diesen Kanal.
func with_volume(bus_id: AudioBus.Id, volume: float) -> AudioSettings:
	var volumes: Dictionary[AudioBus.Id, float] = {
		AudioBus.Id.MASTER: master,
		AudioBus.Id.AMBIENCE: ambience,
		AudioBus.Id.SFX: sfx,
		AudioBus.Id.UI: ui,
	}
	volumes[bus_id] = volume
	return AudioSettings.create(
		volumes[AudioBus.Id.MASTER],
		volumes[AudioBus.Id.AMBIENCE],
		volumes[AudioBus.Id.SFX],
		volumes[AudioBus.Id.UI],
		is_muted
	)


## Dieselben Lautstärken mit anderem "Ton aus".
func with_muted(muted: bool) -> AudioSettings:
	return AudioSettings.create(master, ambience, sfx, ui, muted)


## Serialisierungsgrenze: die Form in der Datei.
func to_dict() -> Dictionary:
	return {
		"master": master,
		"ambience": ambience,
		"sfx": sfx,
		"ui": ui,
		"muted": is_muted,
	}


## Serialisierungsgrenze: Fehlende oder kaputte Werte (Text, NAN, unendlich) werden zu denen aus
## `fallback` (den Standardwerten), kein Absturz.
static func from_dict(stored_settings: Dictionary, fallback: AudioSettings) -> AudioSettings:
	var stored_muted: Variant = stored_settings.get("muted", fallback.is_muted)
	return create(
		_read_volume(stored_settings, "master", fallback.master),
		_read_volume(stored_settings, "ambience", fallback.ambience),
		_read_volume(stored_settings, "sfx", fallback.sfx),
		_read_volume(stored_settings, "ui", fallback.ui),
		stored_muted if stored_muted is bool else fallback.is_muted
	)


static func _read_volume(stored_settings: Dictionary, key: String, fallback_volume: float) -> float:
	var stored_volume: Variant = stored_settings.get(key, fallback_volume)
	if not (stored_volume is float or stored_volume is int):
		return fallback_volume
	if not is_finite(float(stored_volume)):
		return fallback_volume
	return float(stored_volume)


static func _clamp_volume(volume: float) -> float:
	if is_nan(volume):
		return 0.0
	return clampf(volume, 0.0, 1.0)
