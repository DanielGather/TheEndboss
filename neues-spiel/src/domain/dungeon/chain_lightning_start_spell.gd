class_name ChainLightningStartSpell
extends InstantStartSpell
## Der Kettenblitz als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 5.1): Wann gewirkt wird,
## entscheidet der Takt der Basisklasse (nächster Gegner in Reichweite, Abklingzeit, Salve); ein
## Wurf trifft sofort, ohne Flug, und springt zu bis zu `jump_count` weiteren Gegnern
## (`ChainLightningPath`). Findet er kein neues Ziel, endet die Kette. Blinkfeuer und Seelenernte
## zählt `InstantStartSpell`. Die Talente des Kettenblitz-Baums (nur im Dungeon,
## `EffectiveAbilityStats.chain_talents`) wirken auf die Kette (`ChainShape.with_talents`), Statik
## und Entladung über die Strecke, die die Figur seit dem letzten Wurf gelaufen ist, Nachzucken, die
## Sprünge des Wanderfunkens und die Kettenreaktion über `advance_ground`, Donnerkeil und
## Gewitterwand über `ChainLightningForms`. Zustand eines Laufs.

## Ist der nächste `strike` ein Wurf eines Trägers (Entwicklung, PRD Karten 9.1)? Dann gelten
## die Talente nur für deinen eigenen Wurf nicht: Statik und Entladung verbrauchen keine Ladung,
## Restladung bleibt scharf. Der Aufrufer setzt es vor jedem Wurf.
var is_carrier_strike: bool = false

var _config: ChainLightningConfig
## Der Weg des letzten Wurfs (Mitten der getroffenen Gegner in ihrer Reihenfolge), für die Anzeige.
var _last_path: PackedVector2Array = PackedVector2Array()
## Die Glieder des letzten Wurfs (mit den Gabeln der Rune Gabelblitz), für die Anzeige.
var _last_links: Array[SpellImpact] = []
## Die Explosionen des Runenworts Kugelblitz im letzten Wurf (nur für die Optik).
var _last_blasts: Array[SpellImpact] = []
## Die Nachzuckungen (Talent Nachzucken), die noch warten.
var _twitches: ChainTwitches = ChainTwitches.new()
## Die Sprünge des Wanderfunkens (und was an seinem Ende explodiert), die noch warten.
var _delayed: ChainTwitches = ChainTwitches.new()
## Die Würfe, deren Kettenreaktion noch aussteht.
var _reactions: Array[ChainReaction] = []
## Was die Optik von Wanderfunke und Kettenreaktion erst beim Landen zeigt.
var _late: ChainLateStrikes = ChainLateStrikes.new()
## Stand die Figur im letzten Bild still (Talent Auge des Sturms)?
var _is_standing: bool = false
## Ist die Figur seit dem letzten Wurf geblinkt (Talent Sturmlauf)?
var _has_blinked: bool = false
## Darf der nächste Einschlag die Abklingzeit verkürzen (Talent Restladung, einmal je Wurf)?
var _is_residual_armed: bool = true
## Die Strecke, die die Figur seit dem letzten Wurf gelaufen ist (Talent Statik; ein Blink zählt
## mit), und wo sie zuletzt stand.
var _walked_px: float = 0.0
var _last_figure_position: Vector2 = Vector2.INF
## Karte Rückkopplung: Heilung in Prozent des Lebens, die die Welt noch nicht abgeholt hat.
var _feedback_heal_percent: float = 0.0


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(
	config: ChainLightningConfig, crit_shots_after_blink: int
) -> ChainLightningStartSpell:
	var spell := ChainLightningStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.CHAIN_LIGHTNING


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_CHAIN_LIGHTNING


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.chain_lightning


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_chain_lightning(
		stats, get_cooldown(), stats.chain_shape.get_jump_count(_config)
	)


func note_figure_position(position: Vector2) -> void:
	_is_standing = false
	if _last_figure_position != Vector2.INF:
		_walked_px += _last_figure_position.distance_to(position)
		_is_standing = position.is_equal_approx(_last_figure_position)
	_last_figure_position = position


func on_blink() -> void:
	super()
	_has_blinked = true


## Wie beim Basiszauber; mit Sturmlauf ist der Wurf nach einem Blink sofort bereit. Ein neuer Wurf
## darf die Abklingzeit wieder über Restladung verkürzen.
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	if _has_blinked and stats.chain_talents.ready_after_blink:
		auto_cast.cooldown.start_ms(0.0)
	_has_blinked = false
	var target := super(delta_ms, origin, enemies, stats, while_no_target)
	if target != null:
		_is_residual_armed = true
	return target


## Ein Bild dessen, was ein Wurf nachwirken lässt: die fälligen Nachzuckungen und Sprünge des
## Wanderfunkens an Gegnern, die noch leben, und die Sprünge der Kettenreaktion.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	_late.advance(delta_ms, enemies)
	var hits := _twitches.advance(delta_ms, enemies)
	hits.append_array(_delayed.advance(delta_ms, enemies))
	var waiting: Array[ChainReaction] = []
	for reaction in _reactions:
		hits.append_array(_react(reaction, delta_ms, enemies))
		if not reaction.is_done():
			waiting.append(reaction)
	_reactions = waiting
	return hits


## Die Sprünge einer Kettenreaktion in diesem Bild als Treffer (zucken mit Nachzucken nach).
func _react(
	reaction: ChainReaction, delta_ms: float, enemies: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var jumps := reaction.advance(delta_ms, enemies)
	_late.add_strike(reaction.get_start_position(), jumps)
	for jump in jumps:
		hits.append(
			AbilityHit.create(
				enemies[jump.target_index].id, jump.damage_roll.damage, jump.damage_roll.is_crit
			)
		)
	_queue_twitches(hits, reaction.stats, PackedFloat32Array())
	_claim_part(hits, DamageMeterSource.PART_CHAIN_REACTION)
	return _attribute(hits, reaction.stats)


## Ein Wurf: der erste Einschlag im Gegner `first_target_id` (ist er inzwischen tot, im nächsten
## Gegner in Reichweite von `origin`), dann die Sprünge oder die Form des vierten Rangs, mit den
## Ketten-Runen und den Talenten der Werte (`EffectiveAbilityStats.chain_shape`, `chain_talents`).
## Jeder Treffer würfelt seinen Krit selbst. Der Wurf verbraucht die Ladung der Statik; der
## Kugelblitz zündet am Ende der Kette vor dem Rückschlag. Gibt die Treffer zurück, die sofort
## landen; die Sprünge des Wanderfunkens kommen später über `advance_ground`.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	_last_path = PackedVector2Array()
	_last_links = []
	_last_blasts = []
	var first_index := _find_index(first_target_id, origin, enemies, stats.range_px)
	if first_index < 0:
		return [] as Array[AbilityHit]
	var talents := stats.chain_talents
	var charge_factor := 1.0
	var is_discharge := false
	if not is_carrier_strike:
		charge_factor += talents.get_static_bonus_percent(_walked_px) / 100.0
		is_discharge = talents.discharges and talents.is_fully_charged(_walked_px)
		_walked_px = 0.0
	var centers: Array[Vector2] = []
	var radii := PackedFloat32Array()
	var jumpable: Array[bool] = []
	var shocked: Array[bool] = []
	var frozen: Array[bool] = []
	for enemy in enemies:
		centers.append(enemy.position)
		radii.append(enemy.radius)
		jumpable.append(true)
		shocked.append(enemy.is_shocked)
		frozen.append(enemy.is_frozen)
	var roll_stats := _take_roll_stats(stats).with_damage_factor(charge_factor)
	var bonus_jumps := talents.standing_extra_jumps if _is_standing else 0
	var shape := stats.chain_shape.with_talents(talents, shocked, bonus_jumps, frozen)
	var links := ChainLightningPath.link_chain(
		first_index,
		centers,
		radii,
		jumpable,
		roll_stats.damage,
		_config,
		false,
		roll_stats,
		rng,
		shape
	)
	_add_form_strikes(links, centers, radii, stats, roll_stats, shape, rng)
	if is_discharge and stats.trade_shape.allows_crit():
		ChainLightningPath.force_first_crit(links, roll_stats.crit_damage)
	var thunder := ChainLightningForms.world_thunder_strikes(
		links, centers, radii, talents, roll_stats, rng
	)
	var extra_hits := RuneWordHits.ball_lightning_in_crowd(links, enemies, stats.rune_words)
	var overload_factor := ChainLightningForms.get_overload_factor(
		_count_targets(links + thunder, extra_hits, enemies), talents
	)
	if overload_factor != 1.0:
		ChainLightningForms.scale_links(links, overload_factor)
		ChainLightningForms.scale_links(thunder, overload_factor)
		for hit in extra_hits:
			hit.amount *= overload_factor
		roll_stats = roll_stats.with_damage_factor(overload_factor)
	_last_blasts = RuneWordHits.ball_lightning_marks(links, stats.rune_words)
	_last_blasts.append_array(_world_thunder_marks(links, talents))
	_last_blasts.append_array(_wall_marks(links[0], centers, stats))
	var end_link := _get_main_end(links)
	ChainLightningPath.add_return_strike(
		links,
		roll_stats.damage * shape.get_first_hit_factor(),
		talents.return_damage_percent,
		roll_stats,
		rng
	)
	_last_links = links
	var delays := ChainLightningForms.get_link_delays(
		links, talents.wander_step_ms if talents.is_wandering() else 0.0
	)
	var hits: Array[AbilityHit] = []
	var link_ids: Array[String] = []
	for index in links.size():
		var link := links[index]
		link.delay_ms = delays[index]
		link_ids.append(enemies[link.target_index].id)
		var hit := AbilityHit.create(
			enemies[link.target_index].id, link.damage_roll.damage, link.damage_roll.is_crit
		)
		if talents.form == ChainLightningTalents.Form.THUNDER_WALL:
			hit.status_duration_factor = talents.wall_status_duration_factor
		hits.append(hit)
		_last_path.append(link.position)
	_queue_twitches(hits, stats, delays)
	_feed_back(link_ids, shape, origin)
	for strike_link in thunder:
		var thunder_hit := AbilityHit.create(
			enemies[strike_link.target_index].id,
			strike_link.damage_roll.damage,
			strike_link.damage_roll.is_crit
		)
		thunder_hit.meter_source = DamageMeterSource.create(
			get_source_id(), DamageMeterSource.PART_THUNDER
		)
		extra_hits.append(thunder_hit)
	_attribute(hits, stats)
	_attribute(extra_hits, stats)
	if not is_carrier_strike:
		_spend_residual_charge(hits, extra_hits, stats)
	var last_delay := 0.0
	for delay in delays:
		last_delay = maxf(last_delay, delay)
	if last_delay > 0.0:
		_late.add_cast(links, link_ids, _last_blasts)
	_note_reaction(hits, extra_hits, end_link, enemies, stats, shape, roll_stats, last_delay, rng)
	return _land_or_wait(hits, delays, extra_hits, last_delay)


## Die Heilung der Rückkopplung seit dem letzten Abholen (Prozent des Lebens); danach 0.
func take_heal_percent() -> float:
	var percent := _feedback_heal_percent
	_feedback_heal_percent = 0.0
	return percent


## Rückkopplung (PRD Karten, Builds und Entwicklungen 7): Der letzte Sprung springt zur Figur
## (`origin`) zurück; je getroffenem Gegner heilt sie `feedback_heal_percent` % ihres Lebens.
func _feed_back(link_ids: Array[String], shape: ChainShape, origin: Vector2) -> void:
	if shape.feedback_heal_percent <= 0.0 or link_ids.is_empty():
		return
	var unique: Dictionary[String, bool] = {}
	for link_id in link_ids:
		unique[link_id] = true
	_feedback_heal_percent += shape.feedback_heal_percent * unique.size()
	_last_path.append(origin)


## Donnerkeil (weitere Einschläge im ersten Ziel, so viele wie die Kette Sprünge hätte) und
## Gewitterwand (die Linie von der Figur durch das Ziel) hinter dem ersten Einschlag, vor den
## Gabeln. Ohne diese Formen nichts.
func _add_form_strikes(
	links: Array[SpellImpact],
	centers: Array[Vector2],
	radii: PackedFloat32Array,
	stats: EffectiveAbilityStats,
	roll_stats: SpellCombatStats,
	shape: ChainShape,
	rng: RandomNumberGenerator
) -> void:
	var talents := stats.chain_talents
	var first_hit_damage := roll_stats.damage * shape.get_first_hit_factor()
	var strikes: Array[SpellImpact] = []
	if talents.form == ChainLightningTalents.Form.THUNDERBOLT:
		strikes = ChainLightningForms.thunderbolt_strikes(
			links[0],
			shape.get_jump_count(_config),
			talents.thunderbolt_percent,
			first_hit_damage,
			talents.crit_step_points,
			stats.trade_shape.allows_crit(),
			roll_stats,
			rng
		)
	elif talents.form == ChainLightningTalents.Form.THUNDER_WALL:
		var skip: Dictionary[int, bool] = {}
		for link in links:
			skip[link.target_index] = true
		var origin := _last_figure_position
		if origin == Vector2.INF:
			origin = centers[links[0].target_index]
		strikes = ChainLightningForms.wall_strikes(
			links[0].target_index,
			origin,
			centers,
			radii,
			skip,
			ChainLightningForms.WallLine.create(talents, first_hit_damage, stats.range_px),
			roll_stats,
			rng
		)
	for index in strikes.size():
		links.insert(1 + index, strikes[index])


## Weltendonner: eine Blitzkugel um das erste Ziel für die Optik (wie der Kugelblitz); ohne leer.
static func _world_thunder_marks(
	links: Array[SpellImpact], talents: ChainLightningTalents
) -> Array[SpellImpact]:
	var marks: Array[SpellImpact] = []
	if talents.world_thunder_radius_px <= 0.0:
		return marks
	var first := links[0]
	var mark := SpellImpact.create(first.target_index, first.position, first.damage_roll, true)
	mark.blast_radius_px = talents.world_thunder_radius_px
	mark.blast_center = first.position
	marks.append(mark)
	return marks


## Gewitterwand: die Linie für die Optik, von der Figur durch das erste Ziel bis zur Reichweite (mit
## Sturmwand auch dahinter), so breit wie die Wand; ohne die Form leer.
func _wall_marks(
	first: SpellImpact, centers: Array[Vector2], stats: EffectiveAbilityStats
) -> Array[SpellImpact]:
	var talents := stats.chain_talents
	if talents.form != ChainLightningTalents.Form.THUNDER_WALL:
		return [] as Array[SpellImpact]
	var target := centers[first.target_index]
	var origin := _last_figure_position if _last_figure_position != Vector2.INF else target
	var unit := Vector2.RIGHT if target.is_equal_approx(origin) else origin.direction_to(target)
	var mark := SpellImpact.create(
		first.target_index, origin + unit * stats.range_px, first.damage_roll, true
	)
	mark.wall_from = origin - unit * stats.range_px if talents.wall_both_directions else origin
	mark.wall_width_px = talents.get_wall_width_px()
	return [mark] as Array[SpellImpact]


## Das letzte Glied der Hauptkette (vor den Gabeln).
static func _get_main_end(links: Array[SpellImpact]) -> SpellImpact:
	var main_end := 1
	while main_end < links.size() and not links[main_end].from_first:
		main_end += 1
	return links[main_end - 1]


## Wie viele verschiedene Gegner diese Glieder und Treffer treffen (Überlast).
static func _count_targets(
	links: Array, hits: Array[AbilityHit], enemies: Array[TargetCandidate]
) -> int:
	var targets: Dictionary[String, bool] = {}
	for link: SpellImpact in links:
		targets[enemies[link.target_index].id] = true
	for hit in hits:
		targets[hit.target_id] = true
	return targets.size()


## Restladung: Trifft kein Treffer des Wurfs kritisch, wird die laufende Abklingzeit um den Anteil
## der vollen kürzer, einmal je geplantem Wurf (Kopien von Instabil und Zauberecho nicht noch
## einmal).
func _spend_residual_charge(
	hits: Array[AbilityHit], extra_hits: Array[AbilityHit], stats: EffectiveAbilityStats
) -> void:
	var percent := stats.chain_talents.residual_cooldown_percent
	if percent <= 0.0 or not _is_residual_armed:
		return
	_is_residual_armed = false
	for hit in hits + extra_hits:
		if hit.is_crit:
			return
	auto_cast.cooldown.shorten(stats.cooldown_ms * percent / 100.0)


## Kettenreaktion: merkt sich den Wurf, bis sein letzter Treffer gelandet ist.
func _note_reaction(
	hits: Array[AbilityHit],
	extra_hits: Array[AbilityHit],
	end_link: SpellImpact,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	shape: ChainShape,
	roll_stats: SpellCombatStats,
	wait_ms: float,
	rng: RandomNumberGenerator
) -> void:
	var max_jumps := stats.chain_talents.reaction_max_jumps
	if max_jumps <= 0:
		return
	var struck_ids: Array[String] = []
	for hit in hits + extra_hits:
		struck_ids.append(hit.target_id)
	var reaction := ChainReaction.create(
		struck_ids,
		enemies[end_link.target_index].id,
		end_link.position,
		ChainLightningForms.get_damage_before_crit(end_link, roll_stats.crit_damage),
		shape.get_jump_factor(_config),
		shape.get_jump_radius(_config),
		max_jumps,
		roll_stats,
		wait_ms,
		rng
	)
	reaction.stats = stats
	_reactions.append(reaction)


## Die Treffer ohne Wartezeit kommen sofort zurück, die des Wanderfunkens warten (`delays`); die
## Explosionen und Einschläge um das Ziel (`extra_hits`) nach `last_delay`.
func _land_or_wait(
	hits: Array[AbilityHit],
	delays: PackedFloat32Array,
	extra_hits: Array[AbilityHit],
	last_delay: float
) -> Array[AbilityHit]:
	var landing: Array[AbilityHit] = []
	for index in hits.size():
		if delays[index] > 0.0:
			_delayed.add(hits[index], delays[index])
		else:
			landing.append(hits[index])
	for hit in extra_hits:
		if last_delay > 0.0:
			_delayed.add(hit, last_delay)
		else:
			landing.append(hit)
	return landing


## Nachzucken: Jeder Treffer der Kette zuckt nach der Zeit des Talents (beim Wanderfunken nach
## seiner Landung, `delays`) mit seinem Anteil nach, als Takt mit dem Element der Werte (kein Krit,
## kein Zustand, kein Auslöser je Treffer, kein Stapel der Kunstwerke), dem Zauber zugeordnet. Ein
## Kill durch Zucken ist ein Kill des Kettenblitzes.
func _queue_twitches(
	link_hits: Array[AbilityHit], stats: EffectiveAbilityStats, delays: PackedFloat32Array
) -> void:
	var talents := stats.chain_talents
	if not talents.has_twitch():
		return
	for index in link_hits.size():
		var hit := link_hits[index]
		var twitch := AbilityHit.create(hit.target_id, hit.amount * talents.twitch_percent / 100.0)
		twitch.is_burn = true
		twitch.is_minor_tick = true
		twitch.element = stats.element
		twitch.source_ability_id = get_source_id()
		twitch.meter_source = DamageMeterSource.create(
			get_source_id(), DamageMeterSource.PART_TWITCH
		)
		var delay := delays[index] if index < delays.size() else 0.0
		_twitches.add(twitch, delay + talents.twitch_delay_ms)


## Der Weg des letzten Wurfs: die Mitten der getroffenen Gegner in ihrer Reihenfolge.
func get_last_path() -> PackedVector2Array:
	return _last_path


## Die Glieder des letzten Wurfs (Einschläge an den Mitten, Gabeln mit `from_first`).
func get_last_links() -> Array[SpellImpact]:
	return _last_links


## Die Explosionen des Kugelblitzes im letzten Wurf (Mitte und Umkreis), leer ohne das Wort.
func get_last_blasts() -> Array[SpellImpact]:
	return _last_blasts


## Was die Optik vom letzten Wurf sofort zeigt: die Glieder, dann die Explosionen und die Linie
## der Gewitterwand. Beim Wanderfunken nur die Glieder ohne Wartezeit; der Rest kommt beim Landen
## (`get_late_strikes`).
func get_last_strike_impacts() -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	var is_wandering := false
	for link in _last_links:
		if link.delay_ms > 0.0:
			is_wandering = true
		else:
			impacts.append(link)
	if not is_wandering:
		impacts.append_array(_last_blasts)
	return impacts


## Was in diesem Bild (seit dem letzten `advance_ground`) nachträglich landet: Sprünge des
## Wanderfunkens und der Kettenreaktion, je mit Ausgangspunkt.
func get_late_strikes() -> Array[ChainLateStrikes.Strike]:
	return _late.get_strikes()


## Der Index des Gegners mit dieser ID, sonst der des nächsten in Reichweite, sonst -1.
static func _find_index(
	target_id: String, origin: Vector2, enemies: Array[TargetCandidate], range_px: float
) -> int:
	for index in enemies.size():
		if enemies[index].id == target_id:
			return index
	var nearest := Targeting.find_nearest_target(origin, enemies, range_px)
	return enemies.find(nearest) if nearest != null else -1
