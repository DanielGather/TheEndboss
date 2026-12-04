class_name ChainLightningArenaSpell
extends ArenaSpell
## Der Kettenblitz als Start-Zauber im Boss-Kampf (PRD Kettenblitz/Pulsschlag 5.1): Er trifft
## sofort das erste Ziel auf der Linie von der Stabspitze zum Mauszeiger (Breite `aim_width_px`,
## bis `arena_range_px`); ohne Ziel auf der Linie geht der Wurf ins Leere, die Abklingzeit läuft
## trotzdem. Danach springt er zu Adds und anderen Zielen im Umkreis; für jeden Sprung ohne neues
## Ziel schlägt er noch einmal im selben Ziel ein. Er verlässt die Arena nie (kein Fehlschuss, der
## Warlock heilt sich nicht an ihm).
##
## Sitzt die Figur im Käfig des Boss (Knochengefängnis), trifft der Blitz die Käfigwand, ohne zu
## springen, wie der Feuerball. Die Features der Schlüsselknoten und Runen (`BossFireballBoost`:
## Schaden, Abklingzeit, Salve, Blinkfeuer, Seelenernte je Treffer, Element) gelten wie beim
## Feuerball; Geschoss-Features (Tempo, weitere Geschosse, Durchschlag, Explosion) nicht. Zustand
## eines Kampfs.

## Spielraum der Rechnung, wenn die Stabspitze genau auf der Käfigwand sitzt (`launch_at` setzt sie
## im Käfig höchstens auf den Rand); kein Spielwert.
const CAGE_RIM_TOLERANCE_PX: float = 0.01

var _config: ChainLightningConfig
var _boost: BossFireballBoost
var _cooldown: AbilityCooldown = AbilityCooldown.new()
## Der Schussrhythmus (gleichmäßig oder die Salve eines Stabs).
var _pattern: CastPattern = CastPattern.new()
var _blink_crits: BlinkCritShots = BlinkCritShots.create(0)
var _soul_harvest: SoulHarvestStacks = SoulHarvestStacks.create(null)


## `boost` aus den Runen und Schlüsselknoten, mit dem Element des Kettenblitzes als Grundlage.
static func create(
	config: ChainLightningConfig, boost: BossFireballBoost
) -> ChainLightningArenaSpell:
	var spell := ChainLightningArenaSpell.new()
	spell._config = config
	spell._boost = boost
	spell._blink_crits = BlinkCritShots.create(boost.crit_shots_after_blink)
	spell._soul_harvest = SoulHarvestStacks.create(boost.soul_harvest)
	return spell


func can_cast() -> bool:
	return _cooldown.is_ready()


func start_cooldown(cooldown_reduction: float) -> void:
	_cooldown.start_ms(
		_pattern.next_cooldown_ms(
			get_cooldown_duration_ms(cooldown_reduction),
			_boost.volley_shots,
			_boost.volley_interval_ms
		)
	)


func get_cooldown() -> AbilityCooldown:
	return _cooldown


func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return (
		Cooldown.calculate_cooldown_ms(get_base_cooldown_s(), cooldown_reduction)
		* _boost.cooldown_multiplier
	)


func get_base_cooldown_s() -> float:
	return _config.base_cooldown_ms / 1000.0


func get_boost() -> BossFireballBoost:
	return _boost


func on_blink() -> void:
	_blink_crits.on_blink()


func advance(delta_ms: float) -> void:
	_cooldown.tick(delta_ms)
	_soul_harvest.advance(delta_ms)


## Ein Wurf von der Stabspitze `origin` zum Zielpunkt `aim_point` mit den Werten aus den Endwerten
## (`stats`, Regel 9). Gibt die Glieder zurück (`target_index` zeigt in `targets`); leer, wenn die
## Linie nichts berührt. Jeder Treffer gibt einen Stapel der Seelenernte.
func strike(
	origin: Vector2,
	aim_point: Vector2,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[ChainLightningLink]:
	var boosted := _boost.apply_to_stats(stats, _blink_crits.take_shot())
	var first_damage := (
		boosted.damage * _config.base_damage_factor * _soul_harvest.get_damage_factor()
	)
	var direction := aim_point - origin
	var links := _strike_cage(origin, direction, targets, first_damage, boosted, rng)
	if links.is_empty():
		links = _strike_line(origin, direction, targets, first_damage, boosted, rng)
	_soul_harvest.add(links.size())
	return links


## Sitzt die Figur in einem Käfig, trifft der Blitz dessen Wand in Zielrichtung (ein Glied).
func _strike_cage(
	origin: Vector2,
	direction: Vector2,
	targets: Array[CombatTarget],
	first_damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[ChainLightningLink]:
	var links: Array[ChainLightningLink] = []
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
		links.append(ChainLightningLink.create(index, wall, roll))
		return links
	return links


## Das erste Ziel auf der Linie, dann die Sprünge (nie zur Käfigwand), ohne neues Ziel erneut.
func _strike_line(
	origin: Vector2,
	direction: Vector2,
	targets: Array[CombatTarget],
	first_damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[ChainLightningLink]:
	var centers: Array[Vector2] = []
	var radii := PackedFloat32Array()
	var jumpable: Array[bool] = []
	for target in targets:
		centers.append(target.hitbox.center)
		radii.append(target.hitbox.radius)
		jumpable.append(target.kind != CombatTarget.Kind.CAGE)
	var first_index := ChainLightningPath.find_first_on_line(
		origin, direction, _config.arena_range_px, _config.aim_width_px, centers, radii
	)
	if first_index < 0 or not jumpable[first_index]:
		return [] as Array[ChainLightningLink]
	var links := ChainLightningPath.link_chain(
		first_index, centers, radii, jumpable, first_damage, _config, true, stats, rng
	)
	return _on_rims(links, origin, targets)


## Die Einschläge auf dem Rand der Ziele, jeweils auf der Seite, von der der Blitz kommt (die Bosse
## richten danach z. B. das Aufleuchten ihres Schilds aus); ein erneuter Einschlag am selben Punkt.
static func _on_rims(
	links: Array[ChainLightningLink], origin: Vector2, targets: Array[CombatTarget]
) -> Array[ChainLightningLink]:
	var placed: Array[ChainLightningLink] = []
	var from := origin
	for link in links:
		var hitbox := targets[link.target_index].hitbox
		var rim := hitbox.center + (from - hitbox.center).normalized() * hitbox.radius
		placed.append(
			ChainLightningLink.create(link.target_index, rim, link.damage_roll, link.is_repeat)
		)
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
