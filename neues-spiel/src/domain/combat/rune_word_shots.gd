class_name RuneWordShots
extends RefCounted
## Die Zusatzregeln der Runenwörter an Geschossen (PRD Zauber, Auslöser, Runenwörter 6.3,
## Etappe 13), im Dungeon (`DungeonFireballShots`) und im Boss-Kampf (`BossFireballVolley`) gleich:
## Sonnenrad (die Geschosse des Rings fliegen eine Spirale), Jägerinstinkt (nach jedem Durchschlag
## ein neues Ziel und mehr Schaden) und Querschläger (beim ersten Abprallen teilt sich das
## Geschoss). Wintergrab trägt die Explosion selbst (`FireballFlight.explosion_chill_fill`). Reine
## Vektor-Mathematik ohne Szene (Regel 10).


## Gibt einem eben abgeschossenen Geschoss die Wörter seines Zaubers mit; `chill_fill` ist die feste
## Kälte seiner Explosion (Wintergrab: im Dungeon Kälte, im Boss-Kampf die Frostleiste).
static func apply_to(flight: FireballFlight, words: RuneWordShape, chill_fill: float) -> void:
	flight.rune_words = words
	flight.explosion_chill_fill = chill_fill


## Sonnenrad: Ein Geschoss des Rings, das an `origin` startet, fliegt eine Spirale um `origin` und
## durchschlägt mehr. Ohne das Wort nichts.
static func start_spiral(flight: FireballFlight, origin: Vector2) -> void:
	var words := flight.rune_words
	if words == null or not words.has_spiral():
		return
	flight.spiral_origin = origin
	flight.pierce_hits_remaining += words.spiral_extra_pierce


## Sonnenrad: Die Flugrichtung hält den Winkel der Spirale zur Richtung weg von ihrer Mitte; das
## Tempo bleibt. Vor jedem Schritt des Geschosses. Auf dem Rückweg (Bumerang) fliegt es zur Figur;
## nach einem Abprallen oder einem neuen Ziel (Jägerinstinkt) ist die Spirale vorbei.
static func steer(flight: FireballFlight) -> void:
	if flight.spiral_origin == Vector2.INF or flight.is_returning:
		return
	var outward := flight.position - flight.spiral_origin
	if outward.is_zero_approx():
		return
	var angle := deg_to_rad(flight.rune_words.spiral_angle_deg)
	flight.velocity = outward.normalized().rotated(angle) * flight.velocity.length()


## Jägerinstinkt im Dungeon: Das Geschoss hat eben durchschlagen; es macht mehr Schaden und dreht
## sofort zum nächsten Gegner, den es noch nicht getroffen hat (keiner: es fliegt weiter).
static func hunt_in_crowd(flight: FireballFlight, enemies: Array[TargetCandidate]) -> void:
	if not _hunts(flight):
		return
	_add_hunt_damage(flight)
	var nearest := INF
	var point := Vector2.INF
	for enemy in enemies:
		if flight.has_struck(enemy.id):
			continue
		var distance := flight.position.distance_to(enemy.position) - enemy.radius
		if distance < nearest:
			nearest = distance
			point = enemy.position
	_aim_at(flight, point)


## Jägerinstinkt im Boss-Kampf: wie im Dungeon; neue Ziele sind nur der Boss und seine Diener.
static func hunt_in_arena(flight: FireballFlight, targets: Array[CombatTarget]) -> void:
	if not _hunts(flight):
		return
	_add_hunt_damage(flight)
	var nearest := INF
	var point := Vector2.INF
	for target in targets:
		if target.kind != CombatTarget.Kind.BOSS and target.kind != CombatTarget.Kind.ADD:
			continue
		if flight.has_struck(str(target.target_id)):
			continue
		var distance := flight.position.distance_to(target.hitbox.center) - target.hitbox.radius
		if distance < nearest:
			nearest = distance
			point = target.hitbox.center
	_aim_at(flight, point)


## Das Geschoss ist eben abgeprallt: Eine Spirale (Sonnenrad) endet, sonst drehte sie es wieder
## hinaus. Querschläger: Beim ersten Abprallen teilt es sich; die Teile fliegen gefächert um seine
## neue Richtung, mit seinem Schaden und allem, was es trägt; verfehlt ein Teil, ist das kein
## eigener Fehlschuss (Warlock-Heilung, Fehlschuss-Zähler). Gibt die neuen Teile zurück (das
## Geschoss selbst ist das erste); ohne das Wort oder schon geteilt keine.
static func split_on_bounce(flight: FireballFlight) -> Array[FireballFlight]:
	flight.spiral_origin = Vector2.INF
	var parts: Array[FireballFlight] = []
	var words := flight.rune_words
	if words == null or words.split_copies <= 0 or flight.has_split:
		return parts
	flight.has_split = true
	var spread := deg_to_rad(words.split_spread_deg)
	var first_angle := -spread * words.split_copies / 2.0
	var velocity := flight.velocity
	flight.velocity = velocity.rotated(first_angle)
	for part_index in range(1, words.split_copies + 1):
		var part := _copy(flight)
		part.is_split_part = true
		part.velocity = velocity.rotated(first_angle + spread * part_index)
		parts.append(part)
	return parts


static func _hunts(flight: FireballFlight) -> bool:
	return flight.rune_words != null and flight.rune_words.hunt_damage_percent > 0.0


## Der Zuschlag wächst je Durchschlag um denselben Anteil des Grundschadens (sie addieren sich).
static func _add_hunt_damage(flight: FireballFlight) -> void:
	var share := flight.rune_words.hunt_damage_percent / 100.0
	var before := 1.0 + share * flight.hunt_pierces
	flight.hunt_pierces += 1
	var after := 1.0 + share * flight.hunt_pierces
	flight.damage_roll = flight.damage_roll.with_damage(flight.damage_roll.damage * after / before)


## Dreht die Flugrichtung auf den Punkt (eine Spirale endet); das Tempo bleibt. `Vector2.INF` =
## kein Ziel.
static func _aim_at(flight: FireballFlight, point: Vector2) -> void:
	if point == Vector2.INF or point.is_equal_approx(flight.position):
		return
	flight.spiral_origin = Vector2.INF
	flight.velocity = (point - flight.position).normalized() * flight.velocity.length()


## Eine Kopie des Geschosses mit allen Werten (auch den getroffenen Zielen, damit kein Teil ein Ziel
## ein zweites Mal trifft, das das Geschoss schon traf).
static func _copy(flight: FireballFlight) -> FireballFlight:
	var copy := FireballFlight.new()
	for property: Dictionary in flight.get_property_list():
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var property_value: Variant = flight.get(property["name"])
		if property_value is Dictionary or property_value is Array:
			property_value = property_value.duplicate()
		copy.set(property["name"], property_value)
	return copy
