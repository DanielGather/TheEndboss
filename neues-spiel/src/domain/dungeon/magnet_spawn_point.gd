class_name MagnetSpawnPoint
extends RefCounted
## Wo ein neuer Magnet erscheint (PRD_Magnet_Pickup 2.2), eine reine Entscheidung (Regel 5): ein
## zufälliger Punkt in der Welt ohne den Rand `edge_margin_px`, mit einem Abstand zur Figur zwischen
## Mindest- und Höchstabstand. Per Rejection-Sampling wie `MeteorSpawnPosition`: Der erste Kandidat,
## der passt, gewinnt. Passt keiner, gilt der fernste Kandidat innerhalb des Höchstabstands (dann
## liegt der Magnet zu nah, aber er liegt), und liegt jeder darüber, die Mitte der Welt.
##
## **Würfe:** `pick` würfelt immer alle Versuche vor (zwei Würfe je Versuch, erst x, dann y, 40
## insgesamt), damit ein Aufruf immer gleich viel verbraucht und der Kern (`pick_from_rolls`) mit
## festen Zahlen testbar ist.

## Reiner Algorithmus-Wert (Versuchsbudget), kein Spielwert, wie bei `MeteorSpawnPosition`: Mehr
## kostet nur ein paar Rechenschritte, einmal je Magnet.
const MAX_ATTEMPTS: int = 20


## Ein Spawnpunkt mit Würfen aus `rng`. Die Welt reicht von `origin` bis `origin + world_size`
## (der Spielbereich, `PlayArea`).
static func pick(
	player_position: Vector2,
	world_size: Vector2,
	config: MagnetPickupConfig,
	rng: RandomNumberGenerator,
	origin: Vector2 = Vector2.ZERO
) -> Vector2:
	var rolls: Array[Vector2] = []
	for attempt in MAX_ATTEMPTS:
		var x_roll := rng.randf()
		var y_roll := rng.randf()
		rolls.append(Vector2(x_roll, y_roll))
	return origin + pick_from_rolls(rolls, player_position - origin, world_size, config)


## Der Kern: Jeder Eintrag von `rolls` ist ein Versuch (x und y je 0 bis 1 über die Fläche ohne den
## Rand); es zählen höchstens `MAX_ATTEMPTS`.
static func pick_from_rolls(
	rolls: Array[Vector2], player_position: Vector2, world_size: Vector2, config: MagnetPickupConfig
) -> Vector2:
	var margin := Vector2(config.edge_margin_px, config.edge_margin_px)
	var area := (world_size - margin * 2.0).max(Vector2.ZERO)
	var fallback := world_size / 2.0
	var fallback_distance := -1.0
	for attempt in mini(rolls.size(), MAX_ATTEMPTS):
		var candidate := margin + rolls[attempt] * area
		var distance := candidate.distance_to(player_position)
		if config.has_max_distance() and distance > config.max_distance_from_player_px:
			continue
		if distance >= config.min_distance_from_player_px:
			return candidate
		if distance > fallback_distance:
			fallback = candidate
			fallback_distance = distance
	return fallback
