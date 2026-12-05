class_name ChainLightningForms
extends RefCounted
## Die Formen des Kettenblitzes aus dem vierten Rang seines Talentbaums (PRD Talentbäume der Zauber
## 5, nur im Dungeon), die nicht springen, und was um sie herum wirkt: Donnerkeil (weitere
## Einschläge im ersten Ziel, Hammerschlag, Meisterkarte Weltendonner), Gewitterwand (eine Linie
## durch die Gegner hinter dem Ziel, Breite Front, Meisterkarte Sturmwand) und Überlast. Reine
## Kreis-Mathematik ohne Szene (Regel 10); Ziele sind Mitten und Radien, der Zufall kommt als
## Parameter (Regel 5). Jeder Einschlag würfelt seinen Krit selbst. Der Wanderfunke springt und
## steht deshalb in `ChainShape`/`ChainLightningPath`.


## Donnerkeil: `count` weitere Einschläge im ersten Ziel (`first`), jeder mit `percent` von
## `first_hit_damage` (vor Krit). Mit Hammerschlag hat jeder `crit_step_points` Prozentpunkte
## Krit-Chance mehr als der davor (der erste Einschlag zählt als nullter); ohne Krits
## (`allows_crit` false) nicht.
static func thunderbolt_strikes(
	first: SpellImpact,
	count: int,
	percent: float,
	first_hit_damage: float,
	crit_step_points: float,
	allows_crit: bool,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var strikes: Array[SpellImpact] = []
	var damage := first_hit_damage * percent / 100.0
	for strike_index in count:
		var crit_chance := stats.crit_chance
		if allows_crit:
			crit_chance += (strike_index + 1) * crit_step_points / 100.0
		var roll := FireballDamage.roll_fireball_damage(
			SpellCombatStats.create(damage, crit_chance, stats.crit_damage, 0.0), rng
		)
		strikes.append(SpellImpact.create(first.target_index, first.position, roll, true))
	return strikes


## Gewitterwand: die Gegner auf der Linie von `origin` durch das erste Ziel (`first_index`), deren
## Kreis die Linie der Breite `width_px` berührt, hinter dem Ziel bis `reach_px` von `origin`; mit
## `both_directions` (Sturmwand) die ganze Linie von `reach_px` hinter bis `reach_px` vor
## `origin`. Ziele in `skip` (schon getroffen) zählen nicht. Jeder nimmt `percent` von
## `first_hit_damage`, sortiert entlang der Linie. Liegt das Ziel genau auf `origin`, zeigt die
## Linie nach rechts.
static func wall_strikes(
	first_index: int,
	origin: Vector2,
	centers: Array[Vector2],
	radii: PackedFloat32Array,
	skip: Dictionary[int, bool],
	line: WallLine,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var direction := centers[first_index] - origin
	var unit := Vector2.RIGHT if direction.is_zero_approx() else direction.normalized()
	var first_along := (centers[first_index] - origin).dot(unit)
	var alongs: Array[float] = []
	var indices: Array[int] = []
	for index in centers.size():
		if index == first_index or skip.has(index):
			continue
		var offset := centers[index] - origin
		var along := offset.dot(unit)
		if (offset - unit * along).length() > radii[index] + line.width_px / 2.0:
			continue
		var start := -line.reach_px - radii[index] if line.both_directions else first_along
		if along <= start or along > line.reach_px + radii[index]:
			continue
		var slot := alongs.bsearch(along)
		alongs.insert(slot, along)
		indices.insert(slot, index)
	var strikes: Array[SpellImpact] = []
	var link_stats := SpellCombatStats.create(
		line.damage, stats.crit_chance, stats.crit_damage, 0.0
	)
	for index in indices:
		var roll := FireballDamage.roll_fireball_damage(link_stats, rng)
		strikes.append(SpellImpact.create(index, centers[index], roll))
	return strikes


## Die Maße einer Gewitterwand: Schaden je Gegner, Breite, Reichweite und Richtung.
class WallLine:
	var damage: float
	var width_px: float
	var reach_px: float
	var both_directions: bool

	static func create(
		talents: ChainLightningTalents, first_hit_damage: float, reach: float
	) -> WallLine:
		var line := WallLine.new()
		line.damage = first_hit_damage * talents.wall_percent / 100.0
		line.width_px = talents.get_wall_width_px()
		line.reach_px = reach
		line.both_directions = talents.wall_both_directions
		return line


## Weltendonner: Jeder Einschlag der Hauptkette im ersten Ziel (der erste und die des Donnerkeils)
## trifft auch jeden anderen Gegner, dessen Kreis den Umkreis `radius_px` um die Mitte des ersten
## Ziels berührt, mit seinem Schaden vor Krit mal `1 + bonus_percent / 100` (eigener Krit-Wurf).
static func world_thunder_strikes(
	links: Array[SpellImpact],
	centers: Array[Vector2],
	radii: PackedFloat32Array,
	talents: ChainLightningTalents,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var strikes: Array[SpellImpact] = []
	if talents.world_thunder_radius_px <= 0.0 or links.is_empty():
		return strikes
	var first_index := links[0].target_index
	var center := centers[first_index]
	var factor := 1.0 + talents.world_thunder_bonus_percent / 100.0
	for link in links:
		if link.from_first or link.target_index != first_index:
			continue
		var damage := get_damage_before_crit(link, stats.crit_damage) * factor
		var link_stats := SpellCombatStats.create(damage, stats.crit_chance, stats.crit_damage, 0.0)
		for index in centers.size():
			var gap := center.distance_to(centers[index]) - radii[index]
			if index == first_index or gap > talents.world_thunder_radius_px:
				continue
			var roll := FireballDamage.roll_fireball_damage(link_stats, rng)
			strikes.append(SpellImpact.create(index, centers[index], roll, true))
	return strikes


## Überlast: der Faktor auf jeden Treffer eines Wurfs mit diesen Gliedern (1 ohne das Talent oder
## wenn er mehr als `overload_max_targets` verschiedene Gegner trifft).
static func get_overload_factor(links: Array[SpellImpact], talents: ChainLightningTalents) -> float:
	if talents.overload_percent <= 0.0:
		return 1.0
	var targets: Dictionary[int, bool] = {}
	for link in links:
		targets[link.target_index] = true
	if targets.size() > talents.overload_max_targets:
		return 1.0
	return 1.0 + talents.overload_percent / 100.0


## Die Glieder mit `factor` mal ihrem Schaden (Krit bleibt Krit, Gabeln bleiben Gabeln).
static func scale_links(links: Array[SpellImpact], factor: float) -> void:
	for index in links.size():
		var link := links[index]
		var roll := DamageRoll.create(link.damage_roll.damage * factor, link.damage_roll.is_crit)
		var scaled := SpellImpact.create(link.target_index, link.position, roll, link.is_repeat)
		scaled.from_first = link.from_first
		links[index] = scaled


## Der Schaden eines Einschlags vor seinem Krit.
static func get_damage_before_crit(link: SpellImpact, crit_damage: float) -> float:
	if link.damage_roll.is_crit and crit_damage > 0.0:
		return link.damage_roll.damage / crit_damage
	return link.damage_roll.damage


## Die Wartezeit jedes Glieds beim Wanderfunken: je Schritt im Zweig `step_ms` mehr (der erste
## Einschlag und jede Gabel sofort, der Rückschlag einen Schritt nach dem letzten Sprung). Ohne
## Wanderfunke (`step_ms` 0) alle sofort.
static func get_link_delays(links: Array[SpellImpact], step_ms: float) -> PackedFloat32Array:
	var delays := PackedFloat32Array()
	var depth := 0
	for index in links.size():
		depth = 0 if index == 0 or links[index].from_first else depth + 1
		delays.append(depth * step_ms)
	return delays
