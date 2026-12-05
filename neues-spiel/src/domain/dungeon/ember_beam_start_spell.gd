class_name EmberBeamStartSpell
extends InstantStartSpell
## Der Glutstrahl als Start-Zauber im Dungeon (PRD Zauber, Auslöser, Runenwörter 4.2): Er haftet am
## nächsten Gegner in Reichweite und bleibt an ihm, solange er lebt und in Reichweite ist; dann
## springt er zum nächsten (der dort bei 0 aufheizt). Er wirft nicht wie die anderen Zauber
## (`plan_cast` wählt nie ein Ziel), sondern brennt in jedem Bild über `channel`: Takt, Würfe und
## Aufheizen zählt der `EmberBeamChannel`. Jeder Takt ist ein Treffer mit eigenem Krit-Wurf; mit
## Streulicht treffen Nebenstrahlen die nächsten Gegner am Ziel (ohne Aufheizen).
##
## Blinkfeuer macht ganze Würfe (Sekunden) kritisch, Seelenernte zählt `InstantStartSpell`. Für
## Auslöser je Treffer (Goldader, Krit-Glut, Schmelzpunkt, „Geduld“) zählt je Wurf nur der erste
## Takt am Ziel, die übrigen und die Nebenstrahlen sind `AbilityHit.is_minor_tick`.
## Aderlass und „jeder n-te Wurf“ führt der `DungeonSpellcaster` je begonnenem Wurf aus
## (`take_started_casts`). Die Talente seines Baums (PRD Talentbäume der Zauber 7.2) tragen die
## Werte (`EffectiveAbilityStats.beam_talents`); Talente der Figur (Stand, Leben, Blink) wirken
## nur am Hauptzauber (`is_main`). Zustand eines Laufs.

## Ist das der Zauber der Figur (nicht der gebundene Zweitzauber)? Nur dann wirken Verankert und
## Festbrennen; der `DungeonSpellcaster` setzt es.
var is_main: bool = false

var _config: EmberBeamConfig
var _channel: EmberBeamChannel
## Blinkfeuer: Trifft der laufende Wurf (die laufende Sekunde) sicher kritisch?
var _is_forced_cast: bool = false
## Würfe, die seit dem letzten `take_started_casts` begonnen haben.
var _started_casts: int = 0
## Würfe, deren erster Takt am Ziel noch aussteht: Er zählt für Auslöser je Treffer, alle anderen
## Takte nicht (`AbilityHit.is_minor_tick`).
var _uncounted_casts: int = 0
## Wo die Strahlen im letzten Bild endeten: erst das Ziel, dann die Nebenziele (für die Anzeige).
var _beam_ends: PackedVector2Array = PackedVector2Array()
## Wo die Figur im letzten Bild stand und wie lange schon (Verankert, Festbrennen).
var _last_origin: Vector2 = Vector2.INF
var _standing_ms: float = 0.0
## Glutausbruch: die Ziele, an denen die volle Hitze schon ausgebrochen ist.
var _outburst_ids: Dictionary[String, bool] = {}


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(config: EmberBeamConfig, crit_shots_after_blink: int) -> EmberBeamStartSpell:
	var spell := EmberBeamStartSpell.new()
	spell._config = config
	spell._channel = EmberBeamChannel.create(config)
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.EMBER_BEAM


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_EMBER_BEAM


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.ember_beam


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_ember_beam(stats, get_cooldown(), get_range(stats))


## Die Reichweite mit diesen Werten: die der Config mit den Abzügen der Kanal-Runen und Fernglut.
static func get_range(stats: EffectiveAbilityStats) -> float:
	return stats.range_px * stats.beam_shape.range_factor * stats.beam_talents.get_range_factor()


## Der Strahl wirft nicht; er brennt über `channel`.
func plan_cast(
	_delta_ms: float,
	_origin: Vector2,
	_enemies: Array[TargetCandidate],
	_stats: EffectiveAbilityStats,
	_while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	return null


## Der Strahl wirft nicht; er brennt über `channel`.
func strike(
	_stats: EffectiveAbilityStats,
	_origin: Vector2,
	_first_target_id: String,
	_enemies: Array[TargetCandidate],
	_rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	return [] as Array[AbilityHit]


## Ein Bild des Strahls von der Figur `origin` aus: die fälligen Takte am Ziel (mit Aufheizen) und
## an den Nebenzielen, dem Glutstrahl zugeordnet, mit dem Element und den Zusatzboni der Werte. Der
## Takt ist `stats.cooldown_ms` (Abklingzeitverringerung und Runen-Preise sind darin). Ohne
## Gegner in Reichweite geht der Strahl aus.
func channel(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.beam_talents
	var is_standing := _note_standing(delta_ms, origin, talents)
	_set_heat_rules(talents)
	var range_px := get_range(stats)
	var target := _keep_or_find_target(origin, enemies, range_px)
	var step := _channel.advance(
		delta_ms,
		target.id if target != null else "",
		stats.cooldown_ms * talents.get_tick_factor(is_standing),
		stats.beam_shape.get_heat_rate()
	)
	_beam_ends = PackedVector2Array()
	var hits: Array[AbilityHit] = []
	if target == null:
		return hits
	for _cast in step.started_casts:
		_started_casts += 1
		_uncounted_casts += 1
		_is_forced_cast = _blink_crits.take_shot()
	var splits := _find_splits(origin, target, enemies, range_px, stats.beam_shape.split_count)
	_beam_ends.append(target.position)
	for split in splits:
		_beam_ends.append(split.position)
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	var tick_damage := stats.damage_per_hit * _soul_harvest.get_damage_factor()
	var crit_chance := (
		1.0 if _is_forced_cast and stats.trade_shape.allows_crit() else stats.crit_chance
	)
	var heat_factor := 1.0 + _channel.get_heat_bonus()
	var split_factor := stats.beam_shape.get_split_factor()
	var grazed := _find_grazed(origin, target, enemies, talents)
	for _tick in step.tick_count:
		var main := _roll_hit(target.id, tick_damage * heat_factor, crit_chance, stats, rng)
		main.is_minor_tick = _uncounted_casts <= 0
		_uncounted_casts = maxi(0, _uncounted_casts - 1)
		if is_standing:
			main.slow_percent = talents.burn_in_slow_percent
			main.slow_ms = talents.burn_in_slow_ms
		hits.append(main)
		for split in splits:
			var side := _roll_hit(split.id, tick_damage * split_factor, crit_chance, stats, rng)
			side.is_minor_tick = true
			hits.append(side)
		for enemy in grazed:
			var graze := AbilityHit.create(
				enemy.id, tick_damage * talents.graze_damage_percent / 100.0
			)
			graze.is_minor_tick = true
			hits.append(graze)
	hits.append_array(
		_burst_out(target, enemies, tick_damage * heat_factor, crit_chance, stats, rng)
	)
	return _attribute(hits, stats)


## Wie viele Würfe seit dem letzten Aufruf begonnen haben (je volle Sekunde einer).
func take_started_casts() -> int:
	var count := _started_casts
	_started_casts = 0
	return count


## Der Strahl geht aus (Aderlass konnte nicht zahlen, Wechsel des Zaubers).
func stop() -> void:
	_channel.stop()
	_uncounted_casts = 0
	_beam_ends = PackedVector2Array()


## Brennt der Strahl gerade?
func is_burning() -> bool:
	return _channel.is_burning()


## Wo die Strahlen im letzten Bild endeten (erst das Ziel, dann die Nebenziele); leer, wenn er nicht
## brennt.
func get_beam_ends() -> PackedVector2Array:
	return _beam_ends


## Wie heiß der Strahl ist (0 bis 1), für die Anzeige.
func get_heat_fraction() -> float:
	return _channel.get_heat_fraction()


## Der Faktor auf das Tempo der Figur: langsamer, solange der Strahl brennt.
func get_move_speed_factor() -> float:
	return _config.get_move_speed_factor() if is_burning() else 1.0


## Verankert und Festbrennen: Steht die Figur (nur am Hauptzauber) seit dem Stand-Wert der
## Talente still? Zählt die Zeit seit der letzten Bewegung.
func _note_standing(delta_ms: float, origin: Vector2, talents: EmberBeamTalents) -> bool:
	if not is_main or talents.standing_ms <= 0.0:
		return false
	_standing_ms = _standing_ms + delta_ms if origin.is_equal_approx(_last_origin) else 0.0
	_last_origin = origin
	return _standing_ms >= talents.standing_ms


## Überhitzen und Übersprung an die Hitze des Strahls.
func _set_heat_rules(talents: EmberBeamTalents) -> void:
	_channel.overheat_percent = talents.overheat_percent
	_channel.overheat_rate = (
		_config.heat_step_ms / talents.overheat_step_ms if talents.overheat_step_ms > 0.0 else 1.0
	)
	_channel.switch_keep_share = talents.switch_keep_percent / 100.0


## Streifglut: die Gegner auf der Linie zwischen Figur und Ziel (ohne das Ziel).
static func _find_grazed(
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	talents: EmberBeamTalents
) -> Array[TargetCandidate]:
	if talents.graze_width_px <= 0.0:
		return [] as Array[TargetCandidate]
	return EmberBeamForms.find_on_line(
		origin,
		target.position,
		enemies,
		talents.graze_width_px,
		target.id,
		talents.graze_max_targets
	)


## Glutausbruch: Hat der Strahl an seinem Ziel die volle Hitze erreicht, nehmen einmal je Ziel alle
## Gegner im Umkreis den Schaden mehrerer Takte mit Hitze, je mit eigenem Krit-Wurf.
func _burst_out(
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	heated_tick: float,
	crit_chance: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.beam_talents
	var hits: Array[AbilityHit] = []
	if talents.outburst_radius_px <= 0.0 or _outburst_ids.has(target.id):
		return hits
	if not _channel.is_heat_full():
		return hits
	_outburst_ids[target.id] = true
	var damage := heated_tick * talents.outburst_tick_count
	for enemy in EmberBeamForms.find_in_radius(
		target.position, enemies, talents.outburst_radius_px
	):
		hits.append(_roll_hit(enemy.id, damage, crit_chance, stats, rng))
	return hits


## Das bisherige Ziel, solange es lebt und in Reichweite ist, sonst der nächste Gegner in
## Reichweite.
func _keep_or_find_target(
	origin: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> TargetCandidate:
	var current_key := _channel.get_target_key()
	for enemy in enemies:
		if enemy.id == current_key and origin.distance_to(enemy.position) <= range_px:
			return enemy
	return Targeting.find_nearest_target(origin, enemies, range_px)


## Die Nebenziele der Rune Streulicht: die Gegner in Reichweite, die dem Ziel am nächsten sind.
static func _find_splits(
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	range_px: float,
	count: int
) -> Array[TargetCandidate]:
	var splits: Array[TargetCandidate] = []
	if count <= 0:
		return splits
	for enemy in enemies:
		if enemy != target and origin.distance_to(enemy.position) <= range_px:
			splits.append(enemy)
	splits.sort_custom(
		func(a: TargetCandidate, b: TargetCandidate) -> bool:
			return (
				a.position.distance_squared_to(target.position)
				< b.position.distance_squared_to(target.position)
			)
	)
	return splits.slice(0, count)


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
