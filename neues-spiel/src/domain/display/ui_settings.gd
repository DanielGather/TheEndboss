class_name UiSettings
extends RefCounted
## Die Darstellung, die der Spieler eingestellt hat (PRD UI-Überarbeitung 3; gehört dem Gerät, nicht
## dem Charakter): die UI-Größe in Prozent und „Animationen reduzieren“. 100 % ist der Standard der
## `InterfaceConfig`, der Maßstab dazu steht dort (`compute_content_scale`). Nach `create` wird
## das Objekt nie verändert; Regler und Schalter erzeugen ein neues.

## UI-Größe in Prozent, immer in den Grenzen und auf der Schrittweite der Config.
var scale_percent: int
## Animationen der Oberfläche springen sofort in ihren Endzustand.
var reduce_motion: bool


## Rundet `percent` auf die Schrittweite der Config und klemmt es in ihre Grenzen.
static func create(
	percent: int, config: InterfaceConfig, motion_reduced: bool = false
) -> UiSettings:
	var settings := UiSettings.new()
	settings.scale_percent = config.clamp_percent(percent)
	settings.reduce_motion = motion_reduced
	return settings


## Dieselben Einstellungen mit einer anderen UI-Größe (in den Grenzen der Config).
func with_scale_percent(percent: int, config: InterfaceConfig) -> UiSettings:
	return create(percent, config, reduce_motion)


## Dieselben Einstellungen mit anderem „Animationen reduzieren“.
func with_reduce_motion(motion_reduced: bool) -> UiSettings:
	var settings := UiSettings.new()
	settings.scale_percent = scale_percent
	settings.reduce_motion = motion_reduced
	return settings


## Serialisierungsgrenze: die Form in der Datei.
func to_dict() -> Dictionary:
	return {"scale_percent": scale_percent, "reduce_motion": reduce_motion}


## Serialisierungsgrenze: Ein fehlender oder kaputter Wert (Text, NAN, unendlich) wird zum Standard
## der Config, kein Absturz.
static func from_dict(stored_settings: Dictionary, config: InterfaceConfig) -> UiSettings:
	var stored_motion: Variant = stored_settings.get("reduce_motion", config.default_reduce_motion)
	var motion_reduced: bool = (
		stored_motion if stored_motion is bool else config.default_reduce_motion
	)
	var stored_percent: Variant = stored_settings.get("scale_percent", config.default_percent)
	var is_number := stored_percent is int or stored_percent is float
	if not is_number or not is_finite(float(stored_percent)):
		return create(config.default_percent, config, motion_reduced)
	return create(roundi(float(stored_percent)), config, motion_reduced)
