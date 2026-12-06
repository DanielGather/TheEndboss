class_name ChainLightningArenaSpell
extends InstantArenaSpell
## Der Kettenblitz als Start-Zauber im Boss-Kampf (PRD Kettenblitz/Pulsschlag 5.1): Er trifft
## sofort das erste Ziel auf der Linie von der Stabspitze zum Mauszeiger (Breite `aim_width_px`,
## bis `arena_range_px`); ohne Ziel auf der Linie geht der Wurf ins Leere, die Abklingzeit läuft
## trotzdem. Danach springt er zu Adds und anderen Zielen im Umkreis; für jeden Sprung ohne neues
## Ziel schlägt er noch einmal im selben Ziel ein.
##
## Sitzt die Figur im Käfig des Boss (Knochengefängnis), trifft der Blitz die Käfigwand, ohne zu
## springen, wie der Feuerball. Abklingzeit, Salve, Blinkfeuer und Seelenernte je Treffer hält
## `InstantArenaSpell`; Geschoss-Features (Tempo, weitere Geschosse, Durchschlag, Explosion) gelten
## nicht. Zustand eines Kampfs.

## Spielraum der Rechnung, wenn die Stabspitze genau auf der Käfigwand sitzt (`launch_at` setzt sie
## im Käfig höchstens auf den Rand); kein Spielwert.
const CAGE_RIM_TOLERANCE_PX: float = 0.01
## Ziele, zu denen der Blitz nie springt oder gabelt (Käfigwand; Siegel und Kristalle des
## Archivars, deren Reihenfolge der Spieler selbst trifft).
const NOT_JUMPABLE: Array[CombatTarget.Kind] = [
	CombatTarget.Kind.CAGE, CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL
]

var _config: ChainLightningConfig


## `boost` aus den Runen und Schlüsselknoten, mit dem Element des Kettenblitzes als Grundlage.
static func create(
	config: ChainLightningConfig, boost: BossFireballBoost
) -> ChainLightningArenaSpell:
	var spell := ChainLightningArenaSpell.new()
	spell._config = config
	spell._use_boost(boost)
	return spell


func get_base_cooldown_s() -> float:
	return _config.base_cooldown_ms / 1000.0


## Ein Wurf von der Stabspitze `origin` zum Zielpunkt `aim_point`: die Glieder der Kette. Jeder
## Treffer gibt einen Stapel der Seelenernte.
func strike(
	origin: Vector2,
	aim_point: Vector2,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var boosted := _take_strike_stats(stats)
	var first_damage := boosted.damage * _config.base_damage_factor
	var direction := aim_point - origin
	var links := _strike_cage(origin, direction, targets, first_damage, boosted, rng)
	if links.is_empty():
		links = _strike_line(origin, direction, targets, first_damage, boosted, rng)
	_harvest(links.size())
	return SpellImpact.claim_meter_all(
		links,
		DamageMeterSource.create(
			DamageMeterSource.OWNER_CHAIN_LIGHTNING, DamageMeterSource.PART_DIRECT
		)
	)


## Sitzt die Figur in einem Käfig, trifft der Blitz dessen Wand in Zielrichtung (ein Glied).
func _strike_cage(
	origin: Vector2,
	direction: Vector2,
	targets: Array[CombatTarget],
	first_damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var links: Array[SpellImpact] = []
	for index in targets.size():
		var cage := targets[index]
		if cage.kind != CombatTarget.Kind.CAGE:
			continue
		if origin.distance_to(cage.hitbox.center) > cage.hitbox.radius + CAGE_RIM_TOLERANCE_PX:
			continue
		var wall := _exit_point(origin, direction, cage.hitbox)
		var roll := FireballDamage.roll_fireball_damage(
			SpellCombatStats.create(first_damage, stats.crit_chance, stats.crit_damage, 0.0), rng
		)
		links.append(SpellImpact.create(index, wall, roll))
		return links
	return links


## Das erste Ziel auf der Linie, dann die Sprünge (nie zur Käfigwand, nie zu Siegeln und Kristallen
## des Archivars: dort zählt die Reihenfolge, sie trifft nur, wer auf sie zielt), ohne neues Ziel
## erneut.
func _strike_line(
	origin: Vector2,
	direction: Vector2,
	targets: Array[CombatTarget],
	first_damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var centers: Array[Vector2] = []
	var radii := PackedFloat32Array()
	var jumpable: Array[bool] = []
	for target in targets:
		centers.append(target.hitbox.center)
		radii.append(target.hitbox.radius)
		jumpable.append(not NOT_JUMPABLE.has(target.kind))
	var first_index := ChainLightningPath.find_first_on_line(
		origin, direction, _config.arena_range_px, _config.aim_width_px, centers, radii
	)
	if first_index < 0 or targets[first_index].kind == CombatTarget.Kind.CAGE:
		return [] as Array[SpellImpact]
	var links := ChainLightningPath.link_chain(
		first_index,
		centers,
		radii,
		jumpable,
		first_damage,
		_config,
		true,
		stats,
		rng,
		_boost.chain_shape
	)
	var placed := _on_rims(links, origin, targets)
	placed.append_array(RuneWordHits.ball_lightning_in_arena(placed, targets, _boost.rune_words))
	return placed


## Die Einschläge auf dem Rand der Ziele, jeweils auf der Seite, von der der Blitz kommt (die Bosse
## richten danach z. B. das Aufleuchten ihres Schilds aus); ein erneuter Einschlag am selben Punkt.
## Eine Gabel (Gabelblitz) kommt vom ersten Einschlag.
static func _on_rims(
	links: Array[SpellImpact], origin: Vector2, targets: Array[CombatTarget]
) -> Array[SpellImpact]:
	var placed: Array[SpellImpact] = []
	var from := origin
	for link in links:
		if link.from_first:
			from = placed[0].position
		var hitbox := targets[link.target_index].hitbox
		var rim := hitbox.center + (from - hitbox.center).normalized() * hitbox.radius
		var impact := SpellImpact.create(link.target_index, rim, link.damage_roll, link.is_repeat)
		impact.from_first = link.from_first
		placed.append(impact)
		from = rim
	return placed


## Wo die Linie von `origin` (im Kreis) in Richtung `direction` den Kreis verlässt; ohne Richtung
## die Mitte des Kreises.
static func _exit_point(origin: Vector2, direction: Vector2, circle: CircleHitbox) -> Vector2:
	if direction.is_zero_approx():
		return circle.center
	var unit := direction.normalized()
	var offset := origin - circle.center
	var along := unit.dot(offset)
	var inside := offset.length_squared() - circle.radius * circle.radius
	return origin + unit * (-along + sqrt(maxf(0.0, along * along - inside)))


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.CHAIN_LIGHTNING
