class_name EmberBeamBeacon
extends RefCounted
## Die kreisenden Strahlen des Leuchtfeuers (Glutstrahl-Form, PRD Talentbäume der Zauber 7.2): wohin
## sie zeigen und wen sie in einem Bild überstreichen, jeden Gegner höchstens einmal je Runde und
## Strahl. Zustand eines Laufs; den Schaden macht der `EmberBeamStartSpell`.

## Ein Strahl trifft denselben Gegner erst nach so viel einer Runde wieder: „höchstens einmal je
## Runde“ mit Spielraum für Gegner, die ihm entgegenlaufen. Kein Spielwert, sondern die Bedeutung
## des Worts.
const LOCKOUT_SHARE: float = 0.75

## Wohin der erste Strahl zeigt (Bogenmaß); die übrigen gleichmäßig verteilt.
var _angle: float = 0.0
var _elapsed_ms: float = 0.0
## Wann ein Strahl einen Gegner zuletzt traf: "Strahl:Gegner" → `_elapsed_ms`.
var _last_hit_ms: Dictionary[String, float] = {}


## Dreht die Strahlen ein Bild weiter (eine Runde in `round_ms`) und gibt die Gegner zurück, die sie
## dabei überstreichen (einer, den zwei Strahlen treffen, zweimal).
func sweep(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	range_px: float,
	round_ms: float,
	beam_count: int
) -> Array[TargetCandidate]:
	var turn := TAU * delta_ms / maxf(1.0, round_ms)
	var lockout_ms := round_ms * LOCKOUT_SHARE
	_elapsed_ms += delta_ms
	_forget_before(_elapsed_ms - lockout_ms)
	var swept: Array[TargetCandidate] = []
	for beam_index in beam_count:
		var start := _angle + TAU * beam_index / beam_count
		for enemy in enemies:
			var key := "%d:%s" % [beam_index, enemy.id]
			if _last_hit_ms.has(key):
				continue
			if EmberBeamForms.is_swept(origin, enemy, range_px, start, turn):
				_last_hit_ms[key] = _elapsed_ms
				swept.append(enemy)
	_angle = fposmod(_angle + turn, TAU)
	return swept


## Wohin die Strahlen zeigen (Bogenmaß), für die Anzeige.
func get_angles(beam_count: int) -> PackedFloat32Array:
	var angles := PackedFloat32Array()
	for beam_index in beam_count:
		angles.append(_angle + TAU * beam_index / beam_count)
	return angles


func _forget_before(time_ms: float) -> void:
	for key: String in _last_hit_ms.keys():
		if _last_hit_ms[key] <= time_ms:
			_last_hit_ms.erase(key)
