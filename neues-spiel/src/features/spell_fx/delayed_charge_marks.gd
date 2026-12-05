class_name DelayedChargeMarks
extends Node2D
## Die steckenden Geschosse der Rune Zeitzünder (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5),
## im Dungeon (`DungeonFireball`) und im Boss-Kampf (`FireballWeapon`): je Ladung eine glühende
## Kupferglut, die blinkt (kurz vor der Explosion dreimal so oft), und ein Ring, der sich bis zur
## Explosion schließt. Farben und Maße aus dem `ProjectileCourseLook`; „Blitzen verringern“
## halbiert das Blinken. Nur Darstellung: Wann sie explodiert, entscheidet `DelayedBlastCharges`.

## Ecken des Rings (reine Zeichen-Auflösung).
const ARC_POINTS: int = 24
## Ab diesem Anteil der Verzögerung blinkt die Ladung schneller.
const HURRY_SHARE: float = 0.7

var _look: ProjectileCourseLook = null
var _charges: Array[DelayedBlastCharges.Charge] = []
var _time_s: float = 0.0


static func create(look: ProjectileCourseLook) -> DelayedChargeMarks:
	var marks := DelayedChargeMarks.new()
	marks.name = "DelayedChargeMarks"
	marks._look = look if look != null else ProjectileCourseLook.new()
	marks.material = FireballEffectView.additive_material()
	return marks


## Zeigt diese Ladungen (in den Koordinaten des Elternknotens).
func show_charges(charges: Array[DelayedBlastCharges.Charge]) -> void:
	if charges.is_empty() and _charges.is_empty():
		return
	_charges = charges.duplicate()
	queue_redraw()


func get_shown_count() -> int:
	return _charges.size()


func _process(delta: float) -> void:
	_time_s += delta
	if not _charges.is_empty():
		queue_redraw()


func _draw() -> void:
	var blinks := _look.charge_blinks_per_s
	if InterfaceService.is_flashing_reduced():
		blinks /= 2.0
	for charge in _charges:
		var total := (
			charge.flight.rune_course.delayed_blast_ms if charge.flight.rune_course != null else 0.0
		)
		var left := clampf(charge.remaining_ms / total, 0.0, 1.0) if total > 0.0 else 0.0
		var hurry := 3.0 if left < 1.0 - HURRY_SHARE else 1.0
		var blink := 0.65 + 0.35 * sin(_time_s * blinks * hurry * TAU)
		var color := _look.charge_color
		color.a *= blink
		StartSpellFx.draw_glow(self, charge.position, _look.charge_radius_px * 3.0, color)
		draw_circle(charge.position, _look.charge_radius_px * 0.6, color)
		var ring := _look.charge_color
		ring.a *= 0.8
		draw_arc(
			charge.position,
			_look.charge_ring_radius_px,
			-PI / 2.0,
			-PI / 2.0 + TAU * left,
			ARC_POINTS,
			ring,
			2.0,
			true
		)
