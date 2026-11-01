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

var _spawn_cooldown: AbilityCooldown = AbilityCooldown.new()
var _zones: Array[HazardZone] = []
var _next_zone_id: int = 1


## Ein Schritt (das gedeckelte Delta): erst ein fälliger Schwung, dann vergeht die Zeit aller
## Meteore (ein neuer schon in diesem Schritt), dann treffen die eingeschlagenen. Gibt die Treffer
## zurück.
func advance(
	delta_ms: float,
	stats: MeteorShowerStats,
	config: MeteorShowerConfig,
	player_position: Vector2,
	world_size: Vector2,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	_spawn_cooldown.tick(delta_ms)
	if _spawn_cooldown.is_ready() and _zones.size() < config.max_concurrent_strikes:
		_spawn_cooldown.start_ms(stats.spawn_interval_ms)
		_spawn_volley(stats, config, player_position, world_size, rng)
	_zones = HazardZone.tick_all(_zones, delta_ms)

	var hits: Array[AbilityHit] = []
	for zone_index in _zones.size():
		var zone := _zones[zone_index]
		if zone.state != HazardZone.State.ACTIVE or zone.has_hit:
			continue
		_zones[zone_index] = zone.with_hit()
		var combat_stats := FireballCombatStats.create(
			stats.damage_per_strike, stats.crit_chance, stats.crit_damage, 0.0
		)
		var damage_roll := FireballDamage.roll_fireball_damage(combat_stats, rng)
		for target_id in Targeting.find_enemies_in_radius(zone.position, enemies, zone.radius):
			hits.append(AbilityHit.create(target_id, damage_roll.damage))
	return hits


## Der laufende Takt bis zum nächsten Schwung (nur lesen; für die Anzeige der Abklingzeit).
func get_cooldown() -> AbilityCooldown:
	return _spawn_cooldown


## Die Meteore (Warnung und Einschlag), in der Reihenfolge ihres Erscheinens.
func get_zones() -> Array[HazardZone]:
	return _zones.duplicate()


func _spawn_volley(
	stats: MeteorShowerStats,
	config: MeteorShowerConfig,
	player_position: Vector2,
	world_size: Vector2,
	rng: RandomNumberGenerator
) -> void:
	# Schon platzierte Meteore dieses Schwungs zählen für die Überlappung der nächsten mit.
	var occupied: Array[CircleHitbox] = []
	for zone in _zones:
		occupied.append(CircleHitbox.create(zone.position, zone.radius))
	for strike_index in stats.strikes_per_spawn:
		var place := MeteorSpawnPosition.find_valid(
			player_position,
			config.spawn_radius_around_player_px,
			stats.radius_px,
			world_size,
			occupied,
			config.max_overlap_fraction,
			rng
		)
		occupied.append(CircleHitbox.create(place, stats.radius_px))
		_zones.append(
			HazardZone.create_warning(
				_next_zone_id,
				place,
				stats.radius_px,
				config.warning_duration_ms,
				config.active_duration_ms
			)
		)
		_next_zone_id += 1
