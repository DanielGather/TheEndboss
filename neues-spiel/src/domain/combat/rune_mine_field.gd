class_name RuneMineField
extends RefCounted
## Die liegenden Runenminen (PRD Zauber, Auslöser, Runenwörter 4.4), im Dungeon
## (`RuneMineStartSpell`) und im Boss-Kampf (`RuneMineArenaSpell`) gleich. Reine Zeit und
## Kreis-Mathematik: Wen eine Explosion trifft und wie hart, entscheidet der Zauber; hier steht,
## welche Minen liegen, wann sie scharf sind und welche in einem Bild zünden.
##
## - Über die Höchstzahl hinaus zündet beim Legen die älteste, scharf oder nicht. Die Höchstzahl
##   gilt je Gruppe (`RuneMine.group`, die Talente der Runenmine legen kleine Minen mit eigener).
## - Eine scharfe Mine zündet, sobald ein Trefferkreis ihren Kontaktkreis berührt; mit Zündschnur
##   (Boss-Kampf) zündet sie spätestens nach deren Zeit von selbst.
## - Kettenzündung (`TrapShape`): Eine explodierende Mine zündet alle Minen in ihrem Umkreis, scharf
##   oder nicht; die zünden wieder weiter. Jede so gezündete trägt `is_chained`.
## Zustand eines Laufs bzw. Kampfs.

var _mines: Array[RuneMine] = []


## Legt `mine`. Lägen damit mehr als `max_mines` ihrer Gruppe, zündet vorher die älteste der Gruppe
## (mit Kette unter den liegenden; die neue zündet sie nicht mit). Gibt die gezündeten Minen zurück
## (meist keine).
func lay(mine: RuneMine, max_mines: int, trap: TrapShape) -> Array[RuneMine]:
	var detonated: Array[RuneMine] = []
	var same_group := _of_group(mine.group)
	while not same_group.is_empty() and same_group.size() >= max_mines:
		detonated.append_array(_detonate(same_group[0], trap))
		same_group = _of_group(mine.group)
	_mines.append(mine)
	return detonated


## Zündet `mine` jetzt (samt Kette), wenn sie noch liegt (Fernzünder der Runenmine). Gibt die
## gezündeten Minen zurück.
func detonate(mine: RuneMine, trap: TrapShape) -> Array[RuneMine]:
	if not _mines.has(mine):
		return [] as Array[RuneMine]
	return _detonate(mine, trap)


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
		if mine.is_armed(arm_ms):
			mine.touched_by = _find_toucher(mine, trigger_radius_px, bodies)
		if is_fused or mine.touched_by >= 0:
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


func _of_group(group: int) -> Array[RuneMine]:
	var members: Array[RuneMine] = []
	for mine in _mines:
		if mine.group == group:
			members.append(mine)
	return members


## Der Index des ersten Trefferkreises, der den Kontaktkreis berührt; -1 = keiner.
static func _find_toucher(
	mine: RuneMine, trigger_radius_px: float, bodies: Array[CircleHitbox]
) -> int:
	for index in bodies.size():
		var body := bodies[index]
		if mine.position.distance_to(body.center) <= trigger_radius_px + body.radius:
			return index
	return -1
