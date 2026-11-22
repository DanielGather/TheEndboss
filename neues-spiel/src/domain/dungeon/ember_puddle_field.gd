class_name EmberPuddleField
extends RefCounted
## Die Feuerpfützen eines Laufs (Feuerball-Talent "Glutsamen" und Schweif der Meisterkarte
## "Korona", PRD Feuerball-Talentbaum 5, neu): Eine Pfütze macht eine Zeit lang in festen Takten
## jedem Gegner in ihr einen Anteil des Treffers als Schaden, der sie gelegt hat. Über `max_puddles`
## hinaus geht die älteste. Mit Flächenbrand (Meisterkarte) sind die Pfützen größer, und eine neue,
## die eine liegende berührt, verschmilzt mit ihr: Die Flächen addieren sich (bis zur Obergrenze),
## sie brennt länger, es gilt der stärkere Takt. Zustand eines Laufs; die Ansicht liest
## `get_puddles`.

var _puddles: Array[EmberPuddle] = []


## Legt eine Pfütze mit den Werten `spec` an `puddle_position` für einen Treffer mit `hit_damage`.
## `growth` (die Talente) bringt Flächenbrand mit; `null` = ohne.
func spawn(
	puddle_position: Vector2,
	hit_damage: float,
	spec: FirePuddleParams,
	growth: FireballTalents = null
) -> void:
	var radius := spec.radius_px
	if growth != null:
		radius *= 1.0 + growth.puddle_radius_bonus_percent / 100.0
	var damage_per_tick := hit_damage * spec.damage_percent / 100.0
	if growth != null and growth.puddles_merge:
		var touching := _find_touching(puddle_position, radius, spec)
		if touching != null:
			_merge(touching, puddle_position, radius, damage_per_tick, growth)
			return
	_add(puddle_position, radius, damage_per_tick, spec)


## Legt eine Pfütze mit eigenem Radius an (Lavafeld des Glutkraters: Radius aus dem Meteor; der
## `radius_px` von `spec` gilt dann nicht). Ohne Flächenbrand.
func spawn_sized(
	puddle_position: Vector2, radius_px: float, hit_damage: float, spec: FirePuddleParams
) -> void:
	_add(puddle_position, radius_px, hit_damage * spec.damage_percent / 100.0, spec)


func _add(
	puddle_position: Vector2, radius: float, damage_per_tick: float, spec: FirePuddleParams
) -> void:
	var puddle := EmberPuddle.new()
	puddle.position = puddle_position
	puddle.radius_px = radius
	puddle.duration_ms = spec.duration_ms
	puddle.remaining_ms = spec.duration_ms
	puddle.tick_ms = spec.tick_ms
	puddle.until_next_tick_ms = spec.tick_ms
	puddle.damage_per_tick = damage_per_tick
	puddle.lifesteal_coefficient = spec.lifesteal_coefficient
	puddle.spec = spec
	while _puddles.size() >= spec.max_puddles:
		_puddles.pop_front()
	_puddles.append(puddle)


## Lässt die Pfützen laufen (das gedeckelte Delta in Millisekunden). Gibt die Treffer der fälligen
## Takte zurück: je Takt jeder Gegner, dessen Kreis die Pfütze berührt.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var remaining: Array[EmberPuddle] = []
	for puddle in _puddles:
		var active_ms := minf(delta_ms, puddle.remaining_ms)
		puddle.remaining_ms -= active_ms
		puddle.until_next_tick_ms -= active_ms
		while puddle.until_next_tick_ms <= 0.0:
			puddle.until_next_tick_ms += puddle.tick_ms
			hits.append_array(_tick(puddle, targets))
		if puddle.remaining_ms > 0.0:
			remaining.append(puddle)
	_puddles = remaining
	return hits


func get_puddles() -> Array[EmberPuddle]:
	return _puddles


## Eine liegende Pfütze derselben Art, die den Kreis berührt, oder `null`.
func _find_touching(center: Vector2, radius: float, spec: FirePuddleParams) -> EmberPuddle:
	for puddle in _puddles:
		if puddle.spec == spec and puddle.position.distance_to(center) <= puddle.radius_px + radius:
			return puddle
	return null


## Flächenbrand: Die Flächen addieren sich (Mitte nach Fläche gewichtet, Radius höchstens das
## Vielfache des Grundradius), sie brennt so lange wie eine neue plus `puddle_merge_extra_ms`, es
## gilt der stärkere Takt.
func _merge(
	puddle: EmberPuddle,
	center: Vector2,
	radius: float,
	damage_per_tick: float,
	growth: FireballTalents
) -> void:
	var old_area := puddle.radius_px * puddle.radius_px
	var new_area := radius * radius
	puddle.position = (puddle.position * old_area + center * new_area) / (old_area + new_area)
	puddle.radius_px = minf(
		sqrt(old_area + new_area), puddle.spec.radius_px * growth.puddle_max_radius_multiplier
	)
	puddle.remaining_ms = maxf(
		puddle.remaining_ms, puddle.spec.duration_ms + growth.puddle_merge_extra_ms
	)
	puddle.duration_ms = maxf(puddle.duration_ms, puddle.remaining_ms)
	puddle.damage_per_tick = maxf(puddle.damage_per_tick, damage_per_tick)


func _tick(puddle: EmberPuddle, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target in targets:
		if puddle.position.distance_to(target.position) > puddle.radius_px + target.radius:
			continue
		var hit := AbilityHit.create(target.id, puddle.damage_per_tick)
		hit.is_burn = true
		hit.lifesteal_coefficient = puddle.lifesteal_coefficient
		hits.append(hit)
	return hits
