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
		var fork_index := _find_next(first_index, area, chain_shape.get_jump_radius(config))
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


## Wie ein Zweig springt: wie oft, mit welchem Faktor je Sprung (aus der Form, je Ziel), ab welchem
## Schaden, und ob er ohne neues Ziel erneut einschlägt. Donnerkeil und Gewitterwand springen nicht;
## der Wanderfunke springt bis unter `end_damage`, danach noch `after_end` Mal, höchstens
## `count` Mal, mit Endlosfunke (`rejumps`) auch auf schon getroffene Ziele.
class JumpRun:
	var count: int
	var end_damage: float = 0.0
	var after_end: int = 0
	var rejumps: bool = false
	var shape: ChainShape
	var config: ChainLightningConfig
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
		run.shape = shape
		run.config = config
		run.start_damage = first_damage
		run.repeat_damage = first_hit_damage * config.repeat_damage_percent / 100.0
		run.repeat_growth = shape.get_repeat_growth()
		run.repeats_on_last = repeats
		run.radius_px = shape.get_jump_radius(config)
		var talents := shape.talents
		if talents == null:
			return run
		if not talents.jumps_in_branches():
			run.count = 0
		if talents.is_wandering():
			run.count = talents.wander_max_jumps
			run.end_damage = first_damage * talents.get_wander_end_percent() / 100.0
			run.after_end = shape.extra_jumps
			run.rejumps = talents.rejumps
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
	var after_end := jumps.after_end
	for _jump in jumps.count:
		repeat_damage *= jumps.repeat_growth
		var next := _find_frozen(current, area, jumps.shape)
		if next < 0:
			next = _find_next(current, area, jumps.radius_px)
		if next < 0 and jumps.rejumps:
			next = _find_struck(current, area, jumps.radius_px)
		if next >= 0:
			var factor := jumps.shape.get_jump_factor_onto(next, jumps.config)
			if jumps.shape.conducts_at(current) and jumps.shape.conducts_at(next):
				factor = maxf(factor, 1.0)
			var next_damage := jump_damage * factor
			if next_damage < jumps.end_damage:
				if after_end <= 0:
					break
				after_end -= 1
			jump_damage = next_damage
			links.append(_roll_link(next, area.centers[next], jump_damage, false, stats, rng))
			area.struck[next] = true
			current = next
			continue
		if not jumps.repeats_on_last:
			break
		links.append(_roll_link(current, area.centers[current], repeat_damage, true, stats, rng))
	return links


## Talent Rückschlag (nur im Dungeon): Hat die Hauptkette das erste Ziel verlassen, springt der
## Blitz an ihrem Ende zu ihm zurück und trifft es mit `percent` von `first_hit_damage` (vor Krit,
## eigener Krit-Wurf). Das Glied steht hinter den Sprüngen der Hauptkette, vor den Gabeln; die
## Optik zieht es vom letzten Ziel zurück. Ohne Sprung (auch beim Donnerkeil, der nur im ersten Ziel
## einschlägt) oder mit `percent` 0 nichts.
static func add_return_strike(
	links: Array[SpellImpact],
	first_hit_damage: float,
	percent: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> void:
	var main_end := 1
	while main_end < links.size() and not links[main_end].from_first:
		main_end += 1
	var first := links[0]
	var has_left_first := false
	for index in range(1, main_end):
		has_left_first = has_left_first or links[index].target_index != first.target_index
	if percent <= 0.0 or not has_left_first:
		return
	var damage := first_hit_damage * percent / 100.0
	links.insert(
		main_end, _roll_link(first.target_index, first.position, damage, false, stats, rng)
	)


## Talent Entladung: Der erste Einschlag trifft kritisch (sein Schaden mal `crit_damage`); war er es
## schon, bleibt er.
static func force_first_crit(links: Array[SpellImpact], crit_damage: float) -> void:
	var first := links[0]
	if first.damage_roll.is_crit:
		return
	var roll := DamageRoll.create(first.damage_roll.damage * crit_damage, true)
	links[0] = SpellImpact.create(first.target_index, first.position, roll, first.is_repeat)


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


## Supraleiter: vom eingefrorenen `current` das nächste noch nicht getroffene eingefrorene Ziel,
## ohne Reichweitengrenze; -1 ohne Supraleiter, wenn `current` nicht eingefroren ist oder keines
## mehr da ist.
static func _find_frozen(current: int, area: ChainArea, shape: ChainShape) -> int:
	if not shape.conducts_at(current):
		return -1
	var next := -1
	var next_gap := INF
	for index in area.centers.size():
		if index == current or area.struck.has(index) or not area.jumpable[index]:
			continue
		if not shape.conducts_at(index):
			continue
		var gap := _gap(current, index, area)
		if gap < next_gap:
			next_gap = gap
			next = index
	return next


## Endlosfunke: das nächste schon getroffene Sprungziel außer `current` (Abstand der Kreise), oder
## -1.
static func _find_struck(current: int, area: ChainArea, jump_radius_px: float) -> int:
	var next := -1
	var next_gap := INF
	for index in area.struck:
		if index == current or not area.jumpable[index]:
			continue
		var gap := _gap(current, index, area)
		if gap <= jump_radius_px and gap < next_gap:
			next_gap = gap
			next = index
	return next


static func _gap(from_index: int, to_index: int, area: ChainArea) -> float:
	return (
		area.centers[from_index].distance_to(area.centers[to_index])
		- area.radii[from_index]
		- area.radii[to_index]
	)


## Das nächste noch nicht getroffene Sprungziel (Abstand der Kreise, der Rand zählt mit), oder -1.
static func _find_next(current: int, area: ChainArea, jump_radius_px: float) -> int:
	var next := -1
	var next_gap := INF
	for index in area.centers.size():
		if area.struck.has(index) or not area.jumpable[index]:
			continue
		var gap := _gap(current, index, area)
		if gap <= jump_radius_px and gap < next_gap:
			next_gap = gap
			next = index
	return next
