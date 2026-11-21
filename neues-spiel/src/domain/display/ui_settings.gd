class_name UiSettings
extends RefCounted
## Die Darstellung, die der Spieler eingestellt hat (PRD UI-Überarbeitung 3; gehört dem Gerät, nicht
## dem Charakter): die UI-Größe in Prozent. 100 % ist der Standard der `InterfaceConfig`, der
## Maßstab dazu steht dort (`compute_content_scale`). Nach `create` wird das Objekt nie verändert;
## der Regler erzeugt ein neues.

## UI-Größe in Prozent, immer in den Grenzen und auf der Schrittweite der Config.
var scale_percent: int


## Rundet `percent` auf die Schrittweite der Config und klemmt es in ihre Grenzen.
static func create(percent: int, config: InterfaceConfig) -> UiSettings:
	var settings := UiSettings.new()
	settings.scale_percent = config.clamp_percent(percent)
	return settings


## Serialisierungsgrenze: die Form in der Datei.
func to_dict() -> Dictionary:
	return {"scale_percent": scale_percent}


## Serialisierungsgrenze: Ein fehlender oder kaputter Wert (Text, NAN, unendlich) wird zum Standard
## der Config, kein Absturz.
static func from_dict(stored_settings: Dictionary, config: InterfaceConfig) -> UiSettings:
	var stored_percent: Variant = stored_settings.get("scale_percent", config.default_percent)
	var is_number := stored_percent is int or stored_percent is float
	if not is_number or not is_finite(float(stored_percent)):
		return create(config.default_percent, config)
	return create(roundi(float(stored_percent)), config)
