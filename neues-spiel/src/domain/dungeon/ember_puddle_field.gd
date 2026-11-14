class_name EmberPuddleField
extends RefCounted
## Die Feuerpfützen eines Laufs (Feuerball-Talent "Glutsamen", PRD Feuerball-Talentbaum 5, neu):
## Jeder direkte Treffer des Feuerballs hinterlässt eine Pfütze, die eine Zeit lang in festen Takten
## jedem Gegner in ihr einen Anteil des Treffers als Schaden macht. Über `max_puddles` hinaus geht
## die älteste. Zustand eines Laufs; die Ansicht liest `get_puddles`.

var _puddles: Array[EmberPuddle] = []


## Legt eine Pfütze an `puddle_position` für einen Treffer mit `hit_damage` (Werte aus den
## Talenten).
func spawn(puddle_position: Vector2, hit_damage: float, talents: FireballTalents) -> void:
	var spec := talents.ember_seed
	var puddle := EmberPuddle.new()
	puddle.position = puddle_position
	puddle.radius_px = spec.radius_px
	puddle.duration_ms = spec.duration_ms
	puddle.remaining_ms = spec.duration_ms
	puddle.tick_ms = spec.tick_ms
	puddle.until_next_tick_ms = spec.tick_ms
	puddle.damage_per_tick = hit_damage * spec.damage_percent / 100.0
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
