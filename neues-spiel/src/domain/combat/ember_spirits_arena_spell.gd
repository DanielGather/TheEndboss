class_name EmberSpiritsArenaSpell
extends InstantArenaSpell
## Die Glutgeister als Start-Zauber im Boss-Kampf (PRD Zauber, Auslöser, Runenwörter 4.3): Die
## Geister schweben um die Figur und greifen im gemeinsamen Takt von selbst Boss und Diener im
## Umkreis `arena_range_px` an (der nächste zuerst, wie im Dungeon verteilt). Sitzt die Figur im
## Käfig des Bosses, greifen sie die Käfigwand an. Wird `fire` gehalten (Befehl), stoßen alle auf
## das Ziel am Mauszeiger, gleich welcher Art und wie weit (Siegel, Kristalle, Anker, Ketten
## eingeschlossen), und machen dort `command_damage_bonus_percent` mehr Schaden; zeigt der
## Mauszeiger auf kein Ziel, halten sie inne (etwa vor dem Spiegelschild des Archivars).
##
## Die Figur zaubert selbst nicht (`strike` trifft nichts); die Geister handeln über `lead`. Jeder
## Stoß ist ein Treffer, ein Angriffstakt ein Wurf (Aderlass und Meisterschaften zählt der
## `PlayerSpellcaster` über `take_started_casts`). Für Boss-Mechaniken je Treffer (Spiegelschild,
## Laternen, Siegel, Kristalle) zählt wie beim Glutstrahl nur der erste Stoß je Angriffstakt; die
## übrigen sind Effekt-Treffer (`SpellImpact.is_repeat`) mit vollem Schaden und Lebensraub. Die
## Features der Runen und Schlüsselknoten
## (`BossFireballBoost`: Schaden samt Preis von Rudel, Abklingzeit als Takt, Element, Rudel,
## Opferglut) gelten wie beim Feuerball; Blinkfeuer macht ganze Angriffstakte kritisch, jeder
## Angriffstakt gibt einen Stapel der Seelenernte (wie die Boss-Mechaniken nur der erste Stoß).
## Explosionen der Opferglut sind Effekt-Treffer (`SpellImpact.is_repeat`). Die Geister verlassen
## die Arena nie (kein Fehlschuss). Der Seelenrufer (PRD 4.8, `CompanionShape`) wie im Dungeon:
## schnellerer Takt, mehr Umkreis, schnellere Neubildung, Wiederkehr und Erbe (Durchbohren trifft
## die nächsten Boss-Ziele um das Ziel, Glutbersten lässt jeden Stoß explodieren; beides
## Effekt-Treffer). Die Explosionen wachsen mit dem Flächen-Faktor
## (`BossFireballBoost.area_factor`). Zustand eines Kampfs.

## Ziele, die die Geister von selbst angreifen (dazu die Käfigwand, in der die Figur sitzt).
const AUTO_KINDS: Array[CombatTarget.Kind] = [CombatTarget.Kind.BOSS, CombatTarget.Kind.ADD]

var _config: EmberSpiritsConfig
var _pack: EmberSpiritPack = EmberSpiritPack.new()
var _started_casts: int = 0
var _strike_points: PackedVector2Array = PackedVector2Array()
var _burst_points: PackedVector2Array = PackedVector2Array()


## `boost` aus den Runen und Schlüsselknoten, mit dem Element der Glutgeister als Grundlage.
static func create(config: EmberSpiritsConfig, boost: BossFireballBoost) -> EmberSpiritsArenaSpell:
	var spell := EmberSpiritsArenaSpell.new()
	spell._config = config
	spell._use_boost(boost)
	return spell


## Der Angriffstakt in Sekunden, vor der Verringerung.
func get_base_cooldown_s() -> float:
	return _config.base_cooldown_ms / 1000.0


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.EMBER_SPIRITS


## Wie viele Geister: die der Config plus Rudel, Seelenrufer und Erbe, höchstens `max_spirits`.
func get_spirit_count() -> int:
	return _boost.companion_shape.get_spirit_count(_config.spirit_count, _config.max_spirits)


## Die Figur zaubert nicht; die Geister handeln über `lead`.
func strike(
	_origin: Vector2,
	_aim_point: Vector2,
	_targets: Array[CombatTarget],
	_stats: SpellCombatStats,
	_rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	return [] as Array[SpellImpact]


## Ein Frame der Geister um die Figur `body_center` mit den Werten aus den Endwerten: die Stöße
## eines Angriffstakts (`target_index` zeigt in `targets`) und die Explosionen der Opferglut.
## `is_commanded`: `fire` wird gehalten, die Geister greifen das Ziel am Mauszeiger `aim_point` an.
func lead(
	delta_ms: float,
	body_center: Vector2,
	aim_point: Vector2,
	is_commanded: bool,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var chosen := _find_auto_targets(body_center, targets)
	var command_factor := 1.0
	if is_commanded and not _is_caged(body_center, targets):
		var commanded := _find_commanded(aim_point, targets)
		chosen.clear()
		if commanded >= 0:
			chosen.append(commanded)
		command_factor += _config.command_damage_bonus_percent / 100.0
	var shape := _boost.companion_shape
	var step := _pack.advance(
		delta_ms,
		get_spirit_count(),
		shape.get_lifetime_ms(_config.lifetime_ms),
		shape.get_reform_ms(_config.reform_ms),
		shape.get_attack_interval_ms(get_cooldown_duration_ms(stats.cooldown_reduction)),
		not chosen.is_empty()
	)
	var impacts: Array[SpellImpact] = []
	var is_forced := false
	if step.is_attack():
		_started_casts += 1
		is_forced = _blink_crits.take_shot()
	var boosted := _boost.apply_to_stats(stats, is_forced)
	var hit_damage := (
		boosted.damage * _config.base_damage_factor * _soul_harvest.get_damage_factor()
	)
	for slot in step.striking.size():
		var index := chosen[slot % chosen.size()]
		var center := targets[index].hitbox.center
		var impact := _roll_impact(index, center, hit_damage * command_factor, boosted, rng)
		impact.is_repeat = slot > 0
		impacts.append(impact)
		_strike_points.append(center)
		impacts.append_array(
			SpellImpact.claim_meter_all(
				_inherited_impacts(index, targets, hit_damage * command_factor, boosted, rng),
				_meter_source(DamageMeterSource.PART_INHERIT)
			)
		)
	# Seelenernte wie die Boss-Mechaniken: ein Stapel je Angriffstakt (der erste Stoß), nicht je Stoß.
	_harvest(mini(1, step.striking.size()))
	for _spirit in step.burned_out:
		var burst_center := (
			targets[chosen[0]].hitbox.center if not chosen.is_empty() else body_center
		)
		for burst in shape.get_burnout_bursts():
			impacts.append_array(
				SpellImpact.claim_meter_all(
					_burst(
						burst_center,
						targets,
						hit_damage * burst.x,
						burst.y * _boost.area_factor,
						boosted,
						rng
					),
					_meter_source(DamageMeterSource.PART_BURST)
				)
			)
	return SpellImpact.claim_meter_all(impacts, _meter_source(DamageMeterSource.PART_DIRECT))


## Die Zeile der Glutgeister im Damage-Meter mit dem Teil `part_id` (Stoß, Erbe, Explosion).
static func _meter_source(part_id: StringName) -> DamageMeterSource:
	return DamageMeterSource.create(DamageMeterSource.OWNER_EMBER_SPIRITS, part_id)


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


## Die Ziele, die die Geister von selbst angreifen: die Käfigwand, wenn die Figur darin sitzt, sonst
## Boss und Diener im Umkreis `arena_range_px`, der nächste zuerst.
func _find_auto_targets(body_center: Vector2, targets: Array[CombatTarget]) -> Array[int]:
	var cage := _find_cage(body_center, targets)
	if cage >= 0:
		return [cage] as Array[int]
	var found: Array[int] = []
	for index in targets.size():
		var target := targets[index]
		if not AUTO_KINDS.has(target.kind):
			continue
		var gap := body_center.distance_to(target.hitbox.center) - target.hitbox.radius
		if gap <= _boost.companion_shape.get_range_px(_config.arena_range_px):
			found.append(index)
	found.sort_custom(
		func(a: int, b: int) -> bool:
			return (
				body_center.distance_squared_to(targets[a].hitbox.center)
				< body_center.distance_squared_to(targets[b].hitbox.center)
			)
	)
	return found


## Das Ziel des Befehls: das Ziel, dessen Rand dem Mauszeiger am nächsten ist, höchstens
## `command_pick_radius_px` daneben (nie eine Käfigwand); -1 = keins.
func _find_commanded(aim_point: Vector2, targets: Array[CombatTarget]) -> int:
	var best := -1
	var best_gap := _config.command_pick_radius_px
	for index in targets.size():
		var target := targets[index]
		if target.kind == CombatTarget.Kind.CAGE:
			continue
		var gap := maxf(0.0, aim_point.distance_to(target.hitbox.center) - target.hitbox.radius)
		if gap <= best_gap:
			best = index
			best_gap = gap
	return best


func _is_caged(body_center: Vector2, targets: Array[CombatTarget]) -> bool:
	return _find_cage(body_center, targets) >= 0


## Die Käfigwand, in der die Figur sitzt; -1 = keine.
static func _find_cage(body_center: Vector2, targets: Array[CombatTarget]) -> int:
	for index in targets.size():
		var cage := targets[index]
		if cage.kind != CombatTarget.Kind.CAGE:
			continue
		var limit := cage.hitbox.radius + ChainLightningArenaSpell.CAGE_RIM_TOLERANCE_PX
		if body_center.distance_to(cage.hitbox.center) <= limit:
			return index
	return -1


## Erbe: Durchbohren trifft die nächsten Boss-Ziele um das Ziel `index` mit vollem Stoß, Glutbersten
## alle anderen im Umkreis mit seinem Anteil; alles Effekt-Treffer.
func _inherited_impacts(
	index: int,
	targets: Array[CombatTarget],
	hit_damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var shape := _boost.companion_shape
	var impacts: Array[SpellImpact] = []
	var center := targets[index].hitbox.center
	if shape.strike_pierce > 0:
		var others: Array[int] = []
		for other in targets.size():
			if other != index and AUTO_KINDS.has(targets[other].kind):
				others.append(other)
		others.sort_custom(
			func(a: int, b: int) -> bool:
				return (
					center.distance_squared_to(targets[a].hitbox.center)
					< center.distance_squared_to(targets[b].hitbox.center)
				)
		)
		for other: int in others.slice(0, shape.strike_pierce):
			var impact := _roll_impact(other, targets[other].hitbox.center, hit_damage, stats, rng)
			impact.is_repeat = true
			impacts.append(impact)
	if shape.strike_burst_radius_px > 0.0:
		var radius := shape.strike_burst_radius_px * _boost.area_factor
		var damage := hit_damage * shape.strike_burst_multiplier
		impacts.append_array(_burst(center, targets, damage, radius, stats, rng, index))
	return impacts


## Eine Explosion um `center` (Opferglut, Wiederkehr, Glutbersten über Erbe): Boss und Diener, deren
## Rand im Umkreis `radius` liegt, außer `except_index`, je ein Effekt-Treffer mit eigenem
## Krit-Wurf.
func _burst(
	center: Vector2,
	targets: Array[CombatTarget],
	damage: float,
	radius: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator,
	except_index: int = -1
) -> Array[SpellImpact]:
	_burst_points.append(center)
	var impacts: Array[SpellImpact] = []
	for index in targets.size():
		var target := targets[index]
		if not AUTO_KINDS.has(target.kind) or index == except_index:
			continue
		if center.distance_to(target.hitbox.center) > radius + target.hitbox.radius:
			continue
		var impact := _roll_impact(index, target.hitbox.center, damage, stats, rng)
		impact.is_repeat = true
		impacts.append(impact)
	return impacts


static func _roll_impact(
	target_index: int,
	at: Vector2,
	damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> SpellImpact:
	var roll := FireballDamage.roll_fireball_damage(
		SpellCombatStats.create(damage, stats.crit_chance, stats.crit_damage, 0.0), rng
	)
	return SpellImpact.create(target_index, at, roll)
