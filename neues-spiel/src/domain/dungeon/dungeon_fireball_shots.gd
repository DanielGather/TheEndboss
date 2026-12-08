class_name DungeonFireballShots
extends RefCounted
## Die Feuerbälle der Figur im Dungeon ohne Szene (`AbilityController.ts` in TheIdle, ohne die
## Zielwahl): Sie fliegen, treffen in der Menge der Gegner (`FireballFlight.strike_crowd`: erster
## berührter Gegner, Durchschlag, Explosion) und schlagen ein. Aus `DungeonFireball` herausgelöst,
## damit die Balancing-Simulation dieselben Feuerbälle ohne Szene fliegen lässt; die Szene zeigt sie
## (ein Geschoss je Feuerball, Einschläge, Pfützen). Zustand eines Laufs.
##
## Mit dem Talent Bumerang erlischt ein Feuerball nicht am Ende seiner Bahn (letzter Treffer,
## größte Reichweite oder Rand der Welt), sondern kehrt um und fliegt der Figur nach; bei ihr
## erlischt er ohne Einschlag, ebenso nach dem ersten Treffer auf dem Rückweg (ohne Durchschlag).
## Mit Splitterglut zerfällt er an seinem ersten Treffer in Splitter (`FireballShatter`, eigene
## Geschosse, die an ihrer Reichweite ohne Einschlag erlöschen); mit Glutsamen hinterlässt jeder
## direkte Treffer eine Feuerpfütze (`EmberPuddleField`), deren Takte mit den Treffern zurückkommen.
## Sonnenfeuer vergrößert den Trefferkreis (`FireballFlight.hit_radius_scale`); mit der Meisterkarte
## Korona legt der Feuerball entlang seiner Bahn einen Schweif aus Pfützen.

## Trefferradius und Rand der Welt.
var config: FireballConfig
## Die Kunstwerk-Effekte des Feuerballs (Zwillingsfeuer, Glutkern); sie gelten für den ganzen Lauf.
var effects: FireballEffects = FireballEffects.new()
## Blinkfeuer (Schlüsselknoten): die kritischen Schüsse nach einem Blink.
var blink_crits: BlinkCritShots = BlinkCritShots.create(0)

## Relikte (PRD_Relikte_Katalog 3.1, 3.2): jeder n-te Hauptschuss doppelt mit eigenem Zähler (0 =
## aus), Verzögerung und Winkel des zweiten Schusses, Rückwärtsschuss mit diesem Anteil am Schaden
## (0 = aus). Keine Kopien aus Mehrfachschuss für den Rückwärtsschuss.
var twin_wick_every_nth: int = 0
var twin_wick_delay_ms: float = 0.0
var twin_wick_angle_offset_rad: float = 0.0
var mirror_shot_damage: float = 0.0
## Die Meisterschaften der Figur (Geschosse, Flächen); die Feuerbälle der Figur tragen sie ab dem
## Abschuss. `null` = keine.
var specialization: SpecializationRules = null
## Wem die Treffer gehören: dem Start-Zauber, der diese Geschosse wirft (Feuerball oder Frostlanze,
## PRD Zauber, Auslöser, Runenwörter 4.1).
var source_id: StringName = AbilityHit.SOURCE_FIREBALL
## Die Frostlanze, wenn sie diese Geschosse wirft: Jedes Geschoss füllt mehr Kälte und zersplittert
## mit seinem direkten Treffer (`_mark`); `null` = der Feuerball.
var frost_lance: FrostLanceConfig = null
## Nachsetzen der Frostlanze (nur am Hauptzauber); `null` = keines.
var lance_follow_up: FrostLanceFollowUp = null
## Eiswände, Kristalle, Frostkaskaden und Eisgeburt der Frostlanze (`FrostLanceGround`).
var lance_ground: FrostLanceGround = FrostLanceGround.new()
## Notfrost: Steht die Figur unter der Schwelle des Talents? Setzt der Start-Zauber vor dem Wurf.
var lance_low_hp: bool = false
## Die Talente der Frostlanze des letzten Wurfs, seine Nummer und sein Stand (`FrostLanceShots`).
var _lance_talents: FrostLanceTalents = FrostLanceTalents.new()
var _lance_cast_count: int = 0
var _lance_cast: FrostLanceMark.Cast = FrostLanceMark.Cast.new()
var _wick_shot_count: int = 0
## Talent Ruhige Hand: wie lange die Figur schon steht (ms) und wo sie zuletzt war.
var _still_ms: float = 0.0
## Talent Letzte Glut: Faktor auf den Lebensraub der nächsten Schüsse.
var _lifesteal_factor: float = 1.0
## Stabeigenschaft Seelenernte: die Stapel und die Gegner des letzten Schritts (wer fehlt, ist tot).
var _soul_harvest: SoulHarvestStacks = SoulHarvestStacks.create(null)
var _known_enemy_ids: Dictionary[String, bool] = {}
var _last_player_position: Vector2 = Vector2.INF
var _has_moved: bool = false
var _flights: Array[FireballFlight] = []
var _pending_twins: Array[PendingTwin] = []
var _puddles: EmberPuddleField = EmberPuddleField.new()
## Zeitzünder: Geschosse, die in ihrem ersten Gegner stecken und gleich explodieren.
var _charges: DelayedBlastCharges = DelayedBlastCharges.new()
## Sog: der Zug je Gegner in diesem Schritt (Gegner-ID -> Verschiebung).
var _pulls: Dictionary[String, Vector2] = {}
## Splitter, die in diesem Schritt entstanden sind; sie starten nach der Schleife.
var _new_shards: Array[FireballFlight] = []
## Feuerbälle der Figur, die seit dem letzten Abholen nichts getroffen haben (`take_miss_count`).
var _miss_count: int = 0


## Der zweite Feuerball des Zwillingsfeuers, der auf seinen Start wartet.
class PendingTwin:
	var remaining_ms: float
	var flights: Array[FireballFlight]


static func create(fireball_config: FireballConfig) -> DungeonFireballShots:
	var shots := DungeonFireballShots.new()
	shots.config = fireball_config
	return shots


## Ein Schuss der Figur: die Salve, dazu was die Kunstwerk-Effekte daraus machen. Jeder Glutkern-
## Schuss macht seine Feuerbälle zu Glutkernen, jeder Zwillings-Schuss schickt dieselbe Salve noch
## einmal los (`delay`, leicht versetzt, eigener Wurf je Feuerball). Der Zähler gehört zum Lauf.
## Gibt die Feuerbälle zurück, die jetzt losfliegen.
func launch_shot(
	stats: EffectiveAbilityStats, base_angle_rad: float, muzzle: Vector2, rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	stats = _with_steady_hand(stats)
	_lance_talents = stats.lance_talents
	_lance_cast_count += 1
	_soul_harvest.set_trait(stats.talents.soul_harvest)
	stats = stats.with_damage_factor(_soul_harvest.get_damage_factor())
	var is_forced_crit := blink_crits.take_shot()
	var flights := FireballVolley.launch(stats, base_angle_rad, muzzle, rng, is_forced_crit)
	_lance_cast = FrostLanceShots.start_cast(flights, self, stats, rng, _lance_cast_count)
	for flight in flights:
		flight.lifesteal_coefficient *= _lifesteal_factor
		flight.specialization = specialization
	flights = _hold_back_delayed(flights)
	var relic_flights := _launch_relic_shots(stats, base_angle_rad, muzzle, rng, is_forced_crit)
	if not effects.has_any():
		launch_volley(flights)
		flights.append_array(relic_flights)
		return flights

	var plan := effects.plan_next_shot()
	if plan.is_ember_core:
		for flight in flights:
			effects.mark_ember_core(flight)
	launch_volley(flights)
	flights.append_array(relic_flights)
	if not plan.fires_twin:
		return flights

	var twin := PendingTwin.new()
	twin.remaining_ms = effects.get_twin_delay_ms()
	twin.flights = FireballVolley.launch(
		stats, base_angle_rad + effects.get_twin_angle_offset_rad(), muzzle, rng, is_forced_crit
	)
	for twin_flight in twin.flights:
		effects.mark_twin(twin_flight)
		twin_flight.specialization = specialization
	_pending_twins.append(twin)
	return flights


## Die Werte des nächsten Schusses mit Letzter Glut (`hp_fraction` = Anteil am Leben) und Feuertanz
## (die Figur hat sich im letzten Schritt bewegt).
func adapt(stats: EffectiveAbilityStats, hp_fraction: float) -> EffectiveAbilityStats:
	var adapted := stats
	var ember := stats.talents.last_ember
	_lifesteal_factor = 1.0
	if ember != null and hp_fraction < ember.hp_percent / 100.0:
		adapted = adapted.with_damage_factor(1.0 + ember.damage_percent / 100.0)
		_lifesteal_factor = 1.0 + ember.lifesteal_percent / 100.0
	var dance := stats.talents.fire_dance
	if dance != null and _has_moved:
		adapted = adapted.with_cooldown_factor(1.0 - dance.cooldown_percent / 100.0)
	return adapted


## Steht die Figur lange genug für die Ruhige Hand? Ohne das Talent (`null`) nie.
func is_steady(effect: SteadyHandEffect) -> bool:
	return effect != null and _still_ms >= effect.still_ms


## Ruhige Hand: mehr Schaden, wenn die Figur lange genug steht.
func _with_steady_hand(stats: EffectiveAbilityStats) -> EffectiveAbilityStats:
	var effect := stats.talents.steady_hand
	if not is_steady(effect):
		return stats
	return stats.with_damage_factor(1.0 + effect.damage_percent / 100.0)


## Zählt, wie lange die Figur an derselben Stelle steht.
func _track_standing(delta_ms: float, player_position: Vector2) -> void:
	var is_still := player_position.is_equal_approx(_last_player_position)
	_still_ms = _still_ms + delta_ms if is_still else 0.0
	_has_moved = not is_still and _last_player_position != Vector2.INF
	_last_player_position = player_position


## Seelenernte: Wer seit dem letzten Schritt aus der Liste der Gegner fehlt, ist gestorben (Gegner
## verschwinden nur durch ihren Tod); jeder gibt einen Stapel. Die Stapel laufen mit der Zeit ab.
func _track_kills(delta_ms: float, enemies: Array[TargetCandidate]) -> void:
	_soul_harvest.advance(delta_ms)
	var alive_ids: Dictionary[String, bool] = {}
	for enemy in enemies:
		alive_ids[enemy.id] = true
	var kills := 0
	for enemy_id in _known_enemy_ids:
		if not alive_ids.has(enemy_id):
			kills += 1
	_known_enemy_ids = alive_ids
	_soul_harvest.add(kills)


## Die Stapel der Seelenernte gerade (0 ohne die Stabeigenschaft).
func get_soul_harvest_count() -> int:
	return _soul_harvest.get_count()


## Die Schüsse der Relikte zu einem Hauptschuss: der Rückwärtsschuss (ein Feuerball, sofort, wird
## zurückgegeben) und jeder n-te Schuss ein zweiter wie ein Zwilling (wartet).
func _launch_relic_shots(
	stats: EffectiveAbilityStats,
	base_angle_rad: float,
	muzzle: Vector2,
	rng: RandomNumberGenerator,
	is_forced_crit: bool
) -> Array[FireballFlight]:
	var mirror: Array[FireballFlight] = []
	if mirror_shot_damage > 0.0:
		var mirror_stats := stats.with_damage_factor(mirror_shot_damage)
		var mirror_volley := FireballVolley.launch(
			mirror_stats, base_angle_rad + PI, muzzle, rng, is_forced_crit
		)
		mirror.append(mirror_volley[0])
		launch_volley(mirror)
	if twin_wick_every_nth <= 0:
		return mirror
	_wick_shot_count += 1
	if _wick_shot_count % twin_wick_every_nth != 0:
		return mirror
	var twin := PendingTwin.new()
	twin.remaining_ms = twin_wick_delay_ms
	twin.flights = FireballVolley.launch(
		stats, base_angle_rad + twin_wick_angle_offset_rad, muzzle, rng, is_forced_crit
	)
	_pending_twins.append(twin)
	return mirror


## Die Feuerbälle, die sofort fliegen; wer später startet (Stabeigenschaft Brennglas,
## `FireballFlight.launch_delay_ms`), wartet wie der Zwilling des Zwillingsfeuers auf seinen Start.
func _hold_back_delayed(flights: Array[FireballFlight]) -> Array[FireballFlight]:
	var immediate: Array[FireballFlight] = []
	for flight in flights:
		if flight.launch_delay_ms <= 0.0:
			immediate.append(flight)
			continue
		var delayed := PendingTwin.new()
		delayed.remaining_ms = flight.launch_delay_ms
		delayed.flights = [flight] as Array[FireballFlight]
		_pending_twins.append(delayed)
	return immediate


## Lässt die Feuerbälle einer Salve fliegen (alle an der Stabspitze, je mit eigener Richtung).
func launch_volley(flights: Array[FireballFlight]) -> void:
	_mark(flights)
	_flights.append_array(flights)


## Ein Schritt (das gedeckelte Delta): jeder Feuerball fliegt, trifft oder verlässt die Welt; einer
## auf dem Rückweg folgt der Figur (`player_position`). Die Treffer kommen in der Reihenfolge der
## Feuerbälle, dem Start-Zauber zugeordnet (`source_id`, meist `AbilityHit.SOURCE_FIREBALL`:
## seine Kills zählen für seinen Talentbaum), danach die Takte der Pfützen. Die Welt reicht von
## `world_origin` bis `world_origin + world_size` (der Spielbereich, `PlayArea`).
func advance(
	delta_ms: float,
	enemies: Array[TargetCandidate],
	world_size: Vector2,
	player_position: Vector2 = Vector2.ZERO,
	world_origin: Vector2 = Vector2.ZERO
) -> DungeonFireballStep:
	var world := Rect2(world_origin, world_size)
	_track_standing(delta_ms, player_position)
	_track_kills(delta_ms, enemies)
	var step := DungeonFireballStep.new()
	step.launched_flights = _release_due_twins(delta_ms)
	_flights.append_array(step.launched_flights)
	var hits: Array[AbilityHit] = lance_ground.advance(delta_ms, enemies)
	_new_shards.append_array(lance_ground.take_births())
	var still_flying: Array[FireballFlight] = []
	for flight in _flights:
		if _advance_flight(flight, delta_ms, enemies, world, player_position, hits, step):
			still_flying.append(flight)
	_flights = still_flying
	if not _new_shards.is_empty():
		step.launched_flights.append_array(_new_shards)
		_flights.append_array(_new_shards)
		_new_shards = []
	hits.append_array(_explode_charges(delta_ms, enemies, step))
	_puddles.meter_source = DamageMeterSource.create(source_id, DamageMeterSource.PART_PUDDLE)
	hits.append_array(_puddles.advance(delta_ms, enemies))
	for explosion_position in _puddles.take_explosions():
		step.add_impact(explosion_position, Element.Kind.FIRE)
	step.hits = AbilityHit.attribute_all(hits, source_id)
	AbilityHit.claim_meter_all(
		step.hits, DamageMeterSource.create(source_id, DamageMeterSource.PART_DIRECT)
	)
	step.hits.append_array(_take_pulls())
	return step


## Die Feuerbälle in der Luft, in der Reihenfolge des Abschusses.
func get_flights() -> Array[FireballFlight]:
	return _flights


## Wie viele Feuerbälle der Figur seit dem letzten Aufruf die Welt ohne Treffer verlassen haben
## (Meisterschaft „Zweite Chance“); danach 0.
func take_miss_count() -> int:
	var count := _miss_count
	_miss_count = 0
	return count


## Die Feuerpfützen, die gerade brennen.
func get_puddles() -> Array[EmberPuddle]:
	return _puddles.get_puddles()


## Die steckenden Geschosse der Rune Zeitzünder (für die Anzeige).
func get_charges() -> Array[DelayedBlastCharges.Charge]:
	return _charges.get_charges()


## Der Trefferkreis dieses Feuerballs (Sonnenfeuer vergrößert ihn).
func get_hit_radius(flight: FireballFlight) -> float:
	return config.hit_radius * flight.hit_radius_scale * flight.get_size_growth()


## Ein Feuerball in diesem Schritt; seine Treffer kommen in `hits`, seine Einschläge in `step`. Gibt
## zurück, ob er weiterfliegt.
func _advance_flight(
	flight: FireballFlight,
	delta_ms: float,
	enemies: Array[TargetCandidate],
	world: Rect2,
	player_position: Vector2,
	hits: Array[AbilityHit],
	step: DungeonFireballStep
) -> bool:
	if flight.is_returning:
		flight.steer_toward(player_position)
	FireballShatter.seek(flight, enemies, delta_ms)
	FrostLanceShots.steer_fan(flight)
	ProjectileCourse.seek_in_crowd(flight, enemies, delta_ms)
	ProjectileCourse.pull_in_crowd(flight, enemies, delta_ms, _pulls)
	RuneWordShots.steer(flight)
	var from := flight.position
	flight.advance(delta_ms / 1000.0)
	hits.append_array(FrostLanceShots.chill_path(flight, from, enemies, get_hit_radius(flight)))
	_drop_trail(flight)
	var is_caught := (
		flight.is_returning
		and flight.position.distance_to(player_position) <= flight.talents.boomerang_catch_radius_px
	)
	if is_caught or flight.is_spent_shard():
		return false
	var strike := flight.strike_crowd(enemies, get_hit_radius(flight))
	if strike != null and _ends_at_strike(flight, strike, enemies, hits, step):
		return false
	if (strike != null and strike.ends_flight) or FrostLanceShots.ends_at_range(flight):
		return _turn_back_or_end(flight, flight.position, step)
	if strike != null:
		RuneWordShots.hunt_in_crowd(flight, enemies)
	if flight.can_turn_back() and flight.has_reached_range():
		flight.turn_back()
	if not flight.is_returning and ProjectileCourse.bounce(flight, world):
		_new_shards.append_array(RuneWordShots.split_on_bounce(flight))
		return true
	var status := flight.get_status_in(null, config.hit_radius, world, config.arena_exit_margin)
	if status == FireballFlight.Status.LEFT_ARENA and not flight.is_returning:
		var is_extra := (
			flight.is_twin or flight.is_shard() or flight.is_split_part or flight.is_carrier
		)
		if not is_extra and not flight.has_struck_a_target():
			_miss_count += 1
		# Bahnende: Einschlag am Kartenrand statt außerhalb des sichtbaren Bereichs (PRD 6.2).
		return _turn_back_or_end(flight, flight.get_impact_position_in(world), step)
	return true


## Der Treffer eines Feuerballs: Er steckt (Zeitzünder) oder trifft (Treffer in `hits`, Pfütze) und
## zerfällt vielleicht in Splitter. Gibt zurück, ob er damit endet (Einschlag an seiner Stelle).
func _ends_at_strike(
	flight: FireballFlight,
	strike: CrowdStrike,
	enemies: Array[TargetCandidate],
	hits: Array[AbilityHit],
	step: DungeonFireballStep
) -> bool:
	if _sticks(flight, strike, enemies):
		step.add_impact(flight.position, flight.element)
		return true
	FrostLanceShots.note_strike(flight, strike.hits[0])
	_claim_strike(flight, strike.hits)
	hits.append_array(strike.hits)
	hits.append_array(FrostLanceShots.burst_core(flight, strike.hits[0], enemies))
	_seed_puddle(flight, strike.hits[0].amount)
	if flight.get_shatter_count() <= 0:
		return false
	_new_shards.append_array(FireballShatter.split(flight, strike.hits[0].amount))
	step.add_impact(flight.position, flight.element)
	return true


## Die Teile eines Treffers im Damage-Meter: der direkte Treffer und die Explosion um ihn, bei
## einem Splitter (Splitterglut, Suchsplitter) beides „Splitter“.
func _claim_strike(flight: FireballFlight, strike_hits: Array[AbilityHit]) -> void:
	var main_part := (
		DamageMeterSource.PART_SHARD if flight.is_shard() else DamageMeterSource.PART_DIRECT
	)
	var splash_part := (
		DamageMeterSource.PART_SHARD if flight.is_shard() else DamageMeterSource.PART_SPLASH
	)
	for index in strike_hits.size():
		strike_hits[index].meter_source = DamageMeterSource.create(
			source_id, main_part if index == 0 else splash_part
		)


## Zeitzünder: Hat das Geschoss die Rune (und ist kein Splitter), bleibt es im getroffenen Gegner
## stecken, statt zu treffen (kein Durchschlag, keine Explosion, kein Zerfallen); die Ladung trägt
## den Schaden seines Treffers mal den Anteil der Rune. Gibt zurück, ob es steckt.
func _sticks(flight: FireballFlight, strike: CrowdStrike, enemies: Array[TargetCandidate]) -> bool:
	if (
		flight.rune_course == null
		or not flight.rune_course.has_delayed_blast()
		or flight.is_shard()
	):
		return false
	var main_hit := strike.hits[0]
	for enemy in enemies:
		if enemy.id == main_hit.target_id:
			var share := flight.rune_course.delayed_blast_percent / 100.0
			_charges.add(flight, enemy.id, enemy.position, main_hit.amount * share)
			return true
	return false


## Zeitzünder: Die Ladungen wandern mit ihren Gegnern; fällige explodieren und treffen jeden Gegner
## im Umkreis (sein Radius zählt mit) mit dem Schaden der Ladung. Der Treffer am Gegner, in dem sie
## steckte, zählt wie der direkte Treffer des Geschosses (Lebensraub, Zersplittern der Frostlanze),
## die übrigen wie seine Explosion.
func _explode_charges(
	delta_ms: float, enemies: Array[TargetCandidate], step: DungeonFireballStep
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	if _charges.is_empty():
		return hits
	var centers: Dictionary[String, Vector2] = {}
	for enemy in enemies:
		centers[enemy.id] = enemy.position
	var charge_source := DamageMeterSource.create(source_id, DamageMeterSource.PART_DELAYED_BLAST)
	for charge in _charges.advance(delta_ms, centers):
		var flight := charge.flight
		step.add_impact(charge.position, flight.element)
		for enemy_id in Targeting.find_enemies_in_radius(
			charge.position, enemies, charge.radius_px
		):
			var hit := AbilityHit.create(
				enemy_id, charge.damage_roll.damage, charge.damage_roll.is_crit
			)
			hit.lifesteal_coefficient = flight.explosion_lifesteal_coefficient
			if enemy_id == charge.target_key:
				hit.lifesteal_coefficient = flight.lifesteal_coefficient
				hit.shatter_share = flight.shatter_share
				hit.shatter_radius_px = flight.shatter_radius_px
			hit.talents = flight.talents
			hit.element = flight.element
			hit.status_power_bonus = flight.status_power_bonus
			hit.corruption = flight.corruption
			hit.chill_factor = flight.chill_factor
			hit.lance = flight.lance
			hit.meter_source = charge_source
			hits.append(hit)
	return hits


## Sog: je gezogenem Gegner ein Treffer ohne Schaden, der ihn verschiebt (ohne Element, ohne
## Lebensraub, keinem Zauber zugeordnet und für Auslöser je Treffer bedeutungslos wie ein kleiner
## Takt).
func _take_pulls() -> Array[AbilityHit]:
	var pulls: Array[AbilityHit] = []
	for enemy_id: String in _pulls:
		var pull := AbilityHit.create(enemy_id, 0.0)
		pull.push = _pulls[enemy_id]
		pull.lifesteal_coefficient = 0.0
		pull.is_minor_tick = true
		pulls.append(pull)
	_pulls.clear()
	return pulls


## Das Ende der Bahn: Einschlag an `impact_position`; mit Bumerang kehrt er danach um und fliegt
## weiter, sonst erlischt er (Gletscher: dort steht eine Eiswand). Gibt zurück, ob er weiterfliegt.
func _turn_back_or_end(
	flight: FireballFlight, impact_position: Vector2, step: DungeonFireballStep
) -> bool:
	step.add_impact(impact_position, flight.element)
	lance_ground.add_wall(flight, impact_position)
	if not flight.can_turn_back():
		return false
	flight.turn_back()
	return true


## Glutsamen: Ein direkter Treffer des Feuerballs (nicht eines Splitters) hinterlässt eine
## Feuerpfütze mit einem Anteil von `hit_damage`.
func _seed_puddle(flight: FireballFlight, hit_damage: float) -> void:
	if flight.talents == null or flight.talents.ember_seed == null or flight.is_shard():
		return
	_puddles.spawn(flight.position, hit_damage, flight.talents.ember_seed, flight.talents)


## Korona: Je `korona_drop_interval_px` Flugstrecke legt der Feuerball (nicht ein Splitter) eine
## Pfütze seines Schweifs mit einem Anteil seines Schadens.
func _drop_trail(flight: FireballFlight) -> void:
	if flight.talents == null or flight.talents.korona_trail == null or flight.is_shard():
		return
	while flight.traveled_px >= flight.next_trail_drop_px:
		_puddles.spawn(flight.position, flight.damage_roll.damage, flight.talents.korona_trail)
		flight.next_trail_drop_px += flight.talents.korona_drop_interval_px


## Geschosse der Frostlanze: Alle ihre Treffer füllen mehr Kälte; der direkte Treffer zersplittert,
## außer beim zweiten Geschoss des Zwillingsfeuers (ein Kunstwerk; im Boss-Kampf ein
## Effekt-Treffer); dazu tragen sie die Talente ihres Baums (`FrostLanceShots`). Beim Feuerball
## nichts.
func _mark(flights: Array[FireballFlight]) -> void:
	if frost_lance == null:
		return
	for flight in flights:
		FrostLanceShots.mark(
			flight, frost_lance, _lance_talents, lance_follow_up, _lance_cast, lance_ground
		)


## Lässt die wartenden Zwillinge laufen; gibt die zurück, die jetzt starten.
func _release_due_twins(delta_ms: float) -> Array[FireballFlight]:
	var released: Array[FireballFlight] = []
	var still_waiting: Array[PendingTwin] = []
	for twin in _pending_twins:
		twin.remaining_ms -= delta_ms
		if twin.remaining_ms <= 0.0:
			_mark(twin.flights)
			released.append_array(twin.flights)
		else:
			still_waiting.append(twin)
	_pending_twins = still_waiting
	return released
