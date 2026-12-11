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

## Die Kennung des Leuchtfeuers am `EmberBeamChannel` (es hat kein Ziel, brennt aber).
const BEACON_KEY: String = "beacon"

## Ist das der Zauber der Figur (nicht der gebundene Zweitzauber)? Nur dann wirken die Talente der
## Figur (Verankert, Festbrennen, Hitzeschild, Funkenschritt, Wärmequelle); der
## `DungeonSpellcaster` setzt es.
var is_main: bool = false
## Hitzestöße (Entwicklung, PRD Karten 9.4): Der nächste Takt beginnt mit voller Hitze; der
## Aufrufer setzt es zu Beginn eines Stoßes, das nächste Bild mit Ziel verbraucht es.
var ignites_full: bool = false
## Der gebundene Strahl brennt auf dem Gegner, auf den er ausgelöst wurde, solange der lebt (leer:
## der nächste in Reichweite); der `DungeonBoundCaster` setzt es.
var focus_id: String = ""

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
## Die Talente des letzten Bilds (Tempo der Figur, Hitzeschild).
var _talents: EmberBeamTalents = EmberBeamTalents.new()
## Leuchtfeuer: die kreisenden Strahlen.
var _beacon: EmberBeamBeacon = EmberBeamBeacon.new()
## Prisma: die Hitze jedes Nebenstrahls an seinem Ziel, in Stufen.
var _side_heat: Dictionary[String, float] = {}
## Schweißbrenner: wer im letzten Bild im Kegel war (Vorgewärmt).
var _cone_ids: Dictionary[String, bool] = {}
## Funkenhitze: Sperrzeit bis zur nächsten Stufe aus einem kritischen Takt.
var _spark_lock_ms: float = 0.0
## Funkenschritt: Ist die Figur seit dem letzten Bild mit Ziel geblinkt?
var _has_blinked: bool = false
## Was die Anzeige von der Form wissen muss (letztes Bild).
var _picture: EmberBeamPicture = EmberBeamPicture.new()
## Wärmequelle: das gehaltene Ziel, die angefangene Sekunde, ob das Leuchtfeuer in ihr traf, und die
## gesammelte Heilung in Prozent des Lebens.
var _held_id: String = ""
var _held_ms: float = 0.0
var _has_beacon_hit: bool = false
var _heal_percent: float = 0.0
## Hitzeschub: das Ziel, auf dem der Strahl sich staut, und wie lange schon.
var _buildup_id: String = ""
var _buildup_ms: float = 0.0
## Strahlteilung: wie lange der Strahl noch geteilt ist.
var _split_left_ms: float = 0.0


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
	_talents = talents
	_spark_lock_ms -= delta_ms
	if talents.form == EmberBeamTalents.Form.BEACON:
		return _circle(delta_ms, origin, enemies, stats, rng)
	var is_standing := _note_standing(delta_ms, origin, talents)
	_set_heat_rules(talents)
	var range_px := get_range(stats)
	var previous_key := _channel.get_target_key()
	var target := _keep_or_find_target(origin, enemies, range_px, talents)
	_note_split(delta_ms, previous_key, target, enemies, talents)
	_keep_heat_from_cone(target, talents)
	var step := _channel.advance(
		delta_ms,
		target.id if target != null else "",
		stats.cooldown_ms * talents.get_tick_factor(is_standing),
		stats.beam_shape.get_heat_rate() * talents.get_heat_rate_factor()
	)
	_beam_ends = PackedVector2Array()
	_picture = EmberBeamPicture.new()
	var hits: Array[AbilityHit] = []
	if target == null:
		_forget_target()
		return hits
	if ignites_full:
		ignites_full = false
		_channel.fill_heat()
	_heat_after_blink(talents)
	_hold(delta_ms, target.id, talents)
	_start_casts(step.started_casts)
	var sides := _plan_sides(delta_ms, origin, target, enemies, range_px, stats)
	var cone := _find_cone(origin, target, enemies, range_px, talents)
	var grazed := _find_grazed(origin, target, enemies, talents)
	_beam_ends.append(target.position)
	for enemy: TargetCandidate in sides.targets + cone:
		_beam_ends.append(enemy.position)
	_picture = sides.to_picture(talents.form, cone, range_px)
	if talents.form == EmberBeamTalents.Form.WELDING_TORCH:
		_picture.cone_deg = talents.torch_cone_deg
	var tick_damage := _get_tick_damage(stats)
	var crit_chance := _get_crit_chance(stats)
	var heated_tick := (
		tick_damage * (1.0 + _channel.get_heat_bonus()) * _build_up(delta_ms, target.id, talents)
	)
	var split := (
		_find_splits(origin, target, enemies, range_px, talents.split_on_death_beams)
		if _split_left_ms > 0.0
		else ([] as Array[TargetCandidate])
	)
	for enemy in split:
		_beam_ends.append(enemy.position)
	var colored: Array[AbilityHit] = []
	var colors: Array[Element.Kind] = []
	for _tick in step.tick_count:
		hits.append(_main_tick(target.id, heated_tick, crit_chance, is_standing, stats, rng))
		for index in sides.targets.size():
			# Wer im Kegel steht, nimmt dessen Nebentakt, nicht dazu einen Nebenstrahl der Rune.
			if _cone_ids.has(sides.targets[index].id):
				continue
			var side := _roll_minor(
				sides.targets[index], tick_damage * sides.factors[index], crit_chance, stats, rng
			)
			hits.append(side)
			if sides.elements[index] != Element.Kind.NONE:
				colored.append(side)
				colors.append(sides.elements[index])
		for enemy in cone:
			hits.append(_roll_minor(enemy, heated_tick, crit_chance, stats, rng))
		for enemy in split:
			var share := heated_tick * talents.split_on_death_percent / 100.0
			hits.append(_roll_minor(enemy, share, crit_chance, stats, rng))
		for enemy in grazed:
			var graze := AbilityHit.create(
				enemy.id, tick_damage * talents.graze_damage_percent / 100.0
			)
			graze.is_minor_tick = true
			graze.meter_source = DamageMeterSource.create(
				get_source_id(), DamageMeterSource.PART_GRAZE
			)
			hits.append(graze)
	hits.append_array(
		_claim_part(
			_burst_out(target, enemies, heated_tick, crit_chance, stats, rng),
			DamageMeterSource.PART_OUTBURST
		)
	)
	_attribute(hits, stats)
	for index in colored.size():
		colored[index].element = colors[index]
	return hits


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
	_picture = EmberBeamPicture.new()
	_forget_target()


## Die Figur ist geblinkt: Blinkfeuer und Funkenschritt.
func on_blink() -> void:
	super.on_blink()
	_has_blinked = true


## Wärmequelle: die seit dem letzten Aufruf gesammelte Heilung in Prozent des Lebens.
func take_heal_percent() -> float:
	var percent := _heal_percent
	_heal_percent = 0.0
	return percent


## Hitzeschild: der Faktor auf den Schaden an der Figur (bei voller Hitze am Hauptzauber kleiner;
## mit dem Leuchtfeuer, das keine Hitze kennt, solange es kreist).
func get_damage_taken_factor() -> float:
	if not is_main or _talents.shield_percent <= 0.0 or not is_burning():
		return 1.0
	var is_shielded := _talents.form == EmberBeamTalents.Form.BEACON or _channel.is_heat_full()
	return 1.0 - _talents.shield_percent / 100.0 if is_shielded else 1.0


## Brennt der Strahl gerade?
func is_burning() -> bool:
	return _channel.is_burning()


## Wo die Strahlen im letzten Bild endeten (erst das Ziel, dann die Nebenziele); leer, wenn er nicht
## brennt.
func get_beam_ends() -> PackedVector2Array:
	return _beam_ends


## Was die Anzeige von der Form des letzten Bilds wissen muss (Prisma, Kegel, Leuchtfeuer).
func get_picture() -> EmberBeamPicture:
	return _picture


## Wie heiß der Strahl ist (0 bis 1), für die Anzeige.
func get_heat_fraction() -> float:
	return _channel.get_heat_fraction()


## Der Faktor auf das Tempo der Figur: langsamer, solange der Strahl brennt (Leuchtfeuer, Kühler
## Kopf und Plasmaflamme ändern das).
func get_move_speed_factor() -> float:
	if not is_burning():
		return 1.0
	return 1.0 - _talents.get_move_slow_percent(_config.move_slow_percent) / 100.0


## Leuchtfeuer: Die Strahlen kreisen um die Figur, solange ein Gegner in Reichweite ist, ohne Ziel
## und ohne Hitze; jeder Überstrichene nimmt einen vollen Treffer (Feuermühle: mit Stoß).
func _circle(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.beam_talents
	var range_px := get_range(stats)
	var is_lit := Targeting.find_nearest_target(origin, enemies, range_px) != null
	var step := _channel.advance(delta_ms, BEACON_KEY if is_lit else "", stats.cooldown_ms, 0.0)
	_beam_ends = PackedVector2Array()
	_picture = EmberBeamPicture.new()
	var hits: Array[AbilityHit] = []
	if not is_lit:
		_forget_target()
		return hits
	_start_casts(step.started_casts)
	_uncounted_casts = 0
	var round_ms := talents.get_round_ms(stats.cooldown_ms, _config.base_cooldown_ms)
	var swept := _beacon.sweep(delta_ms, origin, enemies, range_px, round_ms, talents.beacon_beams)
	for angle in _beacon.get_angles(talents.beacon_beams):
		_beam_ends.append(origin + Vector2.from_angle(angle) * range_px)
	_picture.form = EmberBeamTalents.Form.BEACON
	_picture.range_px = range_px
	_picture.beacon_origin = origin
	_picture.beacon_angles = _beacon.get_angles(talents.beacon_beams)
	var damage := _get_tick_damage(stats) * talents.beacon_tick_count
	var crit_chance := _get_crit_chance(stats)
	for enemy in swept:
		var hit := _roll_hit(enemy.id, damage, crit_chance, stats, rng)
		var outward := (enemy.position - origin).normalized()
		hit.push = outward.rotated(PI / 2.0) * talents.mill_push_px
		hits.append(hit)
	_heal_by_beacon(delta_ms, not hits.is_empty(), talents)
	return _attribute(hits, stats)


## Der Schaden eines Takts ohne Hitze (mit Seelenernte).
func _get_tick_damage(stats: EffectiveAbilityStats) -> float:
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	return stats.damage_per_hit * _soul_harvest.get_damage_factor()


## Die Krit-Chance der Takte: sicher im Wurf nach einem Blink (Blinkfeuer), sonst die der Werte.
func _get_crit_chance(stats: EffectiveAbilityStats) -> float:
	return 1.0 if _is_forced_cast and stats.trade_shape.allows_crit() else stats.crit_chance


## Begonnene Würfe zählen (Aderlass, Auslöser, Blinkfeuer).
func _start_casts(count: int) -> void:
	for _cast in count:
		_started_casts += 1
		_uncounted_casts += 1
		_is_forced_cast = _blink_crits.take_shot()


## Ein Takt am Ziel: Er zählt als Treffer, wenn er der erste seines Wurfs ist. Im Stand hält er das
## Ziel fest (Festbrennen); kritisch bringt er eine Stufe Hitze (Funkenhitze, mit Sperrzeit).
func _main_tick(
	target_id: String,
	heated_tick: float,
	crit_chance: float,
	is_standing: bool,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> AbilityHit:
	var talents := stats.beam_talents
	var main := _roll_hit(target_id, heated_tick, crit_chance, stats, rng)
	main.is_minor_tick = _uncounted_casts <= 0
	_uncounted_casts = maxi(0, _uncounted_casts - 1)
	if is_standing:
		main.slow_percent = talents.burn_in_slow_percent
		main.slow_ms = talents.burn_in_slow_ms
	if main.is_crit and talents.spark_heat_per_s > 0 and _spark_lock_ms <= 0.0:
		_channel.add_heat_step()
		_spark_lock_ms = EmberBeamChannel.CAST_MS / talents.spark_heat_per_s
	return main


## Ein Nebentakt (Nebenstrahl, Kegel) mit eigenem Krit-Wurf.
static func _roll_minor(
	enemy: TargetCandidate,
	damage: float,
	crit_chance: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> AbilityHit:
	var hit := _roll_hit(enemy.id, damage, crit_chance, stats, rng)
	hit.is_minor_tick = true
	hit.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_EMBER_BEAM, DamageMeterSource.PART_SIDE_BEAM
	)
	return hit


## Prisma und Streulicht: die Nebenziele am Ziel, erst die des Prismas (jedes mit eigener Hitze,
## Spektrum: mit den übrigen Elementen), dann die der Rune (ohne Hitze).
func _plan_sides(
	delta_ms: float,
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	range_px: float,
	stats: EffectiveAbilityStats
) -> SideBeams:
	var talents := stats.beam_talents
	var found := _find_splits(
		origin, target, enemies, range_px, talents.get_side_beam_count(stats.beam_shape.split_count)
	)
	var prism_count := 0
	if talents.form == EmberBeamTalents.Form.PRISM:
		prism_count = mini(talents.prism_count, found.size())
	var colors: Array[Element.Kind] = []
	if talents.has_spectrum:
		colors = _spectrum_elements(stats.element)
	var top_steps := _config.heat_max_percent / _config.heat_step_percent
	var heat: Dictionary[String, float] = {}
	var sides := SideBeams.new()
	sides.prism_count = prism_count
	for index in found.size():
		var enemy := found[index]
		sides.targets.append(enemy)
		if index >= prism_count:
			sides.factors.append(stats.beam_shape.get_split_factor())
			sides.elements.append(Element.Kind.NONE)
			continue
		var steps := 0.0
		if _side_heat.has(enemy.id):
			steps = (
				_side_heat[enemy.id]
				+ delta_ms * stats.beam_shape.get_heat_rate() / _config.heat_step_ms
			)
		heat[enemy.id] = minf(steps, top_steps)
		sides.heat_fractions.append(heat[enemy.id] / top_steps if top_steps > 0.0 else 0.0)
		var bonus := floorf(heat[enemy.id] + 0.000001) * _config.heat_step_percent / 100.0
		sides.factors.append(talents.prism_damage_percent / 100.0 * (1.0 + bonus))
		sides.elements.append(
			colors[index % colors.size()] if not colors.is_empty() else Element.Kind.NONE
		)
	_side_heat = heat
	return sides


## Spektrum: erst die beiden Elemente, die der Strahl nicht hat, dann seins.
static func _spectrum_elements(own: Element.Kind) -> Array[Element.Kind]:
	var elements: Array[Element.Kind] = []
	for kind: Element.Kind in [Element.Kind.FIRE, Element.Kind.FROST, Element.Kind.LIGHTNING]:
		if kind != own:
			elements.append(kind)
	elements.append(own)
	return elements


## Schweißbrenner: die Gegner im Kegel zum Ziel (ohne es), gemerkt für Vorgewärmt.
func _find_cone(
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	range_px: float,
	talents: EmberBeamTalents
) -> Array[TargetCandidate]:
	_cone_ids.clear()
	if talents.form != EmberBeamTalents.Form.WELDING_TORCH:
		return [] as Array[TargetCandidate]
	var cone := EmberBeamForms.find_in_cone(
		origin, target, enemies, range_px, talents.torch_cone_deg, talents.torch_max_targets - 1
	)
	for enemy in cone:
		_cone_ids[enemy.id] = true
	return cone


## Vorgewärmt: Wechselt der Brenner auf einen Gegner aus dem Kegel, behält er die Hitze.
func _keep_heat_from_cone(target: TargetCandidate, talents: EmberBeamTalents) -> void:
	if target == null or talents.cone_keep_percent <= 0.0:
		return
	if target.id != _channel.get_target_key() and _cone_ids.has(target.id):
		_channel.switch_keep_share = maxf(
			_channel.switch_keep_share, talents.cone_keep_percent / 100.0
		)


## Funkenschritt: Nach einem Blink beginnt der Strahl am nächsten Ziel mit voller Hitze.
func _heat_after_blink(talents: EmberBeamTalents) -> void:
	if not _has_blinked:
		return
	_has_blinked = false
	if is_main and talents.heats_after_blink:
		_channel.fill_heat()


## Wärmequelle: Jede volle Sekunde auf demselben Ziel heilt (bei voller Hitze mehr).
func _hold(delta_ms: float, target_id: String, talents: EmberBeamTalents) -> void:
	if not is_main or talents.heal_percent <= 0.0:
		return
	if target_id != _held_id:
		_held_id = target_id
		_held_ms = 0.0
		return
	_held_ms += delta_ms
	while _held_ms >= EmberBeamChannel.CAST_MS:
		_held_ms -= EmberBeamChannel.CAST_MS
		var is_full := _channel.is_heat_full()
		_heal_percent += talents.full_heat_heal_percent if is_full else talents.heal_percent


## Wärmequelle mit Leuchtfeuer: jede Sekunde mit mindestens einem Treffer.
func _heal_by_beacon(delta_ms: float, has_hit: bool, talents: EmberBeamTalents) -> void:
	if not is_main or talents.heal_percent <= 0.0:
		return
	_has_beacon_hit = _has_beacon_hit or has_hit
	_held_ms += delta_ms
	while _held_ms >= EmberBeamChannel.CAST_MS:
		_held_ms -= EmberBeamChannel.CAST_MS
		if _has_beacon_hit:
			_heal_percent += talents.heal_percent
		_has_beacon_hit = false


## Der Strahl hat kein Ziel mehr: Hitze der Nebenstrahlen, Kegel und gehaltenes Ziel vergessen.
func _forget_target() -> void:
	_side_heat.clear()
	_cone_ids.clear()
	_held_id = ""
	_held_ms = 0.0
	_has_beacon_hit = false


## Verankert und Festbrennen: Steht die Figur (nur am Hauptzauber) seit dem Stand-Wert der
## Talente still? Zählt die Zeit seit der letzten Bewegung.
func _note_standing(delta_ms: float, origin: Vector2, talents: EmberBeamTalents) -> bool:
	if not is_main or talents.standing_ms <= 0.0:
		return false
	_standing_ms = _standing_ms + delta_ms if origin.is_equal_approx(_last_origin) else 0.0
	_last_origin = origin
	return _standing_ms >= talents.standing_ms


## Hitzeschub: der Faktor auf die Takte am Ziel, je `buildup_step_ms` am selben Ziel mehr, höchstens
## bis zur Grenze; 1 ohne die Karte.
func _build_up(delta_ms: float, target_id: String, talents: EmberBeamTalents) -> float:
	if talents.buildup_percent <= 0.0 or talents.buildup_step_ms <= 0.0:
		return 1.0
	if target_id != _buildup_id:
		_buildup_id = target_id
		_buildup_ms = 0.0
	else:
		_buildup_ms += delta_ms
	var steps := floorf(_buildup_ms / talents.buildup_step_ms)
	return 1.0 + minf(steps * talents.buildup_percent, talents.buildup_max_percent) / 100.0


## Strahlteilung: Ist das bisherige Ziel weg (tot), teilt sich der Strahl für eine Weile.
func _note_split(
	delta_ms: float,
	previous_key: String,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	talents: EmberBeamTalents
) -> void:
	_split_left_ms -= delta_ms
	if talents.split_on_death_beams <= 0 or previous_key.is_empty() or target == null:
		return
	if target.id == previous_key:
		return
	for enemy in enemies:
		if enemy.id == previous_key:
			return
	_split_left_ms = talents.split_on_death_ms


## Plasmaflamme, Überhitzen und Übersprung an die Hitze des Strahls.
func _set_heat_rules(talents: EmberBeamTalents) -> void:
	_channel.max_heat_percent = talents.get_max_heat_percent()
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


## Das Ziel: am gebundenen Strahl der Gegner, auf den er ausgelöst wurde, solange er lebt (außer
## Reichweite keiner); sonst das bisherige Ziel, solange es lebt und in Reichweite ist, dann (mit
## Vorgewärmt) der nächste Gegner aus dem Kegel, sonst der nächste Gegner in Reichweite.
func _keep_or_find_target(
	origin: Vector2, enemies: Array[TargetCandidate], range_px: float, talents: EmberBeamTalents
) -> TargetCandidate:
	var current_key := _channel.get_target_key()
	for enemy in enemies:
		if not focus_id.is_empty() and enemy.id == focus_id:
			return enemy if origin.distance_to(enemy.position) <= range_px else null
	for enemy in enemies:
		if enemy.id == current_key and origin.distance_to(enemy.position) <= range_px:
			return enemy
	if talents.cone_keep_percent > 0.0 and not _cone_ids.is_empty():
		var warmed: Array[TargetCandidate] = []
		for enemy in enemies:
			if _cone_ids.has(enemy.id):
				warmed.append(enemy)
		var nearest := Targeting.find_nearest_target(origin, warmed, range_px)
		if nearest != null:
			return nearest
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


## Die Nebenstrahlen eines Bilds (Prisma und Streulicht): Ziel, Schaden als Anteil eines Takts ohne
## Hitze (mit der eigenen Hitze des Prismas) und Element (NONE = das des Strahls).
class SideBeams:
	extends RefCounted
	var targets: Array[TargetCandidate] = []
	var factors: Array[float] = []
	var elements: Array[Element.Kind] = []
	## Die ersten so vielen sind die des Prismas; ihre Hitze (0 bis 1) für die Anzeige.
	var prism_count: int = 0
	var heat_fractions: PackedFloat32Array = PackedFloat32Array()

	## Die Anzeige dieses Bilds: Prisma, Streulicht, Kegel `cone` der Form `form`.
	func to_picture(
		form: EmberBeamTalents.Form, cone: Array[TargetCandidate], range_px: float
	) -> EmberBeamPicture:
		var picture := EmberBeamPicture.new()
		picture.form = form
		picture.range_px = range_px
		for index in targets.size():
			if index < prism_count:
				picture.prism_ends.append(targets[index].position)
				picture.prism_heat.append(heat_fractions[index])
				picture.prism_elements.append(elements[index])
			else:
				picture.split_ends.append(targets[index].position)
		for enemy in cone:
			picture.cone_ends.append(enemy.position)
		return picture
