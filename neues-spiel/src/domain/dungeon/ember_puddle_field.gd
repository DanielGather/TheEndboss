class_name EmberPuddleField
extends RefCounted
## Die Feuerpfützen eines Laufs (Feuerball-Talent "Glutsamen" und Schweif der Meisterkarte
## "Korona", PRD Feuerball-Talentbaum 5, neu): Eine Pfütze macht eine Zeit lang in festen Takten
## jedem Gegner in ihr einen Anteil des Treffers als Schaden, der sie gelegt hat. Über `max_puddles`
## hinaus geht die älteste. Mit Flächenbrand (Meisterkarte) sind die Pfützen größer, und eine neue,
## die eine liegende berührt, verschmilzt mit ihr: Die Flächen addieren sich (bis zur Obergrenze),
## sie brennt länger, es gilt der stärkere Takt. Zustand eines Laufs; die Ansicht liest
## `get_puddles`.

## Wem die Takte im Damage-Meter gehören (Zeile und Teil, z. B. Feuerball „Feuerpfütze“, Pulsschlag
## „Boden“); die Nachglut ist derselbe Zauber mit dem Teil „Nachglut“. Setzt der Besitzer; `null` =
## nicht zugeordnet. Nur Statistik.
var meter_source: DamageMeterSource = null

var _puddles: Array[EmberPuddle] = []
## Nachglut: je Gegner, wie lange ihn keine Explosion mehr trifft (ms), und wo gerade welche waren.
var _blast_waits_ms: Dictionary[String, float] = {}
var _explosions: Array[Vector2] = []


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
			touching.hit_damage = maxf(touching.hit_damage, hit_damage)
			return
	var puddle := _add(puddle_position, radius, damage_per_tick, spec)
	puddle.hit_damage = hit_damage
	puddle.afterglow = growth.afterglow if growth != null else null


## Legt eine Pfütze mit eigenem Radius an (Lavafeld des Glutkraters: Radius aus dem Meteor; Boden
## der Rune Verweilen: Radius des Pulses; der `radius_px` von `spec` gilt dann nicht). Ohne
## Flächenbrand; `element` ist das Element ihrer Takte. Mit `growth_percent_per_s` (Runenwort
## Weltenherz) wächst sie je Sekunde um diesen Anteil ihres Radius beim Legen.
func spawn_sized(
	puddle_position: Vector2,
	radius_px: float,
	hit_damage: float,
	spec: FirePuddleParams,
	element: Element.Kind = Element.Kind.FIRE,
	growth_percent_per_s: float = 0.0
) -> void:
	var puddle := _add(puddle_position, radius_px, hit_damage * spec.damage_percent / 100.0, spec)
	puddle.element = element
	puddle.growth_px_per_s = radius_px * growth_percent_per_s / 100.0


func _add(
	puddle_position: Vector2, radius: float, damage_per_tick: float, spec: FirePuddleParams
) -> EmberPuddle:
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
	return puddle


## Lässt die Pfützen laufen (das gedeckelte Delta in Millisekunden). Gibt die Treffer der fälligen
## Takte zurück: je Takt jeder Gegner, dessen Kreis die Pfütze berührt.
func advance(delta_ms: float, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var remaining: Array[EmberPuddle] = []
	for target_id: String in _blast_waits_ms.keys():
		_blast_waits_ms[target_id] -= delta_ms
		if _blast_waits_ms[target_id] <= 0.0:
			_blast_waits_ms.erase(target_id)
	for puddle in _puddles:
		var active_ms := minf(delta_ms, puddle.remaining_ms)
		puddle.remaining_ms -= active_ms
		puddle.until_next_tick_ms -= active_ms
		puddle.radius_px += puddle.growth_px_per_s * active_ms / 1000.0
		while puddle.until_next_tick_ms <= 0.0:
			puddle.until_next_tick_ms += puddle.tick_ms
			hits.append_array(_tick(puddle, targets))
		if puddle.remaining_ms > 0.0:
			remaining.append(puddle)
		elif puddle.afterglow != null:
			hits.append_array(_explode(puddle, targets))
	_puddles = remaining
	return hits


## Wo seit dem letzten Aufruf Pfützen explodiert sind (für die Ansicht).
func take_explosions() -> Array[Vector2]:
	var taken := _explosions
	_explosions = []
	return taken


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


## Nachglut: die Explosion einer erloschenen Pfütze an jedem Gegner in ihr, der gerade keine Sperre
## hat.
func _explode(puddle: EmberPuddle, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	_explosions.append(puddle.position)
	var hits: Array[AbilityHit] = []
	for target in targets:
		if _blast_waits_ms.has(target.id):
			continue
		if puddle.position.distance_to(target.position) > puddle.radius_px + target.radius:
			continue
		_blast_waits_ms[target.id] = puddle.afterglow.cooldown_ms
		var hit := AbilityHit.create(
			target.id, puddle.hit_damage * puddle.afterglow.damage_percent / 100.0
		)
		hit.is_burn = true
		hit.element = Element.Kind.FIRE
		hit.lifesteal_coefficient = puddle.afterglow.lifesteal_coefficient
		hit.meter_source = DamageMeterSource.part_of(meter_source, DamageMeterSource.PART_AFTERGLOW)
		hits.append(hit)
	return hits


func _tick(puddle: EmberPuddle, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target in targets:
		if puddle.position.distance_to(target.position) > puddle.radius_px + target.radius:
			continue
		var hit := AbilityHit.create(target.id, puddle.damage_per_tick)
		hit.is_burn = true
		hit.element = puddle.element
		hit.lifesteal_coefficient = puddle.lifesteal_coefficient
		hit.meter_source = meter_source
		hits.append(hit)
	return hits
