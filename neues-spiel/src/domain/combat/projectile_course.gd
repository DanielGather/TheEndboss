class_name ProjectileCourse
extends RefCounted
## Was die Geschoss-Runen an der Bahn der Geschosse ändern (PRD Kettenblitz/Pulsschlag 6,
## Etappe 7), im Dungeon und im Boss-Kampf gleich: Abprallen am Rand (Abpraller) und Lenken zum
## nächsten Ziel (Zielsuche). Beides ändert nur Bahnen; kein Treffer löst etwas Neues aus. Die Summe
## der Effekte (`AbilityEffectTally`) füllt das Objekt, `apply_to` gibt es jedem Geschoss beim
## Abschuss mit. Reine Kreis- und Vektor-Mathematik ohne Szene (Regel 10).

## Wie oft ein Geschoss vom Rand abprallt, statt zu verschwinden (Abpraller); 0 = nie.
var bounces: int = 0
## Abzug vom Schaden je Abprall in Prozent; er nimmt seinen Anteil vom übrigen Schaden.
var bounce_damage_loss_percent: float = 0.0
## Wie weit ein Geschoss je Sekunde zum Ziel dreht, in Grad (Zielsuche); 0 = fliegt gerade.
var seek_turn_deg_per_s: float = 0.0


## Gibt einem eben abgeschossenen Geschoss Abpraller und Zielsuche mit.
func apply_to(flight: FireballFlight) -> void:
	flight.bounces_remaining = bounces
	flight.bounce_damage_factor = 1.0 - bounce_damage_loss_percent / 100.0
	flight.seek_turn_deg_per_s = seek_turn_deg_per_s


## Abpraller: Hat das Geschoss den Bereich `area` verlassen, fliegt es weiter nach außen und darf es
## noch abprallen, kehrt es an der Kante um (Einfallswinkel = Ausfallswinkel), liegt wieder im
## Bereich und macht weniger Schaden. Fliegt es schon nach innen (der mitlaufende Bereich des
## Friedhofs hat es überholt), prallt es nicht ab. Gibt zurück, ob es abgeprallt ist.
static func bounce(flight: FireballFlight, area: Rect2) -> bool:
	if flight.bounces_remaining <= 0:
		return false
	var bounced := false
	var velocity := flight.velocity
	if (
		(flight.position.x < area.position.x and velocity.x < 0.0)
		or (flight.position.x > area.end.x and velocity.x > 0.0)
	):
		flight.velocity.x = -velocity.x
		bounced = true
	if (
		(flight.position.y < area.position.y and velocity.y < 0.0)
		or (flight.position.y > area.end.y and velocity.y > 0.0)
	):
		flight.velocity.y = -velocity.y
		bounced = true
	if not bounced:
		return false
	flight.position = flight.position.clamp(area.position, area.end)
	flight.bounces_remaining -= 1
	flight.damage_roll = DamageRoll.create(
		flight.damage_roll.damage * flight.bounce_damage_factor, flight.damage_roll.is_crit
	)
	return true


## Zielsuche im Dungeon: dreht das Geschoss in dieser Zeit ein Stück zum nächsten Gegner vor ihm,
## den es noch nicht getroffen hat. Ohne Zielsuche, auf dem Rückweg (Bumerang) und als Splitter
## fliegt es gerade.
static func seek_in_crowd(
	flight: FireballFlight, enemies: Array[TargetCandidate], delta_ms: float
) -> void:
	if flight.seek_turn_deg_per_s <= 0.0 or flight.is_returning or flight.is_shard():
		return
	var nearest := INF
	var target_position := Vector2.INF
	for enemy in enemies:
		if flight.has_struck(enemy.id) or not _is_ahead(flight, enemy.position):
			continue
		var distance := flight.position.distance_to(enemy.position) - enemy.radius
		if distance < nearest:
			nearest = distance
			target_position = enemy.position
	_turn_toward(flight, target_position, delta_ms)


## Zielsuche im Boss-Kampf: wie im Dungeon, aber nie zur Käfigwand und nie zu Siegeln und
## Kristallen des Archivars (dort zählt die Reihenfolge; ein falsches Ziel bestraft den Spieler).
## Die trifft nur, wer auf sie zielt.
static func seek_in_arena(
	flight: FireballFlight, targets: Array[CombatTarget], delta_ms: float
) -> void:
	if flight.seek_turn_deg_per_s <= 0.0 or _flies_at_puzzle(flight, targets):
		return
	var nearest := INF
	var target_position := Vector2.INF
	for target in targets:
		if not _is_seekable(target) or flight.has_struck(str(target.target_id)):
			continue
		if not _is_ahead(flight, target.hitbox.center):
			continue
		var distance := flight.position.distance_to(target.hitbox.center) - target.hitbox.radius
		if distance < nearest:
			nearest = distance
			target_position = target.hitbox.center
	_turn_toward(flight, target_position, delta_ms)


## Fliegt das Geschoss geradeaus auf ein noch nicht getroffenes Siegel oder einen Kristall zu? Dann
## hat der Spieler darauf gezielt, und die Zielsuche lenkt es nicht zum Boss daneben ab.
static func _flies_at_puzzle(flight: FireballFlight, targets: Array[CombatTarget]) -> bool:
	var direction := flight.velocity.normalized()
	for target in targets:
		var is_puzzle := [CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL].has(target.kind)
		if not is_puzzle or flight.has_struck(str(target.target_id)):
			continue
		var to_target := target.hitbox.center - flight.position
		if (
			direction.dot(to_target) > 0.0
			and absf(direction.cross(to_target)) <= target.hitbox.radius
		):
			return true
	return false


## Ziele, zu denen die Zielsuche im Boss-Kampf lenkt.
static func _is_seekable(target: CombatTarget) -> bool:
	return not [CombatTarget.Kind.CAGE, CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL].has(
		target.kind
	)


## Liegt der Punkt vor dem Geschoss (höchstens 90 Grad neben der Flugrichtung)? Ein Geschoss kehrt
## für ein Ziel hinter sich nicht um.
static func _is_ahead(flight: FireballFlight, point: Vector2) -> bool:
	return flight.velocity.dot(point - flight.position) > 0.0


## Dreht die Flugrichtung höchstens um `seek_turn_deg_per_s` mal die Zeit zum Punkt; das Tempo
## bleibt. `Vector2.INF` = kein Ziel.
static func _turn_toward(flight: FireballFlight, point: Vector2, delta_ms: float) -> void:
	if point == Vector2.INF or point.is_equal_approx(flight.position):
		return
	var max_turn := deg_to_rad(flight.seek_turn_deg_per_s) * delta_ms / 1000.0
	var wanted := flight.velocity.angle_to(point - flight.position)
	flight.velocity = flight.velocity.rotated(clampf(wanted, -max_turn, max_turn))
