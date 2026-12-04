class_name RuneMineField
extends RefCounted
## Die liegenden Runenminen (PRD Zauber, Auslöser, Runenwörter 4.4), im Dungeon
## (`RuneMineStartSpell`) und im Boss-Kampf (`RuneMineArenaSpell`) gleich. Reine Zeit und
## Kreis-Mathematik: Wen eine Explosion trifft und wie hart, entscheidet der Zauber; hier steht,
## welche Minen liegen, wann sie scharf sind und welche in einem Bild zünden.
##
## - Über die Höchstzahl hinaus zündet beim Legen die älteste, scharf oder nicht.
## - Eine scharfe Mine zündet, sobald ein Trefferkreis ihren Kontaktkreis berührt; mit Zündschnur
##   (Boss-Kampf) zündet sie spätestens nach deren Zeit von selbst.
## - Kettenzündung (`TrapShape`): Eine explodierende Mine zündet alle Minen in ihrem Umkreis, scharf
##   oder nicht; die zünden wieder weiter. Jede so gezündete trägt `is_chained`.
## Zustand eines Laufs bzw. Kampfs.

var _mines: Array[RuneMine] = []


## Legt `mine`. Lägen damit mehr als `max_mines`, zündet vorher die älteste (mit Kette unter den
## liegenden; die neue zündet sie nicht mit). Gibt die gezündeten Minen zurück (meist keine).
func lay(mine: RuneMine, max_mines: int, trap: TrapShape) -> Array[RuneMine]:
	var detonated: Array[RuneMine] = []
	while not _mines.is_empty() and _mines.size() >= max_mines:
		detonated.append_array(_detonate(_mines[0], trap))
	_mines.append(mine)
	return detonated


## Ein Bild (das gedeckelte Delta): Die Minen altern; zünden, was berührt wird oder seine Zündschnur
## (`fuse_ms`, 0 = keine) hinter sich hat, samt Kette. `bodies` sind die Trefferkreise, die eine
## Mine zünden dürfen. Gibt die gezündeten Minen in der Reihenfolge ihrer Explosion zurück.
func advance(
	delta_ms: float,
	arm_ms: float,
	fuse_ms: float,
	trigger_radius_px: float,
	bodies: Array[CircleHitbox],
	trap: TrapShape
) -> Array[RuneMine]:
	for mine in _mines:
		mine.age_ms += delta_ms
	var detonated: Array[RuneMine] = []
	for mine: RuneMine in _mines.duplicate():
		if not _mines.has(mine):
			continue
		var is_fused: bool = fuse_ms > 0.0 and mine.age_ms >= fuse_ms
		var is_touched: bool = (
			mine.is_armed(arm_ms) and _is_touched(mine, trigger_radius_px, bodies)
		)
		if is_fused or is_touched:
			detonated.append_array(_detonate(mine, trap))
	return detonated


## Die liegenden Minen, die älteste zuerst (für die Anzeige).
func get_mines() -> Array[RuneMine]:
	return _mines


## Zündet `first` und mit Kettenzündung alle Minen in ihrem Umkreis (und deren Umkreis); nimmt sie
## vom Boden.
func _detonate(first: RuneMine, trap: TrapShape) -> Array[RuneMine]:
	_mines.erase(first)
	var detonated: Array[RuneMine] = [first]
	var index := 0
	while index < detonated.size() and trap.has_chain_fuse():
		var center := detonated[index].position
		for other: RuneMine in _mines.duplicate():
			if other.position.distance_to(center) <= trap.chain_radius_px:
				other.is_chained = true
				_mines.erase(other)
				detonated.append(other)
		index += 1
	return detonated


static func _is_touched(
	mine: RuneMine, trigger_radius_px: float, bodies: Array[CircleHitbox]
) -> bool:
	for body in bodies:
		if mine.position.distance_to(body.center) <= trigger_radius_px + body.radius:
			return true
	return false
