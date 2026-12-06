class_name EmberBeamArenaSpell
extends InstantArenaSpell
## Der Glutstrahl als Start-Zauber im Boss-Kampf (PRD Zauber, Auslöser, Runenwörter 4.2): Solange
## `fire` gehalten wird, geht der Strahl von der Stabspitze zur Maus (höchstens `arena_range_px`
## weit, Breite `aim_width_px`) und trifft das erste Ziel auf der Strecke; sitzt die Figur im Käfig
## des Bosses, die Käfigwand. Takt, Würfe und Aufheizen zählt der `EmberBeamChannel`; Loslassen
## (der `PlayerSpellcaster` ruft `stop`) und ein neues Ziel setzen das Aufheizen zurück. Mit
## Streulicht treffen Nebenstrahlen die nächsten Ziele am Ziel (nie Käfig, Siegel und Kristalle,
## ohne Aufheizen).
##
## Er wirft nicht wie die anderen Zauber (`strike` trifft nichts), sondern brennt über `channel`.
## Die Features der Runen und Schlüsselknoten (`BossFireballBoost`: Schaden, Abklingzeit als Takt,
## Element) gelten wie beim Feuerball; Blinkfeuer macht ganze Würfe (Sekunden) kritisch. Für
## Auslöser je Treffer (Seelenernte, Zusatzboni verderbter Runen, Krit-Glut, Schmelzpunkt) zählt je
## Wurf nur der erste Takt am Ziel; die übrigen Takte und die Nebenstrahlen tragen
## `DamageRoll.is_minor_tick`. Der Strahl verlässt die Arena nie (kein Fehlschuss).
## Zustand eines Kampfs.

## Ziele, auf die sich der Strahl nie aufspaltet (Käfigwand; Siegel und Kristalle des Archivars,
## deren Reihenfolge der Spieler selbst trifft).
const NOT_SPLITTABLE: Array[CombatTarget.Kind] = [
	CombatTarget.Kind.CAGE, CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL
]

var _config: EmberBeamConfig
var _channel: EmberBeamChannel
var _is_forced_cast: bool = false
var _started_casts: int = 0
## Würfe, deren erster Takt am Ziel noch aussteht: Er zählt als Treffer für Boss-Mechaniken (z. B.
## den Spiegelschild des Archivars), alle anderen Takte als Effekt-Treffer
## (`SpellImpact.is_repeat`).
var _unregistered_casts: int = 0
## Wo die Strahlen im letzten Frame endeten (für die Anzeige): erst der Hauptstrahl (am Ziel oder,
## ohne Ziel, am Ende seiner Länge zur Maus), dann die Nebenziele.
var _beam_ends: PackedVector2Array = PackedVector2Array()


## `boost` aus den Runen und Schlüsselknoten, mit dem Element des Glutstrahls als Grundlage.
static func create(config: EmberBeamConfig, boost: BossFireballBoost) -> EmberBeamArenaSpell:
	var spell := EmberBeamArenaSpell.new()
	spell._config = config
	spell._channel = EmberBeamChannel.create(config)
	spell._use_boost(boost)
	return spell


## Der Takt in Sekunden, vor der Verringerung.
func get_base_cooldown_s() -> float:
	return _config.base_cooldown_ms / 1000.0


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.EMBER_BEAM


## Die Länge des Strahls mit den Abzügen der Kanal-Runen.
func get_range() -> float:
	return _config.arena_range_px * _boost.beam_shape.range_factor


## Der Strahl wirft nicht; er brennt über `channel`.
func strike(
	_origin: Vector2,
	_aim_point: Vector2,
	_targets: Array[CombatTarget],
	_stats: SpellCombatStats,
	_rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	return [] as Array[SpellImpact]


## Ein Frame des gehaltenen Strahls von der Stabspitze `origin` zur Maus `aim_point` mit den Werten
## aus den Endwerten: die fälligen Takte als Einschläge (`target_index` zeigt in `targets`; erst der
## am Ziel, dann die an den Nebenzielen). Je Wurf ist nur der erste Takt am Ziel ein Treffer, die
## übrigen sind Wiederholungen (`is_repeat`, wie die erneuten Einschläge des Kettenblitzes): So
## zählen Boss-Mechaniken je Treffer den Strahl so oft wie einen Zauber mit einem Wurf je Sekunde.
## Ohne Ziel auf der Strecke geht der Strahl aus.
func channel(
	delta_ms: float,
	origin: Vector2,
	aim_point: Vector2,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	var target_index := _find_target(origin, aim_point - origin, targets)
	var target_key := str(targets[target_index].target_id) if target_index >= 0 else ""
	var step := _channel.advance(
		delta_ms,
		target_key,
		get_cooldown_duration_ms(stats.cooldown_reduction),
		_boost.beam_shape.get_heat_rate()
	)
	_beam_ends = PackedVector2Array()
	if target_index < 0:
		var direction := aim_point - origin
		if not direction.is_zero_approx():
			_beam_ends.append(origin + direction.normalized() * get_range())
		return impacts
	for _cast in step.started_casts:
		_started_casts += 1
		_unregistered_casts += 1
		_is_forced_cast = _blink_crits.take_shot()
	var boosted := _boost.apply_to_stats(stats, _is_forced_cast)
	var tick_damage := (
		boosted.damage * _config.base_damage_factor * _soul_harvest.get_damage_factor()
	)
	var heat_factor := 1.0 + _channel.get_heat_bonus()
	var splits := _find_splits(target_index, targets, _boost.beam_shape.split_count)
	var hit_point := _entry_point(origin, aim_point - origin, targets[target_index])
	_beam_ends.append(hit_point)
	for split in splits:
		_beam_ends.append(targets[split].hitbox.center)
	var counted := 0
	for _tick in step.tick_count:
		var is_minor := _unregistered_casts <= 0
		var main_damage := tick_damage * heat_factor
		impacts.append(_roll_impact(target_index, hit_point, main_damage, boosted, rng, is_minor))
		if not is_minor:
			counted += 1
		_unregistered_casts = maxi(0, _unregistered_casts - 1)
		for split in splits:
			var split_damage := tick_damage * _boost.beam_shape.get_split_factor()
			var split_point := targets[split].hitbox.center
			impacts.append(_roll_impact(split, split_point, split_damage, boosted, rng, true))
	_harvest(counted)
	return impacts


## Wie viele Würfe seit dem letzten Aufruf begonnen haben (je volle Sekunde einer).
func take_started_casts() -> int:
	var count := _started_casts
	_started_casts = 0
	return count


## Der Strahl geht aus (Loslassen, kein Kampf, Aderlass konnte nicht zahlen).
func stop() -> void:
	_channel.stop()
	_unregistered_casts = 0
	_beam_ends = PackedVector2Array()


## Brennt der Strahl gerade (auf einem Ziel)?
func is_burning() -> bool:
	return _channel.is_burning()


## Wo die Strahlen im letzten Frame endeten (erst der Hauptstrahl, dann die Nebenziele); leer, wenn
## er nicht gehalten wird.
func get_beam_ends() -> PackedVector2Array:
	return _beam_ends


## Wie heiß der Strahl ist (0 bis 1), für die Anzeige.
func get_heat_fraction() -> float:
	return _channel.get_heat_fraction()


## Der Faktor auf das Tempo der Figur: langsamer, solange der Strahl brennt.
func get_move_speed_factor() -> float:
	return _config.get_move_speed_factor() if is_burning() else 1.0


## Das Ziel des Strahls: die Käfigwand, wenn die Figur im Käfig sitzt, sonst das erste Ziel auf
## der Strecke zur Maus (kein Käfig); -1 = keins.
func _find_target(origin: Vector2, direction: Vector2, targets: Array[CombatTarget]) -> int:
	for index in targets.size():
		var cage := targets[index]
		if cage.kind != CombatTarget.Kind.CAGE:
			continue
		var limit := cage.hitbox.radius + ChainLightningArenaSpell.CAGE_RIM_TOLERANCE_PX
		if origin.distance_to(cage.hitbox.center) <= limit:
			return index
	var centers: Array[Vector2] = []
	var radii := PackedFloat32Array()
	for target in targets:
		centers.append(target.hitbox.center)
		# Eine Käfigwand, in der die Figur nicht sitzt, trifft der Strahl nie (Radius -INF).
		radii.append(target.hitbox.radius if target.kind != CombatTarget.Kind.CAGE else -INF)
	return ChainLightningPath.find_first_on_line(
		origin, direction, get_range(), _config.aim_width_px, centers, radii
	)


## Die Nebenziele der Rune Streulicht: die Ziele, die dem Ziel am nächsten sind (nie Käfig, Siegel
## und Kristalle), höchstens so weit vom Ziel wie die Länge des Strahls.
func _find_splits(target_index: int, targets: Array[CombatTarget], count: int) -> Array[int]:
	var splits: Array[int] = []
	if count <= 0:
		return splits
	var center := targets[target_index].hitbox.center
	for index in targets.size():
		var target := targets[index]
		if index == target_index or NOT_SPLITTABLE.has(target.kind):
			continue
		if center.distance_to(target.hitbox.center) <= get_range():
			splits.append(index)
	splits.sort_custom(
		func(a: int, b: int) -> bool:
			return (
				center.distance_squared_to(targets[a].hitbox.center)
				< center.distance_squared_to(targets[b].hitbox.center)
			)
	)
	return splits.slice(0, count)


## Wo der Strahl das Ziel trifft: auf dessen Rand, der der Stabspitze zugewandt ist; beim Käfig, in
## dem die Figur sitzt, wo die Linie in Richtung `direction` die Wand verlässt.
static func _entry_point(origin: Vector2, direction: Vector2, target: CombatTarget) -> Vector2:
	var hitbox := target.hitbox
	if target.kind == CombatTarget.Kind.CAGE and not direction.is_zero_approx():
		var unit := direction.normalized()
		var offset := origin - hitbox.center
		var along := unit.dot(offset)
		var inside := offset.length_squared() - hitbox.radius * hitbox.radius
		return origin + unit * (-along + sqrt(maxf(0.0, along * along - inside)))
	var to_origin := origin - hitbox.center
	if to_origin.is_zero_approx():
		return hitbox.center
	return hitbox.center + to_origin.normalized() * hitbox.radius


## Ein Takt; `is_minor`: ein Effekt-Treffer (`is_repeat`), der für Auslöser je Treffer nicht
## zählt (`DamageRoll.is_minor_tick`).
static func _roll_impact(
	target_index: int,
	at: Vector2,
	damage: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator,
	is_minor: bool
) -> SpellImpact:
	var roll := FireballDamage.roll_fireball_damage(
		SpellCombatStats.create(damage, stats.crit_chance, stats.crit_damage, 0.0), rng
	)
	roll.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_EMBER_BEAM, DamageMeterSource.PART_DIRECT
	)
	if is_minor:
		roll = roll.as_minor_tick()
	return SpellImpact.create(target_index, at, roll, is_minor)
