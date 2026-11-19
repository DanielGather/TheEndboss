class_name LootPickup
extends RefCounted
## Ein aufhebbares Objekt am Boden (`ActiveExpOrb` und `ActiveItemDrop` in ExpOrbController.ts und
## ItemDropController.ts in TheIdle, beide gleich bewegt): springt beim Erscheinen auf einen
## Landepunkt (Pop), schwebt dort, und sobald die Figur im Aufnahmeradius der RUHEPOSITION steht,
## zieht es zu ihr (Magnet). Es zählt erst als eingesammelt, wenn es sie wirklich erreicht hat
## (PRD 6.5: "EXP wird beim Erreichen gutgeschrieben, nicht schon beim Betreten des
## Pickup-Radius"). Der Magnet (PRD_Magnet_Pickup) zieht es mit `force_magnet` sofort zur Figur,
## egal wie weit sie weg ist. Die Mathematik steht in `LootMotion`. Zustand eines Laufs, nie im
## Spielstand.

enum State { POP, IDLE, MAGNET }

var state: State = State.POP
## Wo es erschienen ist (Ort des Todes).
var origin: Vector2
## Ruheposition nach dem Sprung; das Schweben verschiebt nur das Bild.
var rest_position: Vector2
## Phase des Schwebens (zufällig je Objekt, damit nicht alle im Gleichtakt wippen).
var bob_phase: float
## Wo das Bild gerade ist (der Magnet zieht von hier aus).
var display_position: Vector2

var _age_ms: float = 0.0
var _magnet_speed: float = 0.0
## Faktor auf Beschleunigung und Höchsttempo des Zugs (der Magnet zieht schneller), 1 = normal.
var _magnet_speed_factor: float = 1.0


## Ein neues Objekt an `spawn_position`: Landepunkt im Umkreis `landing_spread_px` (je Achse ein
## Wurf, erst x, dann y) und die Phase des Schwebens (ein Wurf), wie in der Referenz.
static func spawn(
	spawn_position: Vector2, motion: LootMotionConfig, rng: RandomNumberGenerator
) -> LootPickup:
	var pickup := LootPickup.new()
	pickup.origin = spawn_position
	var landing_x := (rng.randf() * 2.0 - 1.0) * motion.landing_spread_px
	var landing_y := (rng.randf() * 2.0 - 1.0) * motion.landing_spread_px
	pickup.rest_position = spawn_position + Vector2(landing_x, landing_y)
	pickup.bob_phase = rng.randf() * TAU
	pickup.display_position = spawn_position
	return pickup


## Ein Schritt (das gedeckelte Delta). Gibt `true` zurück, wenn es die Figur jetzt erreicht hat.
func advance(
	delta_ms: float, player_position: Vector2, pickup_radius: float, motion: LootMotionConfig
) -> bool:
	_age_ms += delta_ms
	if state == State.POP:
		display_position = LootMotion.get_pop_position(
			_age_ms, motion.pop_duration_ms, motion.pop_arc_height_px, origin, rest_position
		)
		if LootMotion.is_pop_done(_age_ms, motion.pop_duration_ms):
			state = State.IDLE
			_age_ms = 0.0
		return false

	if state == State.IDLE:
		if rest_position.distance_to(player_position) > pickup_radius:
			var bob := LootMotion.get_bob_offset(
				_age_ms, motion.bob_amplitude_px, motion.bob_period_ms, bob_phase
			)
			display_position = rest_position + Vector2(0.0, bob)
			return false
		state = State.MAGNET
		_magnet_speed = 0.0

	var step := LootMotion.magnet_step(
		display_position,
		_magnet_speed,
		player_position,
		motion.magnet_acceleration * _magnet_speed_factor,
		motion.magnet_max_speed * _magnet_speed_factor,
		motion.magnet_reach_distance_px,
		delta_ms / 1000.0
	)
	_magnet_speed = step.speed
	display_position = step.position
	return step.reached


## Zieht sofort zur Figur (der Magnet, PRD_Magnet_Pickup 2.2), auch mitten im Pop-Sprung: Der Zug
## beginnt an der Stelle des Bildes, aus dem Stand (vor dem Zug ist `_magnet_speed` immer 0). Was
## schon zieht, behält sein Tempo. `speed_factor` multipliziert Beschleunigung und Höchsttempo des
## Zugs. Eingesammelt ist es weiter erst, wenn `advance` das Erreichen meldet.
func force_magnet(speed_factor: float) -> void:
	_magnet_speed_factor = speed_factor
	state = State.MAGNET


func get_display_position() -> Vector2:
	return display_position


## Die Größe des Bildes relativ zu normal: Im Magnet schrumpft es auf den letzten Pixeln
## (1 minus Anteil mal `shrink_fraction`; der Anteil sagt, wie weit es in die Reichweite
## eingedrungen ist).
func get_scale_factor(player_position: Vector2, motion: LootMotionConfig) -> float:
	if state != State.MAGNET:
		return 1.0
	var distance := display_position.distance_to(player_position)
	var shrink := 1.0 - minf(1.0, distance / motion.magnet_reach_distance_px)
	return 1.0 - shrink * motion.shrink_fraction
