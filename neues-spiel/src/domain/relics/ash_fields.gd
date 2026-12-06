class_name AshFields
extends RefCounted
## Die Brandflächen der Aschekrone (PRD_Relikte_Katalog 3.3): Jede Feuerwelle hinterlässt am
## Auslösepunkt brennenden Boden, der `duration_s` lang alle `tick_s` jedem Gegner darin einen
## Anteil des Wellenschadens zufügt. Höchstens `max_active_fields`, die älteste geht zuerst. Rein.

## Die Quelle der Treffer (kein Feuerball: zählt für keinen Talentbaum).
const SOURCE: StringName = &"ash_crown"

var _config: RelicRunConfig
var _fields: Array[Field] = []


## Eine brennende Fläche.
class Field:
	extends RefCounted
	var center: Vector2
	var radius: float
	var damage_per_tick: float
	var ticks_left: int
	var until_tick_ms: float


static func create(config: RelicRunConfig) -> AshFields:
	var fields := AshFields.new()
	fields._config = config
	return fields


## Eine Welle mit diesem Mittelpunkt, Radius und Schaden hinterlässt eine Fläche (`damage_share` =
## Anteil am Wellenschaden je Takt).
func spawn(center: Vector2, wave_radius: float, wave_damage: float, damage_share: float) -> void:
	var field := Field.new()
	field.center = center
	field.radius = wave_radius * _config.ash_crown_radius_factor
	field.damage_per_tick = wave_damage * damage_share
	field.ticks_left = roundi(_config.ash_crown_duration_s / _config.ash_crown_tick_s)
	field.until_tick_ms = _config.ash_crown_tick_s * 1000.0
	_fields.append(field)
	while _fields.size() > _config.ash_crown_max_active_fields:
		_fields.pop_front()


## Ein Schritt: Takte, die fällig sind, treffen jeden Gegner in der Fläche (je Fläche
## `duration_s / tick_s` Takte); verbrauchte Flächen gehen.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var remaining: Array[Field] = []
	for field in _fields:
		field.until_tick_ms -= delta_ms
		while field.until_tick_ms <= 0.0 and field.ticks_left > 0:
			field.until_tick_ms += _config.ash_crown_tick_s * 1000.0
			field.ticks_left -= 1
			hits.append_array(_hit_all(field, targets))
		if field.ticks_left > 0:
			remaining.append(field)
	_fields = remaining
	return hits


func get_fields() -> Array[Field]:
	return _fields


func _hit_all(field: Field, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target in targets:
		if target.position.distance_to(field.center) <= field.radius + target.radius:
			var hit := AbilityHit.create(target.id, field.damage_per_tick, false)
			hit.source_ability_id = SOURCE
			hit.meter_source = DamageMeterSource.create(
				DamageMeterSource.OWNER_ASH_CROWN, DamageMeterSource.PART_DIRECT
			)
			hit.lifesteal_coefficient = 0.0
			hit.is_burn = true
			hit.element = Element.Kind.FIRE
			hits.append(hit)
	return hits
