class_name DamageMeterSettings
extends RefCounted
## Wie der Spieler das Live-Meter eingestellt hat (PRD Damage-Meter A5, E11; gehört dem Gerät, nicht
## dem Charakter und nicht dem Spielstand): sichtbar oder nicht und die Lage als Anteil des freien
## Platzes (0 = links bzw. oben, 1 = rechts bzw. unten). Relativ, damit das Meter bei jeder Fenster-
## und UI-Größe an derselben Stelle bleibt. Nach `create` wird das Objekt nie verändert; Taste,
## Ziehen und Zurücksetzen erzeugen ein neues.

## Ist das Meter zu sehen?
var is_shown: bool
## Lage als Anteil des freien Platzes, immer zwischen (0, 0) und (1, 1).
var anchor: Vector2


## Klemmt die Lage in (0, 0) bis (1, 1).
static func create(shown: bool, placement: Vector2) -> DamageMeterSettings:
	var settings := DamageMeterSettings.new()
	settings.is_shown = shown
	settings.anchor = placement.clamp(Vector2.ZERO, Vector2.ONE)
	return settings


## Der erste Start (E11): sichtbar, oben rechts, wie in der Config.
static func create_default(config: DamageMeterConfig) -> DamageMeterSettings:
	return create(config.default_visible, config.default_anchor)


## Dieselbe Lage, andere Sichtbarkeit.
func with_shown(shown: bool) -> DamageMeterSettings:
	return create(shown, anchor)


## Dieselbe Sichtbarkeit, andere Lage.
func with_anchor(placement: Vector2) -> DamageMeterSettings:
	return create(is_shown, placement)


## Serialisierungsgrenze: die Form in der Datei.
func to_dict() -> Dictionary:
	return {"shown": is_shown, "anchor_x": anchor.x, "anchor_y": anchor.y}


## Serialisierungsgrenze: Ein fehlender oder kaputter Wert (Text, NAN, unendlich) wird zum Standard
## der Config, kein Absturz; eine Lage außerhalb von 0–1 wird geklemmt.
static func from_dict(
	stored_settings: Dictionary, config: DamageMeterConfig
) -> DamageMeterSettings:
	var stored_shown: Variant = stored_settings.get("shown", config.default_visible)
	var shown: bool = stored_shown if stored_shown is bool else config.default_visible
	var placement := Vector2(
		_read_fraction(stored_settings.get("anchor_x"), config.default_anchor.x),
		_read_fraction(stored_settings.get("anchor_y"), config.default_anchor.y)
	)
	return create(shown, placement)


static func _read_fraction(stored_value: Variant, fallback: float) -> float:
	var is_number := stored_value is int or stored_value is float
	if not is_number or not is_finite(float(stored_value)):
		return fallback
	return float(stored_value)
