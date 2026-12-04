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


## Die Glieder ab dem Ziel `first_index`: der erste Einschlag, dann bis zu
## `ChainShape.get_jump_count` Sprünge zum nächsten noch nicht getroffenen Ziel, dessen Kreis
## höchstens `jump_radius_px` vom Kreis des zuletzt getroffenen entfernt ist (`jumpable` false: nie
## ein Sprungziel). Ohne neues Ziel endet die Kette, mit `repeats_on_last` schlägt der Blitz
## stattdessen für jeden übrigen Sprung erneut im zuletzt getroffenen Ziel ein. `stats` geben
## Krit-Chance und Krit-Faktor.
##
## Mit den Ketten-Runen (`shape`, `null` = ohne): Gabeln treffen am ersten Einschlag die nächsten
## Ziele daneben (im Sprung-Umkreis) mit dem Schaden des ersten Treffers und springen danach jede
## für sich weiter; mit `repeats_on_last` schlägt eine Gabel ohne Ziel erneut im ersten ein. Kein
## Ziel wird von zwei Zweigen getroffen. Reihenfolge der Glieder: erster Einschlag, seine Sprünge,
## dann je Gabel ihr Einschlag (`SpellImpact.from_first`) und ihre Sprünge.
static func link_chain(
	first_index: int,
	centers: Array[Vector2],
	radii: PackedFloat32Array,
	jumpable: Array[bool],
	first_damage: float,
	config: ChainLightningConfig,
	repeats_on_last: bool,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator,
	shape: ChainShape = null
) -> Array[SpellImpact]:
	var chain_shape := shape if shape != null else ChainShape.new()
	var area := ChainArea.new()
	area.centers = centers
	area.radii = radii
	area.jumpable = jumpable
	area.struck[first_index] = true
	var first_hit_damage := first_damage * chain_shape.get_first_hit_factor()
	var fork_indices: Array[int] = []
	for _fork in chain_shape.fork_count:
		var fork_index := _find_next(first_index, area, config.jump_radius_px)
		fork_indices.append(fork_index)
		if fork_index >= 0:
			area.struck[fork_index] = true
	var links: Array[SpellImpact] = [
		_roll_link(first_index, centers[first_index], first_hit_damage, false, stats, rng)
	]
	var jumps := JumpRun.create(
		chain_shape, config, first_damage, first_hit_damage, repeats_on_last
	)
	links.append_array(_jump_from(first_index, area, jumps, stats, rng))
	for fork_index in fork_indices:
		if fork_index < 0:
			if repeats_on_last:
				var repeat_damage := first_hit_damage * config.repeat_damage_percent / 100.0
				links.append(
					_roll_link(first_index, centers[first_index], repeat_damage, true, stats, rng)
				)
			continue
		var fork := _roll_link(fork_index, centers[fork_index], first_hit_damage, false, stats, rng)
		fork.from_first = true
		links.append(fork)
		links.append_array(_jump_from(fork_index, area, jumps, stats, rng))
	return links


## Die Ziele eines Wurfs und welche schon getroffen sind (alle Zweige teilen sie).
class ChainArea:
	var centers: Array[Vector2] = []
	var radii: PackedFloat32Array = PackedFloat32Array()
	var jumpable: Array[bool] = []
	var struck: Dictionary[int, bool] = {}


## Wie ein Zweig springt: wie oft, mit welchem Faktor je Sprung, ab welchem Schaden, und ob er ohne
## neues Ziel erneut einschlägt.
class JumpRun:
	var count: int
	var factor: float
	var start_damage: float
	var repeat_damage: float
	var repeat_growth: float
	var repeats_on_last: bool
	var radius_px: float

	static func create(
		shape: ChainShape,
		config: ChainLightningConfig,
		first_damage: float,
		first_hit_damage: float,
		repeats: bool
	) -> JumpRun:
		var run := JumpRun.new()
		run.count = shape.get_jump_count(config)
		run.factor = shape.get_jump_factor(config)
		run.start_damage = first_damage
		run.repeat_damage = first_hit_damage * config.repeat_damage_percent / 100.0
		run.repeat_growth = shape.get_repeat_growth()
		run.repeats_on_last = repeats
		run.radius_px = config.jump_radius_px
		return run


## Die Sprünge eines Zweigs ab dem Ziel `start_index` (sein Einschlag ist schon gewürfelt).
static func _jump_from(
	start_index: int,
	area: ChainArea,
	jumps: JumpRun,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var links: Array[SpellImpact] = []
	var current := start_index
	var jump_damage := jumps.start_damage
	var repeat_damage := jumps.repeat_damage
	for _jump in jumps.count:
		jump_damage *= jumps.factor
		repeat_damage *= jumps.repeat_growth
		var next := _find_next(current, area, jumps.radius_px)
		if next >= 0:
			links.append(_roll_link(next, area.centers[next], jump_damage, false, stats, rng))
			area.struck[next] = true
			current = next
			continue
		if not jumps.repeats_on_last:
			break
		links.append(_roll_link(current, area.centers[current], repeat_damage, true, stats, rng))
	return links


## Ein Glied mit eigenem Krit-Wurf.
static func _roll_link(
	index: int,
	hit_position: Vector2,
	damage: float,
	is_repeat: bool,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> SpellImpact:
	var link_stats := SpellCombatStats.create(damage, stats.crit_chance, stats.crit_damage, 0.0)
	var roll := FireballDamage.roll_fireball_damage(link_stats, rng)
	return SpellImpact.create(index, hit_position, roll, is_repeat)


## Das nächste noch nicht getroffene Sprungziel (Abstand der Kreise, der Rand zählt mit), oder -1.
static func _find_next(current: int, area: ChainArea, jump_radius_px: float) -> int:
	var next := -1
	var next_gap := INF
	for index in area.centers.size():
		if area.struck.has(index) or not area.jumpable[index]:
			continue
		var gap := (
			area.centers[current].distance_to(area.centers[index])
			- area.radii[current]
			- area.radii[index]
		)
		if gap <= jump_radius_px and gap < next_gap:
			next_gap = gap
			next = index
	return next
