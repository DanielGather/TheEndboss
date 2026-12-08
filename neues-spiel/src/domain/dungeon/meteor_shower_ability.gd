class_name MeteorShowerAbility
extends RefCounted
## Der Meteorschauer im Lauf (`update` und `spawnStrike` in MeteorShowerController.ts in TheIdle):
## In festen Abständen fällt ein Schwung vorgewarnter Meteore in die Nähe der Figur
## (`MeteorSpawnPosition`: ganz im Bild, nicht zu stark überlappend, auch mit den schon platzierten
## desselben Schwungs). Jeder Meteor ist eine `HazardZone` (Warnung → Einschlag → weg, wie die
## Säulen des Warlock): Beim Einschlag trifft er genau einmal alle Gegner in seinem Radius mit einem
## eigenen Krit-Wurf (ohne Krit-Flag, wie in der Referenz).
##
## `max_concurrent_strikes` entscheidet nur, ob ein NEUER Schwung starten darf (Bremse gegen
## unbegrenztes Anwachsen bei starker Abklingzeit-Verringerung); ein gestarteter Schwung fällt immer
## vollständig. Ist die Obergrenze erreicht, wartet der fällige Schwung. Zustand eines Laufs.

## Die Zeile seiner Lavafelder im Damage-Meter (Teil „Glutkrater“): der Meteorschauer selbst oder
## die Verschmelzung, deren Meteore er wirft (Glutbeben, Weltenbrand). Nur Statistik.
var meter_owner: StringName = DamageMeterSource.OWNER_METEOR_SHOWER

var _spawn_cooldown: AbilityCooldown = AbilityCooldown.new()
var _zones: Array[HazardZone] = []
var _next_zone_id: int = 1
var _lava: EmberPuddleField = EmberPuddleField.new()
var _last_impacts: Array[Vector2] = []


## Ein Schritt (das gedeckelte Delta): erst ein fälliger Schwung, dann vergeht die Zeit aller
## Meteore (ein neuer schon in diesem Schritt), dann treffen die eingeschlagenen. Gibt die Treffer
## zurück. Die Welt reicht von `world_origin` bis `world_origin + world_size` (`PlayArea`).
func advance(
	delta_ms: float,
	stats: MeteorShowerStats,
	config: MeteorShowerConfig,
	player_position: Vector2,
	world_size: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator,
	world_origin: Vector2 = Vector2.ZERO
) -> Array[AbilityHit]:
	_spawn_cooldown.tick(delta_ms)
	if _spawn_cooldown.is_ready() and _zones.size() < config.max_concurrent_strikes:
		_spawn_cooldown.start_ms(stats.spawn_interval_ms)
		var world := Rect2(world_origin, world_size)
		_spawn_volley(stats, config, player_position, world, enemies, rng)
	_zones = HazardZone.tick_all(_zones, delta_ms)

	_lava.meter_source = DamageMeterSource.create(meter_owner, DamageMeterSource.PART_CRATER)
	var hits: Array[AbilityHit] = _lava.advance(delta_ms, enemies)
	_last_impacts.clear()
	for zone_index in _zones.size():
		var zone := _zones[zone_index]
		if zone.state != HazardZone.State.ACTIVE or zone.has_hit:
			continue
		_zones[zone_index] = zone.with_hit()
		_last_impacts.append(zone.position)
		var combat_stats := SpellCombatStats.create(
			stats.damage_per_strike, stats.crit_chance, stats.crit_damage, 0.0
		)
		var damage_roll := FireballDamage.roll_fireball_damage(combat_stats, rng)
		if stats.ember_crater != null:
			var crater := stats.ember_crater
			_lava.spawn_sized(
				zone.position,
				zone.radius * crater.radius_factor,
				stats.lava_hit_damage,
				crater.lava
			)
		for enemy in enemies:
			if zone.position.distance_to(enemy.position) > zone.radius + enemy.radius:
				continue
			var hit := AbilityHit.create(enemy.id, damage_roll.damage)
			hit.area_center = zone.position
			hit.has_area_center = true
			if stats.knockback_px > 0.0:
				hit.push = _push_direction(enemy.position, zone.position, player_position)
				hit.push *= stats.knockback_px
			hits.append(hit)
	return hits


## Der laufende Takt bis zum nächsten Schwung (nur lesen; für die Anzeige der Abklingzeit).
func get_cooldown() -> AbilityCooldown:
	return _spawn_cooldown


## Die Meteore (Warnung und Einschlag), in der Reihenfolge ihres Erscheinens.
func get_zones() -> Array[HazardZone]:
	return _zones.duplicate()


## Die Stellen, an denen im letzten Schritt Meteore eingeschlagen sind (Glutbeben).
func get_last_impacts() -> Array[Vector2]:
	return _last_impacts.duplicate()


## Die brennenden Lavafelder des Glutkraters (leer ohne).
func get_lava() -> Array[EmberPuddle]:
	return _lava.get_puddles()


func _spawn_volley(
	stats: MeteorShowerStats,
	config: MeteorShowerConfig,
	player_position: Vector2,
	world: Rect2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> void:
	if stats.starfall != null:
		_spawn_starfall(stats, config, player_position, world, rng)
		return
	if stats.spawn_ring_outer_px > 0.0:
		for strike_index in stats.strikes_per_spawn:
			var distance := rng.randf_range(stats.spawn_ring_inner_px, stats.spawn_ring_outer_px)
			var place := player_position + Vector2.from_angle(rng.randf() * TAU) * distance
			place = place.clamp(world.position, world.end)
			_add_zone(place, stats, config)
		return
	if stats.targets_densest_group:
		var crowd := CrowdTargeting.find_densest_point(
			enemies, player_position, config.spawn_radius_around_player_px, stats.radius_px
		)
		if crowd != CrowdTargeting.NO_POINT:
			_add_zone(crowd, stats, config)
			return
	# Schon platzierte Meteore dieses Schwungs zählen für die Überlappung der nächsten mit.
	var occupied: Array[CircleHitbox] = []
	for zone in _zones:
		occupied.append(CircleHitbox.create(zone.position, zone.radius))
	for strike_index in stats.strikes_per_spawn:
		var place := MeteorSpawnPosition.find_valid(
			player_position,
			config.spawn_radius_around_player_px,
			stats.radius_px,
			world.size,
			occupied,
			config.max_overlap_fraction,
			rng,
			world.position
		)
		occupied.append(CircleHitbox.create(place, stats.radius_px))
		_add_zone(place, stats, config)


## Sternenregen: ein Raster über den Bereich um die Figur, als Welle von einer zufälligen Seite.
func _spawn_starfall(
	stats: MeteorShowerStats,
	config: MeteorShowerConfig,
	player_position: Vector2,
	world: Rect2,
	rng: RandomNumberGenerator
) -> void:
	var starfall := stats.starfall
	var area := StarfallGrid.build_area(
		player_position, starfall.cover_size_px, world.size, world.position
	)
	var sweep := rng.randi_range(0, StarfallGrid.Sweep.size() - 1) as StarfallGrid.Sweep
	var spacing := stats.radius_px * starfall.grid_spacing_factor
	var jitter := spacing * starfall.position_jitter_fraction
	for point in StarfallGrid.build_points(area, spacing, starfall.max_strikes_per_shower):
		var place := (
			point + Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter))
		)
		var delay_ms := StarfallGrid.get_delay_ms(place, area, sweep, starfall.sweep_duration_ms)
		_add_zone(place, stats, config, delay_ms)


## Weg vom Einschlag; steht der Gegner genau in der Mitte, weg von der Figur (sonst nach rechts).
static func _push_direction(enemy: Vector2, impact: Vector2, player: Vector2) -> Vector2:
	if not enemy.is_equal_approx(impact):
		return (enemy - impact).normalized()
	if not enemy.is_equal_approx(player):
		return (enemy - player).normalized()
	return Vector2.RIGHT


func _add_zone(
	place: Vector2, stats: MeteorShowerStats, config: MeteorShowerConfig, delay_ms: float = 0.0
) -> void:
	_zones.append(
		HazardZone.create_warning(
			_next_zone_id,
			place,
			stats.radius_px,
			stats.warning_duration_ms + delay_ms,
			config.active_duration_ms
		)
	)
	_next_zone_id += 1
