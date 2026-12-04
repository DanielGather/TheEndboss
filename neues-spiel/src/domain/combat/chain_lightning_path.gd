class_name ChainLightningPath
extends RefCounted
## Der Weg eines Kettenblitzes (PRD Kettenblitz/Pulsschlag 5.1), für Dungeon und Boss-Kampf gleich:
## das erste Ziel auf einer Linie (Boss-Kampf: zur Maus) und die Sprünge danach, jeweils zum
## nächsten noch nicht getroffenen Ziel im Umkreis. Reine Kreis-Mathematik ohne Szene (Regel 10);
## Ziele sind Mitten und Radien, der Zufall kommt als Parameter (Regel 5).
##
## Schaden: Der erste Treffer hat `first_damage`, jeder Sprung `jump_damage_percent` des vorigen,
## ein erneuter Einschlag `repeat_damage_percent` des ersten – immer vor dem Krit gerechnet, jeder
## Treffer würfelt seinen Krit selbst. Ein Krit macht also nur seinen eigenen Treffer stärker.


## Der Index des ersten Ziels, dessen Kreis die Linie von `origin` in Richtung `direction`
## (Länge `length`, Breite `width`) berührt: das vorderste entlang der Linie. -1 = keins, auch
## ohne Richtung.
static func find_first_on_line(
	origin: Vector2,
	direction: Vector2,
	length: float,
	width: float,
	centers: Array[Vector2],
	radii: PackedFloat32Array
) -> int:
	if direction.is_zero_approx():
		return -1
	var unit := direction.normalized()
	var first_index := -1
	var first_along := INF
	for index in centers.size():
		var offset := centers[index] - origin
		var along := offset.dot(unit)
		var reach := radii[index] + width / 2.0
		if along < -radii[index] or along > length + radii[index]:
			continue
		if (offset - unit * along).length() > reach:
			continue
		if along < first_along:
			first_along = along
			first_index = index
	return first_index


## Die Glieder ab dem Ziel `first_index`: der erste Einschlag, dann bis zu `jump_count` Sprünge
## zum nächsten noch nicht getroffenen Ziel, dessen Kreis höchstens `jump_radius_px` vom Kreis des
## zuletzt getroffenen entfernt ist (`jumpable` false: nie ein Sprungziel). Ohne neues Ziel endet
## die Kette, mit `repeats_on_last` schlägt der Blitz stattdessen für jeden übrigen Sprung erneut
## im zuletzt getroffenen Ziel ein. `stats` geben Krit-Chance und Krit-Faktor.
static func link_chain(
	first_index: int,
	centers: Array[Vector2],
	radii: PackedFloat32Array,
	jumpable: Array[bool],
	first_damage: float,
	config: ChainLightningConfig,
	repeats_on_last: bool,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[ChainLightningLink]:
	var links: Array[ChainLightningLink] = [
		_roll_link(first_index, centers[first_index], first_damage, false, stats, rng)
	]
	var struck: Dictionary[int, bool] = {first_index: true}
	var current := first_index
	var jump_damage := first_damage
	for _jump in config.jump_count:
		var next := _find_next(current, centers, radii, jumpable, struck, config.jump_radius_px)
		if next >= 0:
			jump_damage *= config.jump_damage_percent / 100.0
			links.append(_roll_link(next, centers[next], jump_damage, false, stats, rng))
			struck[next] = true
			current = next
			continue
		if not repeats_on_last:
			break
		var repeat_damage := first_damage * config.repeat_damage_percent / 100.0
		links.append(_roll_link(current, centers[current], repeat_damage, true, stats, rng))
	return links


## Ein Glied mit eigenem Krit-Wurf.
static func _roll_link(
	index: int,
	hit_position: Vector2,
	damage: float,
	is_repeat: bool,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> ChainLightningLink:
	var link_stats := SpellCombatStats.create(damage, stats.crit_chance, stats.crit_damage, 0.0)
	var roll := FireballDamage.roll_fireball_damage(link_stats, rng)
	return ChainLightningLink.create(index, hit_position, roll, is_repeat)


## Das nächste noch nicht getroffene Sprungziel (Abstand der Kreise, der Rand zählt mit), oder -1.
static func _find_next(
	current: int,
	centers: Array[Vector2],
	radii: PackedFloat32Array,
	jumpable: Array[bool],
	struck: Dictionary[int, bool],
	jump_radius_px: float
) -> int:
	var next := -1
	var next_gap := INF
	for index in centers.size():
		if struck.has(index) or not jumpable[index]:
			continue
		var gap := centers[current].distance_to(centers[index]) - radii[current] - radii[index]
		if gap <= jump_radius_px and gap < next_gap:
			next_gap = gap
			next = index
	return next
