class_name LootMotion
extends RefCounted
## Die Bewegung von EXP-Orbs und gedroppten Items (expOrbFx.ts in TheIdle,
## PRD_Dungeon_Visual_Effects 6.5): Pop-Sprung auf einer Parabel, Schweben als Sinus, Magnet-Zug zum
## Spieler mit Beschleunigung und Höchsttempo, und die Entscheidung, ob ein neuer Orb über der
## Obergrenze in den letzten zusammengefasst wird (kein EXP-Verlust). Reine Funktionen (Regel 5);
## die Szene schreibt das Ergebnis nur auf ihr Bild. Aus Phase 9 vorgezogen.


## Wo der Pop-Sprung nach `elapsed_ms` ist (`computeOrbPopPosition`): linear von `from` nach `to`,
## dazu ein Bogen nach oben (`sin(t * PI) * arc_height`). Bei `duration_ms <= 0` sofort am Ziel.
static func get_pop_position(
	elapsed_ms: float, duration_ms: float, arc_height: float, from: Vector2, to: Vector2
) -> Vector2:
	var progress := _pop_progress(elapsed_ms, duration_ms)
	var arc := sin(progress * PI) * arc_height
	return from.lerp(to, progress) - Vector2(0.0, arc)


## Ist der Pop-Sprung fertig (Zielposition erreicht)?
static func is_pop_done(elapsed_ms: float, duration_ms: float) -> bool:
	return _pop_progress(elapsed_ms, duration_ms) >= 1.0


## Der Versatz des Schwebens auf y (`computeOrbBobOffset`); `phase_offset` je Orb zufällig, damit
## nicht alle im Gleichtakt wippen. Bei `period_ms <= 0` immer 0.
static func get_bob_offset(
	elapsed_ms: float, amplitude: float, period_ms: float, phase_offset: float
) -> float:
	if period_ms <= 0.0:
		return 0.0
	return sin(elapsed_ms / period_ms * TAU + phase_offset) * amplitude


## Ein Schritt des Magnet-Zugs (`computeOrbMagnetStep`): innerhalb `reach_distance` ist das Ziel
## erreicht (der Orb springt darauf), sonst beschleunigt er bis höchstens `max_speed` und bewegt
## sich höchstens bis zum Ziel.
static func magnet_step(
	current: Vector2,
	current_speed: float,
	target: Vector2,
	acceleration: float,
	max_speed: float,
	reach_distance: float,
	delta_s: float
) -> MagnetStep:
	var distance := current.distance_to(target)
	if distance <= reach_distance:
		return MagnetStep.create(target, current_speed, true)
	var speed := minf(max_speed, current_speed + acceleration * delta_s)
	var step_length := minf(distance, speed * delta_s)
	return MagnetStep.create(current + current.direction_to(target) * step_length, speed, false)


## Wohin ein neuer Orb zusammengefasst wird (`decideOrbSpawn`): unter der Obergrenze nirgends (-1),
## an ihr in den zuletzt gespawnten (Index `count - 1`). Ohne Orbs nie (dann ist `count - 1` auch
## -1; die Referenz prüft `count === 0` zusätzlich).
static func get_merge_index(current_count: int, max_alive: int) -> int:
	if current_count < max_alive:
		return -1
	return current_count - 1


static func _pop_progress(elapsed_ms: float, duration_ms: float) -> float:
	if duration_ms <= 0.0:
		return 1.0
	return minf(1.0, elapsed_ms / duration_ms)
