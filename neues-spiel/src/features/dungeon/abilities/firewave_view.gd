class_name FirewaveView
extends Node2D
## Die Ringe der Feuerwelle (`spawnRing` und `advanceRings` in FirewaveController.ts in TheIdle): je
## Puls ein Ring um die Figur mit dem Radius des Pulses, der über `fade_duration_ms` ausblendet und
## dabei um `ring_growth` wächst. Nur Optik: Wen der Puls trifft, entscheidet `AreaPulseAbility`,
## schon im Moment des Pulses. Die Zeit gibt die Welt (`advance`, gedeckeltes Delta).

## Farbe, Dicke, Deckkraft, Ausblenden und Wachstum des Rings.
@export var config: FirewaveConfig

var _rings: Array[FirewaveRing] = []


## Ein neuer Ring für diesen Puls.
func show_pulse(pulse: AreaPulse) -> void:
	_rings.append(FirewaveRing.create(pulse.center, pulse.radius))
	queue_redraw()


## Lässt die Ringe altern; ausgeblendete verschwinden.
func advance(delta_ms: float) -> void:
	if _rings.is_empty():
		return
	var remaining: Array[FirewaveRing] = []
	for ring in _rings:
		ring.age_ms += delta_ms
		if ring.age_ms < config.fade_duration_ms:
			remaining.append(ring)
	_rings = remaining
	queue_redraw()


func get_ring_count() -> int:
	return _rings.size()


## Fortschritt des Ausblendens eines Rings, 0 (neu) bis 1 (weg).
func get_ring_progress(ring_index: int) -> float:
	if config.fade_duration_ms <= 0:
		return 1.0
	return clampf(_rings[ring_index].age_ms / config.fade_duration_ms, 0.0, 1.0)


## Die Farbe eines Rings (Deckkraft: `ring_alpha` mal 1 minus Fortschritt).
func get_ring_color(ring_index: int) -> Color:
	var color := config.color
	color.a = config.ring_alpha * (1.0 - get_ring_progress(ring_index))
	return color


## Der Faktor, um den ein Ring gewachsen ist (Radius und Strich).
func get_ring_scale(ring_index: int) -> float:
	return 1.0 + get_ring_progress(ring_index) * config.ring_growth


func _draw() -> void:
	for ring_index in _rings.size():
		var ring := _rings[ring_index]
		var ring_scale := get_ring_scale(ring_index)
		draw_arc(
			ring.center,
			ring.radius * ring_scale,
			0.0,
			TAU,
			96,
			get_ring_color(ring_index),
			config.ring_thickness_px * ring_scale,
			true
		)
