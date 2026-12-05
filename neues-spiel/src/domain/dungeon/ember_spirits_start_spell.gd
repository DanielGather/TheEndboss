class_name EmberSpiritsStartSpell
extends InstantStartSpell
## Die Glutgeister als Start-Zauber im Dungeon (PRD Zauber, Auslöser, Runenwörter 4.3): Geister
## schweben um die Figur und stoßen im gemeinsamen Takt einzeln auf die nächsten Gegner im Umkreis
## (`stats.range_px`): Geist 1 auf den nächsten, Geist 2 auf den zweitnächsten und so fort; gibt
## es weniger Gegner als Geister, teilen sie sich die Gegner. Jeder Stoß ist ein Treffer mit eigenem
## Krit-Wurf, ein Angriffstakt aller Geister ist ein Wurf (Aderlass, „jeder n-te Wurf“,
## Blinkfeuer). Lebensdauer, Neubildung und Takt zählt das `EmberSpiritPack`.
##
## Die Figur zaubert selbst nicht: `plan_cast` wählt nie ein Ziel, die Geister handeln über
## `lead`. Rudel bringt mehr Geister (höchstens `max_spirits`), Opferglut lässt sie früher
## erlöschen; ein erlöschender Geist stürzt sich dann auf den nächsten Gegner im Umkreis (ohne
## Gegner bleibt er bei der Figur) und explodiert dort. Der Seelenrufer (PRD 4.8,
## `CompanionShape`): schnellerer Takt, mehr Reichweite, schnellere Neubildung, Wiederkehr (eine
## Explosion wie Opferglut, dann sofort zurück) und Erbe (Durchbohren trifft die nächsten Gegner um
## das Ziel mit, Glutbersten lässt jeden Stoß explodieren). Die Explosionen wachsen mit dem
## Flächen-Faktor der Werte (`area_factor`). Zustand eines Laufs.

var _config: EmberSpiritsConfig
var _pack: EmberSpiritPack = EmberSpiritPack.new()
## Würfe (Angriffstakte), die seit dem letzten `take_started_casts` begonnen haben.
var _started_casts: int = 0
## Wohin die Geister in diesem Bild gestoßen sind und wo Geister explodiert sind (für die Anzeige).
var _strike_points: PackedVector2Array = PackedVector2Array()
var _burst_points: PackedVector2Array = PackedVector2Array()


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(
	config: EmberSpiritsConfig, crit_shots_after_blink: int
) -> EmberSpiritsStartSpell:
	var spell := EmberSpiritsStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.EMBER_SPIRITS


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_EMBER_SPIRITS


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.ember_spirits


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_ember_spirits(stats, get_cooldown(), get_spirit_count(stats))


## Wie viele Geister die Figur mit diesen Werten hat: die der Config plus Rudel, Seelenrufer und
## Erbe, höchstens `max_spirits`.
func get_spirit_count(stats: EffectiveAbilityStats) -> int:
	return stats.companion_shape.get_spirit_count(_config.spirit_count, _config.max_spirits)


## Die Figur zaubert nicht; die Geister handeln über `lead`.
func plan_cast(
	_delta_ms: float,
	_origin: Vector2,
	_enemies: Array[TargetCandidate],
	_stats: EffectiveAbilityStats,
	_while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	return null


## Die Figur zaubert nicht; die Geister handeln über `lead`.
func strike(
	_stats: EffectiveAbilityStats,
	_origin: Vector2,
	_first_target_id: String,
	_enemies: Array[TargetCandidate],
	_rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	return [] as Array[AbilityHit]


## Ein Bild der Geister um die Figur `origin`: die Stöße eines Angriffstakts (Takt =
## `stats.cooldown_ms`, mit der Abklingzeitverringerung) und die Explosionen der Opferglut, den
## Glutgeistern zugeordnet, mit dem Element und den Zusatzboni der Werte.
func lead(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var shape := stats.companion_shape
	var in_range := _find_in_range(origin, enemies, shape.get_range_px(stats.range_px))
	var step := _pack.advance(
		delta_ms,
		get_spirit_count(stats),
		shape.get_lifetime_ms(_config.lifetime_ms),
		shape.get_reform_ms(_config.reform_ms),
		shape.get_attack_interval_ms(stats.cooldown_ms),
		not in_range.is_empty()
	)
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	var hit_damage := stats.damage_per_hit * _soul_harvest.get_damage_factor()
	var hits: Array[AbilityHit] = []
	if step.is_attack():
		_started_casts += 1
		var is_forced := _blink_crits.take_shot() and stats.trade_shape.allows_crit()
		var crit_chance := 1.0 if is_forced else stats.crit_chance
		for slot in step.striking.size():
			var target := in_range[slot % in_range.size()]
			hits.append(_roll_hit(target.id, hit_damage, crit_chance, stats, rng))
			_strike_points.append(target.position)
			hits.append_array(_inherited_hits(target, in_range, enemies, hit_damage, stats, rng))
	for _spirit in step.burned_out:
		var center := in_range[0].position if not in_range.is_empty() else origin
		for burst in shape.get_burnout_bursts():
			_burst_points.append(center)
			hits.append_array(
				_burst(
					center, enemies, hit_damage * burst.x, burst.y * stats.area_factor, stats, rng
				)
			)
	return _attribute(hits, stats)


## Wie viele Würfe (Angriffstakte) seit dem letzten Aufruf begonnen haben.
func take_started_casts() -> int:
	var count := _started_casts
	_started_casts = 0
	return count


## Wohin die Geister seit dem letzten Aufruf gestoßen sind (für die Anzeige).
func take_strike_points() -> PackedVector2Array:
	var points := _strike_points
	_strike_points = PackedVector2Array()
	return points


## Wo seit dem letzten Aufruf Geister explodiert sind (Opferglut, für die Anzeige).
func take_burst_points() -> PackedVector2Array:
	var points := _burst_points
	_burst_points = PackedVector2Array()
	return points


## Die Geister und ihre Zeit (für die Anzeige).
func get_pack() -> EmberSpiritPack:
	return _pack


## Erbe: Durchbohren trifft die nächsten Gegner um das Ziel mit vollem Stoß, Glutbersten trifft alle
## anderen im Umkreis des Ziels mit seinem Anteil.
func _inherited_hits(
	target: TargetCandidate,
	in_range: Array[TargetCandidate],
	enemies: Array[TargetCandidate],
	hit_damage: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var shape := stats.companion_shape
	var hits: Array[AbilityHit] = []
	if shape.strike_pierce > 0:
		var others := _find_in_range(target.position, in_range, INF)
		for other: TargetCandidate in others.slice(1, 1 + shape.strike_pierce):
			hits.append(_roll_hit(other.id, hit_damage, stats.crit_chance, stats, rng))
	if shape.strike_burst_radius_px > 0.0:
		var radius := shape.strike_burst_radius_px * stats.area_factor
		for hit in _burst(
			target.position, enemies, hit_damage * shape.strike_burst_multiplier, radius, stats, rng
		):
			if hit.target_id != target.id:
				hits.append(hit)
	return hits


## Eine Explosion um `center`: jeder Gegner im Umkreis ein Treffer mit eigenem Krit-Wurf.
static func _burst(
	center: Vector2,
	enemies: Array[TargetCandidate],
	amount: float,
	radius_px: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for enemy_id in Targeting.find_enemies_in_radius(center, enemies, radius_px):
		hits.append(_roll_hit(enemy_id, amount, stats.crit_chance, stats, rng))
	return hits


## Die Gegner im Umkreis, der nächste zuerst.
static func _find_in_range(
	origin: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> Array[TargetCandidate]:
	var in_range: Array[TargetCandidate] = []
	for enemy in enemies:
		if origin.distance_to(enemy.position) <= range_px:
			in_range.append(enemy)
	in_range.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return origin.distance_squared_to(a.position) < origin.distance_squared_to(b.position)
	)
	return in_range


static func _roll_hit(
	target_id: String,
	damage: float,
	crit_chance: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> AbilityHit:
	var roll := FireballDamage.roll_fireball_damage(
		SpellCombatStats.create(damage, crit_chance, stats.crit_damage, 0.0), rng
	)
	return AbilityHit.create(target_id, roll.damage, roll.is_crit)
