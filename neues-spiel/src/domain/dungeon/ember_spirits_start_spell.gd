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
## Flächen-Faktor der Werte (`area_factor`).
##
## Die Talente des Baums (PRD Talentbäume der Zauber 7.3, `EffectiveAbilityStats.spirit_talents`)
## wirken hier: Formen Geisterschwarm (Kills rufen Geister auf Zeit), Koloss (ein Geist mit dem
## Schaden aller, sein Stoß trifft im Umkreis) und Irrlichter (Kugeln statt Stöße,
## `EmberSpiritOrbs`); Kills erfährt der Zauber über `note_deaths` (Jagdfieber, Weiterjagen,
## Geisterschwarm, Zwielicht; die Folgen kommen im nächsten Bild). Talente der Figur (Geisterwacht,
## Geistersprung, Letztes Geleit) wirken nur am Hauptzauber (`is_main`). Zustand eines Laufs.

## Womit die Geister einen Gegner zuletzt getroffen haben (Kills: Jagdfieber und Weiterjagen nach
## einem Stoß, Zwielicht nach einer Kugel der Geister, Geisterschwarm nach jedem).
enum HitKind { STRIKE, ORB, OTHER }

## Ist das der Zauber der Figur (nicht der gebundene Zweitzauber)? Nur dann wirken Geisterwacht,
## Geistersprung und Letztes Geleit; der `DungeonSpellcaster` setzt es.
var is_main: bool = false
## So viele Geister statt der Zahl aus Config und Gestalt (0 = wie sonst); Geisterhort und
## Seelenbindung setzen es für ihre eigenen Geister.
var spirit_count_override: int = 0
## Anteil am Leben der Figur in diesem Bild (Letztes Geleit); der `DungeonSpellcaster` setzt ihn.
var life_fraction: float = 1.0

var _config: EmberSpiritsConfig
var _pack: EmberSpiritPack = EmberSpiritPack.new()
## Würfe (Angriffstakte), die seit dem letzten `take_started_casts` begonnen haben.
var _started_casts: int = 0
## Wohin die Geister in diesem Bild gestoßen sind und wo Geister explodiert sind (für die Anzeige).
var _strike_points: PackedVector2Array = PackedVector2Array()
var _burst_points: PackedVector2Array = PackedVector2Array()
## Die Talente des letzten Bilds (Kills, Geisterwacht).
var _talents: EmberSpiritsTalents = EmberSpiritsTalents.new()
## Die Kugeln der Irrlichter und die Irrlichter der Lichterbrut.
var _orbs: EmberSpiritOrbs = EmberSpiritOrbs.new()
## Wen die Geister zuletzt getroffen haben und womit; die Treffer dieses Bilds, die zählen.
var _last_hit_kind: Dictionary[String, HitKind] = {}
var _frame_kinds: Dictionary[String, HitKind] = {}
## Kills seit dem letzten Bild: Orte für Weiterjagen und Zwielicht, Zahl für den Geisterschwarm.
var _chase_points: PackedVector2Array = PackedVector2Array()
var _twilight_points: PackedVector2Array = PackedVector2Array()
var _kills: int = 0
## Jagdfieber: Hat ein Kill den laufenden Takt schon vorgezogen?
var _has_hunted: bool = false
## Trauerglut: Restzeit je Stapel.
var _mourning_left_ms: PackedFloat32Array = PackedFloat32Array()
## Sammelgeister: Orte der Stöße und wie lange dort noch gesammelt wird.
var _collect_points: PackedVector2Array = PackedVector2Array()
var _collect_left_ms: PackedFloat32Array = PackedFloat32Array()
## Geistersprung: Ist die Figur seit dem letzten Bild geblinkt?
var _has_blinked: bool = false
## Letztes Geleit: gesammelte Heilung in Prozent des Lebens und was im laufenden Takt noch geht.
var _heal_percent: float = 0.0
var _escort_left_percent: float = 0.0
## Ansturm (Entwicklung, PRD Karten 9.4): so viele Angriffe bisher (Sturmangriff).
var _charges: int = 0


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
	if spirit_count_override > 0:
		return spirit_count_override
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
## `stats.cooldown_ms`, mit der Abklingzeitverringerung), die Kugeln der Irrlichter, die Folgen der
## Kills des letzten Bilds und die Explosionen der Opferglut, den Glutgeistern zugeordnet, mit dem
## Element und den Zusatzboni der Werte.
func lead(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var shape := stats.companion_shape
	var talents := stats.spirit_talents
	_talents = talents
	var range_px := shape.get_range_px(stats.range_px) * talents.get_range_factor()
	var in_range := _find_in_range(origin, enemies, range_px)
	var count := get_spirit_count(stats)
	_call_swarm(count, talents)
	_advance_timers(delta_ms)
	if _has_blinked and is_main and talents.leaps_after_blink:
		_pack.ready_now()
	_has_blinked = false
	var step := _pack.advance(
		delta_ms,
		talents.get_pack_size(count),
		shape.get_lifetime_ms(_config.lifetime_ms) * talents.get_lifetime_factor(),
		_get_reform_ms(shape, talents),
		shape.get_attack_interval_ms(stats.cooldown_ms),
		not in_range.is_empty()
	)
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	var hit_damage := (
		stats.damage_per_hit
		* _soul_harvest.get_damage_factor()
		* talents.get_form_damage_factor()
		* talents.get_colossus_factor(count)
	)
	_frame_kinds.clear()
	var hits := _follow_kills(enemies, range_px, hit_damage, stats, rng)
	if step.is_attack():
		hits.append_array(_attack(step, origin, in_range, enemies, hit_damage, stats, rng))
		_shoot_from_brood(enemies, range_px, hit_damage, stats)
	hits.append_array(_land_orbs(delta_ms, origin, in_range, enemies, stats, rng))
	hits.append_array(
		_claim_part(
			_burn_out(step.burned_out, origin, in_range, enemies, hit_damage, stats, rng),
			DamageMeterSource.PART_BURST
		)
	)
	_remember_kinds(hits)
	return _attribute(hits, stats)


## Die Toten eines Bilds: Wen die Geister zuletzt trafen und wen sie (auch mit Brand) töteten, der
## zählt für Jagdfieber und Weiterjagen (nach einem Stoß), Zwielicht (nach einer Kugel der Geister)
## und den Geisterschwarm (jeder Kill).
func note_deaths(deaths: Array[EnemyDeath]) -> void:
	for death in deaths:
		if not _last_hit_kind.has(death.enemy_id):
			continue
		var kind := _last_hit_kind[death.enemy_id]
		_last_hit_kind.erase(death.enemy_id)
		if death.source_ability_id != get_source_id():
			continue
		_kills += 1
		if kind == HitKind.STRIKE:
			_hunt_on(death.position)
		elif kind == HitKind.ORB and _talents.twilight_damage_percent > 0.0:
			_twilight_points.append(death.position)


## Die Figur ist geblinkt: Blinkfeuer und Geistersprung.
func on_blink() -> void:
	super.on_blink()
	_has_blinked = true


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


## Die Kugeln der Irrlichter und die Irrlichter der Lichterbrut.
func get_orbs() -> EmberSpiritOrbs:
	return _orbs


## Letztes Geleit: die seit dem letzten Aufruf gesammelte Heilung in Prozent des Lebens.
func take_heal_percent() -> float:
	var percent := _heal_percent
	_heal_percent = 0.0
	return percent


## Geisterwacht (nur am Hauptzauber): der Faktor auf den Schaden an der Figur mit den lebenden
## Geistern und `extra_alive` ausgelösten.
func get_damage_taken_factor(extra_alive: int) -> float:
	if not is_main or _talents.ward_percent_per_spirit <= 0.0:
		return 1.0
	return _talents.get_ward_factor(_pack.get_alive_indices().size() + extra_alive)


## Sammelgeister: die Orte, an denen die Geister gerade Kugeln einsammeln, und der Umkreis darum.
func get_collect_points() -> PackedVector2Array:
	return _collect_points


func get_collect_radius() -> float:
	return _talents.collect_radius_px


## Ein Angriffstakt: Jeder Geist stößt auf seinen Gegner (Irrlichter: schießt eine Kugel, Koloss:
## trifft alle im Umkreis), mit den Faktoren der Talente.
func _attack(
	step: EmberSpiritPack.Step,
	origin: Vector2,
	in_range: Array[TargetCandidate],
	enemies: Array[TargetCandidate],
	hit_damage: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.spirit_talents
	_started_casts += 1
	_has_hunted = false
	_escort_left_percent = talents.escort_max_heal_percent
	_forget_absent(enemies)
	var is_forced := _blink_crits.take_shot() and stats.trade_shape.allows_crit()
	var crit_chance := 1.0 if is_forced else stats.crit_chance
	var hits: Array[AbilityHit] = []
	var struck_before: Dictionary[String, int] = {}
	var charge_factor := _get_charge_factor(stats.spell_evolution)
	for slot in step.striking.size():
		var spirit := step.striking[slot]
		var target := in_range[slot % in_range.size()] if charge_factor == 0.0 else in_range[0]
		var damage := hit_damage * _get_spirit_factor(spirit, talents) * maxf(charge_factor, 1.0)
		damage *= _get_overpower_factor(struck_before.get(target.id, 0), talents)
		struck_before[target.id] = struck_before.get(target.id, 0) + 1
		_pack.shorten(spirit, talents.offering_cost_ms)
		_note_collect(target.position, talents)
		_escort(talents)
		hits.append_array(
			_claim_part(
				_trail(origin, target, enemies, damage, talents), DamageMeterSource.PART_TRAIL
			)
		)
		if talents.form == EmberSpiritsTalents.Form.WISPS:
			_orbs.launch(origin, target, damage, crit_chance, EmberSpiritOrbs.Kind.SPIRIT, 0.0)
			continue
		_strike_points.append(target.position)
		_frame_kinds[target.id] = HitKind.STRIKE
		hits.append_array(_strike_target(origin, target, enemies, damage, crit_chance, stats, rng))
		hits.append_array(
			_claim_part(
				_inherited_hits(target, in_range, enemies, damage, stats, rng),
				DamageMeterSource.PART_INHERIT
			)
		)
	return hits


## Ein Stoß auf `target`: ein Treffer, als Koloss alle Gegner im Umkreis (Stampfen: weiter, mit
## Stoß von der Mitte weg); Schutzgeist stößt Gegner nahe der Figur weg.
func _strike_target(
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	damage: float,
	crit_chance: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.spirit_talents
	var struck: Array[TargetCandidate] = [target]
	if talents.form == EmberSpiritsTalents.Form.COLOSSUS:
		struck = EmberBeamForms.find_in_radius(
			target.position, enemies, talents.colossus_radius_px * stats.area_factor
		)
	var hits: Array[AbilityHit] = []
	for enemy in struck:
		var hit := _roll_hit(enemy.id, damage, crit_chance, stats, rng)
		if talents.colossus_push_px > 0.0 and talents.form == EmberSpiritsTalents.Form.COLOSSUS:
			var away := enemy.position - target.position
			if away.is_zero_approx():
				away = target.position - origin
			_add_push(hit, away, talents.colossus_push_px)
		_guard(hit, enemy.position, origin, talents)
		hits.append(hit)
	return hits


## Ansturm: der Faktor aller Stöße dieses Angriffs (Sturmangriff: jeder n-te doppelt); 0 ohne
## Ansturm (dann teilen sich die Geister die nächsten Gegner wie sonst).
func _get_charge_factor(evolution: SpellEvolutionEffect) -> float:
	if evolution == null or evolution.carrier != SpellEvolutionEffect.Carrier.SPIRIT_CHARGE:
		return 0.0
	_charges += 1
	var factor := evolution.get_damage_factor()
	if evolution.every_nth > 0 and _charges % evolution.every_nth == 0:
		factor *= 2.0
	return factor


## Der Faktor eines Geists: Brandopfer, Trauerglut und Feuertaufe (sein erster Stoß).
func _get_spirit_factor(spirit: int, talents: EmberSpiritsTalents) -> float:
	var factor := 1.0 + talents.offering_damage_percent / 100.0
	factor *= 1.0 + _mourning_left_ms.size() * talents.mourning_damage_percent / 100.0
	if _pack.take_fresh(spirit) and talents.baptism_damage_percent > 0.0:
		factor *= talents.baptism_damage_percent / 100.0
	return factor


## Übermacht: mehr je Treffer eines anderen Geists am selben Ziel in diesem Takt, gedeckelt.
static func _get_overpower_factor(struck_before: int, talents: EmberSpiritsTalents) -> float:
	var percent := minf(struck_before * talents.overpower_percent, talents.overpower_max_percent)
	return 1.0 + percent / 100.0


## Glutfährte: Gegner auf der Linie des Sturzes (ohne das Ziel) nehmen einen Anteil als Nebentakt,
## ohne Krit; ihr Zustand wie ein Stoß.
static func _trail(
	origin: Vector2,
	target: TargetCandidate,
	enemies: Array[TargetCandidate],
	damage: float,
	talents: EmberSpiritsTalents
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	if talents.trail_width_px <= 0.0:
		return hits
	for enemy in EmberBeamForms.find_on_line(
		origin,
		target.position,
		enemies,
		talents.trail_width_px,
		target.id,
		talents.trail_max_targets
	):
		var hit := AbilityHit.create(enemy.id, damage * talents.trail_damage_percent / 100.0)
		hit.is_minor_tick = true
		hits.append(hit)
	return hits


## Kugeln landen: Jede Treffer-Kugel ist ein Treffer mit eigenem Krit-Wurf (mit Erbe wie ein
## Stoß); eine Kugel der Geister lässt mit Lichterbrut ein Irrlicht am Ort.
func _land_orbs(
	delta_ms: float,
	origin: Vector2,
	in_range: Array[TargetCandidate],
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.spirit_talents
	var hits: Array[AbilityHit] = []
	if _orbs.get_orb_count() == 0:
		return hits
	var speed := talents.wisp_speed_px * (1.0 + stats.companion_shape.dive_speed_percent / 100.0)
	for impact in _orbs.advance(delta_ms, enemies, speed, talents.wisp_radius_px):
		var target := impact.target
		var hit := _roll_hit(target.id, impact.damage, impact.crit_chance, stats, rng)
		hit.meter_source = DamageMeterSource.create(get_source_id(), DamageMeterSource.PART_ORB)
		_guard(hit, target.position, origin, talents)
		hits.append(hit)
		_note_collect(target.position, talents)
		if impact.kind == EmberSpiritOrbs.Kind.BROOD:
			continue
		hits.append_array(
			_claim_part(
				_inherited_hits(target, in_range, enemies, impact.damage, stats, rng),
				DamageMeterSource.PART_INHERIT
			)
		)
		if impact.kind != EmberSpiritOrbs.Kind.SPIRIT:
			continue
		_frame_kinds[target.id] = HitKind.ORB
		if talents.brood_lifetime_ms > 0.0:
			_orbs.add_wisp(target.position, talents.brood_lifetime_ms, talents.brood_max_count)
	return hits


## Lichterbrut: Jedes Irrlicht schießt im Takt eine Kugel auf den nächsten Gegner im Umkreis.
func _shoot_from_brood(
	enemies: Array[TargetCandidate],
	range_px: float,
	hit_damage: float,
	stats: EffectiveAbilityStats
) -> void:
	var talents := stats.spirit_talents
	for wisp in _orbs.get_wisp_positions():
		var target := Targeting.find_nearest_target(wisp, enemies, range_px)
		if target != null:
			_orbs.launch(
				wisp,
				target,
				hit_damage * talents.brood_damage_percent / 100.0,
				stats.crit_chance,
				EmberSpiritOrbs.Kind.BROOD,
				0.0
			)


## Die Folgen der Kills des letzten Bilds: Weiterjagen (ein Stoß auf den nächsten Gegner um den
## Toten) und Zwielicht (die Kugel fliegt zum nächsten Gegner weiter).
func _follow_kills(
	enemies: Array[TargetCandidate],
	range_px: float,
	hit_damage: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.spirit_talents
	var hits: Array[AbilityHit] = []
	for point in _chase_points:
		var prey := Targeting.find_nearest_target(point, enemies, talents.chase_radius_px)
		if prey != null:
			hits.append(
				_roll_hit(
					prey.id,
					hit_damage * talents.chase_damage_percent / 100.0,
					stats.crit_chance,
					stats,
					rng
				)
			)
	for point in _twilight_points:
		var next := Targeting.find_nearest_target(point, enemies, range_px)
		if next != null:
			_orbs.launch(
				point,
				next,
				hit_damage * talents.twilight_damage_percent / 100.0,
				stats.crit_chance,
				EmberSpiritOrbs.Kind.TWILIGHT,
				0.0
			)
	_chase_points = PackedVector2Array()
	_twilight_points = PackedVector2Array()
	return hits


## Erlöschende Geister: Opferglut und Wiederkehr explodieren, Trauerglut stapelt, Funkenmeer lässt
## Funken auf die nächsten Gegner stoßen.
func _burn_out(
	burned_out: Array[int],
	origin: Vector2,
	in_range: Array[TargetCandidate],
	enemies: Array[TargetCandidate],
	hit_damage: float,
	stats: EffectiveAbilityStats,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var talents := stats.spirit_talents
	var hits: Array[AbilityHit] = []
	for _spirit in burned_out:
		var center := in_range[0].position if not in_range.is_empty() else origin
		for burst in stats.companion_shape.get_burnout_bursts():
			_burst_points.append(center)
			hits.append_array(
				_burst(
					center, enemies, hit_damage * burst.x, burst.y * stats.area_factor, stats, rng
				)
			)
		_add_mourning(talents)
		var sparks := _find_in_range(center, in_range, INF).slice(0, talents.spark_count)
		for spark: TargetCandidate in sparks:
			hits.append(
				_roll_hit(
					spark.id,
					hit_damage * talents.spark_damage_percent / 100.0,
					stats.crit_chance,
					stats,
					rng
				)
			)
	return hits


## Jagdfieber und Weiterjagen nach dem Kill eines Stoßes an `at`.
func _hunt_on(at: Vector2) -> void:
	if _talents.hunt_speedup_percent > 0.0 and not _has_hunted:
		_pack.bring_forward(_talents.hunt_speedup_percent / 100.0)
		_has_hunted = true
	if _talents.chase_damage_percent > 0.0:
		_chase_points.append(at)


## Geisterschwarm: Jeder Kill seit dem letzten Bild ruft einen Geist auf Zeit, bis zur Grenze.
func _call_swarm(count: int, talents: EmberSpiritsTalents) -> void:
	var limit := talents.get_swarm_limit(count)
	for _kill in _kills:
		if _pack.get_temporary_count() >= limit:
			break
		_pack.add_temporary(talents.swarm_lifetime_ms * talents.get_lifetime_factor())
	_kills = 0


## Trauerglut: ein Stapel mehr; bei voller Zahl ersetzt er den, der als Nächstes abliefe.
func _add_mourning(talents: EmberSpiritsTalents) -> void:
	if talents.mourning_max_stacks <= 0:
		return
	if _mourning_left_ms.size() < talents.mourning_max_stacks:
		_mourning_left_ms.append(talents.mourning_duration_ms)
		return
	var shortest := 0
	for index in _mourning_left_ms.size():
		if _mourning_left_ms[index] < _mourning_left_ms[shortest]:
			shortest = index
	_mourning_left_ms[shortest] = talents.mourning_duration_ms


## Die Zeit der Stapel, Sammelorte und Irrlichter läuft.
func _advance_timers(delta_ms: float) -> void:
	var stacks := PackedFloat32Array()
	for left in _mourning_left_ms:
		if left - delta_ms > 0.0:
			stacks.append(left - delta_ms)
	_mourning_left_ms = stacks
	var points := PackedVector2Array()
	var times := PackedFloat32Array()
	for index in _collect_points.size():
		if _collect_left_ms[index] - delta_ms > 0.0:
			points.append(_collect_points[index])
			times.append(_collect_left_ms[index] - delta_ms)
	_collect_points = points
	_collect_left_ms = times
	_orbs.advance_wisps(delta_ms)


## Sammelgeister: Am Ort eines Stoßes sammelt der Geist eine Weile Kugeln ein.
func _note_collect(at: Vector2, talents: EmberSpiritsTalents) -> void:
	if talents.collect_radius_px <= 0.0:
		return
	_collect_points.append(at)
	_collect_left_ms.append(talents.collect_hold_ms)


## Letztes Geleit (nur am Hauptzauber): Unter der Schwelle heilt jeder Stoß, gedeckelt je Takt.
func _escort(talents: EmberSpiritsTalents) -> void:
	if not is_main or talents.escort_heal_percent <= 0.0:
		return
	if life_fraction >= talents.escort_life_percent / 100.0 or _escort_left_percent <= 0.0:
		return
	var heal := minf(talents.escort_heal_percent, _escort_left_percent)
	_heal_percent += heal
	_escort_left_percent -= heal


## Titan: Der Koloss bildet sich sofort neu; sonst wie die Begleiter-Runen es sagen.
func _get_reform_ms(shape: CompanionShape, talents: EmberSpiritsTalents) -> float:
	if talents.is_titan and talents.form == EmberSpiritsTalents.Form.COLOSSUS:
		return 0.0
	return shape.get_reform_ms(_config.reform_ms)


## Merkt sich, womit die Treffer dieses Bilds trafen (für die Kills im nächsten).
func _remember_kinds(hits: Array[AbilityHit]) -> void:
	for hit in hits:
		_last_hit_kind[hit.target_id] = _frame_kinds.get(hit.target_id, HitKind.OTHER)


## Vergisst Gegner, die es nicht mehr gibt (ihr Tod ist längst gemeldet).
func _forget_absent(enemies: Array[TargetCandidate]) -> void:
	var present: Dictionary[String, HitKind] = {}
	for enemy in enemies:
		if _last_hit_kind.has(enemy.id):
			present[enemy.id] = _last_hit_kind[enemy.id]
	_last_hit_kind = present


## Schutzgeist: Ein Treffer an einem Gegner nahe der Figur stößt ihn von ihr weg.
static func _guard(
	hit: AbilityHit, at: Vector2, origin: Vector2, talents: EmberSpiritsTalents
) -> void:
	if talents.guard_push_px <= 0.0 or origin.distance_to(at) > talents.guard_radius_px:
		return
	_add_push(hit, at - origin, talents.guard_push_px)


## Ein Stoß in `direction` über `push_px`; ein stärkerer am Treffer bleibt.
static func _add_push(hit: AbilityHit, direction: Vector2, push_px: float) -> void:
	if direction.is_zero_approx() or push_px <= hit.push.length():
		return
	hit.push = direction.normalized() * push_px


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
