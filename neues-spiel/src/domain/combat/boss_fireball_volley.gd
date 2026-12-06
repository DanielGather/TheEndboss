class_name BossFireballVolley
extends RefCounted
## Die Feuerbälle der Figur im Boss-Kampf als Entscheidung: Abklingzeit und Abschuss
## (`FireballAttack`), die Features der Schlüsselknoten (`BossFireballBoost`, `BlinkCritShots`), die
## Kunstwerk-Effekte (`FireballEffects`: Zwillingsfeuer, Glutkern), die Feuerbälle in der Luft,
## Treffer mit Durchschlag und Explosion und Fehlschüsse. Aus `FireballWeapon` in die Domain
## gezogen (PRD Balancing-Simulation 1), damit die Arena und die Simulation dieselbe Logik nutzen;
## die Waffe zeigt nur noch, was hier geschieht.
##
## `advance` gibt die Ereignisse eines Frames in der Reihenfolge zurück, in der sie geschehen
## (Einschlag, Treffer, Effekt-Treffer, Fehlschuss); was ein Treffer anrichtet, entscheidet der
## Aufrufer. Zustand eines Echtzeit-Kampfs.

## Die Kunstwerk-Effekte des Feuerballs (gelten für den ganzen Kampf).
var effects: FireballEffects = FireballEffects.new()
## Die Features der Schlüsselknoten des Passivbaums.
var boost: BossFireballBoost = BossFireballBoost.new()
## Blinkfeuer: die kritischen Schüsse nach einem Blink.
var blink_crits: BlinkCritShots = BlinkCritShots.create(0)
## Die Meisterschaften der Figur (Geschosse, Flächen); jeder Feuerball trägt sie ab dem Abschuss.
## `null` = keine.
var specialization: SpecializationRules = null

## Tempo, Basis-Abklingzeit, Trefferradius und Rand der Arena. Trefferradius und Rand gelten je
## Frame (die Abklingzeit nimmt die Basis beim Erzeugen).
var config: FireballConfig = null

var _attack: FireballAttack = null
## Der Schussrhythmus (gleichmäßig oder die Salve eines Stabs, aus dem `boost`).
var _pattern: CastPattern = CastPattern.new()
var _flights: Array[FireballFlight] = []
var _pending_twins: Array[PendingTwin] = []
## Zeitzünder: Feuerbälle, die in ihrem ersten Ziel stecken und gleich explodieren.
var _charges: DelayedBlastCharges = DelayedBlastCharges.new()
## Stabeigenschaft Seelenernte: Jeder Treffer gibt einen Stapel mit mehr Schaden.
var _soul_harvest: SoulHarvestStacks = SoulHarvestStacks.create(null)


## Eine Salve ohne Feuerbälle in der Luft mit diesen Werten (Tempo, Basis-Abklingzeit,
## Trefferradius, Rand der Arena).
static func create(config: FireballConfig) -> BossFireballVolley:
	var volley := BossFireballVolley.new()
	volley.config = config
	volley._attack = FireballAttack.create(config)
	return volley


## Darf jetzt geworfen werden?
func can_throw() -> bool:
	return _attack.can_throw()


## Startet die Abklingzeit (Basis aus der Config, `cooldown_reduction` aus den Endwerten); ein
## Schlüsselknoten verkürzt sie weiter, die Stabeigenschaft Salve gibt ihr den Rhythmus.
func start_cooldown(cooldown_reduction: float) -> void:
	var base_ms := (
		Cooldown.calculate_cooldown_ms(config.base_cooldown_s, cooldown_reduction)
		* boost.cooldown_multiplier
	)
	_attack.cooldown.start_ms(
		_pattern.next_cooldown_ms(base_ms, boost.volley_shots, boost.volley_interval_ms)
	)


## Die Abklingzeit des Feuerballs.
func get_cooldown() -> AbilityCooldown:
	return _attack.cooldown


## Die volle Abklingzeit eines Schusses mit dieser Verringerung, mit den Schlüsselknoten (ohne den
## Rhythmus einer Salve).
func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return (
		Cooldown.calculate_cooldown_ms(config.base_cooldown_s, cooldown_reduction)
		* boost.cooldown_multiplier
	)


## Die Feuerbälle in der Luft, in der Reihenfolge des Abschusses.
func get_flights() -> Array[FireballFlight]:
	return _flights.duplicate()


## Die steckenden Geschosse der Rune Zeitzünder (für die Anzeige).
func get_charges() -> Array[DelayedBlastCharges.Charge]:
	return _charges.get_charges()


## Ein Feuerball an `origin` in Richtung `direction_rad` mit eigenem Wurf aus `rng`, dazu die
## zusätzlichen Feuerbälle der Schlüsselknoten im Fächer; ein Zwillings-Schuss wartet auf seinen
## Start, ein Glutkern ist größer und explodiert. Gibt die Feuerbälle zurück, die jetzt fliegen.
func launch(
	origin: Vector2, direction_rad: float, stats: SpellCombatStats, rng: RandomNumberGenerator
) -> Array[FireballFlight]:
	var launched: Array[FireballFlight] = []
	_soul_harvest.set_trait(boost.soul_harvest)
	var boosted := boost.apply_to_stats(stats, blink_crits.take_shot())
	boosted = SpellCombatStats.create(
		boosted.damage * _soul_harvest.get_damage_factor(),
		boosted.crit_chance,
		boosted.crit_damage,
		boosted.cooldown_reduction
	)
	var flight := _launch_boosted(origin, direction_rad, boosted, rng)
	var plan: FireballShotPlan = effects.plan_next_shot() if effects.has_any() else null
	if plan != null and plan.is_ember_core:
		effects.mark_ember_core(flight)
	launched.append(flight)
	launched.append_array(
		_launch_extra_projectiles(origin, direction_rad, boosted, rng, stats.projectile_factor)
	)
	# Ruhepol: Die Explosionen dieses Wurfs wachsen oder schrumpfen.
	for launched_flight in launched:
		launched_flight.explosion_radius *= stats.area_scale
	_flights.append_array(launched)
	if plan == null or not plan.fires_twin:
		return launched

	var twin := PendingTwin.new()
	twin.remaining_ms = effects.get_twin_delay_ms()
	twin.flight = _launch_boosted(
		origin, direction_rad + effects.get_twin_angle_offset_rad(), boosted, rng
	)
	effects.mark_twin(twin.flight)
	_pending_twins.append(twin)
	return launched


## Die Stapel der Seelenernte gerade (0 ohne die Stabeigenschaft).
func get_soul_harvest_count() -> int:
	return _soul_harvest.get_count()


## Ein Feuerball des Spiegelbilds: fliegt und trifft wie jeder andere, zählt aber nicht als eigener
## Schuss (kein Zwillingsfeuer, kein Glutkern, kein Blinkfeuer).
func launch_echo(
	origin: Vector2, direction_rad: float, stats: SpellCombatStats, rng: RandomNumberGenerator
) -> FireballFlight:
	var flight := _launch_boosted(origin, direction_rad, boost.apply_to_stats(stats), rng)
	_flights.append(flight)
	return flight


## Ein Frame: Abklingzeit, wartende Zwillinge, dann jeder Feuerball; er trifft das erste Ziel auf
## seinem Weg (`FireballFlight.find_first_target`) oder verlässt die Arena. Gibt die Ereignisse in
## ihrer Reihenfolge zurück.
func advance(
	delta_ms: float, arena_size: Vector2, targets: Array[CombatTarget]
) -> BossFireballVolleyStep:
	return advance_in(delta_ms, Rect2(Vector2.ZERO, arena_size), targets)


## Wie `advance` für einen Bereich, der nicht im Ursprung beginnt.
func advance_in(
	delta_ms: float, play_rect: Rect2, targets: Array[CombatTarget]
) -> BossFireballVolleyStep:
	var step := BossFireballVolleyStep.new()
	_attack.tick(delta_ms)
	_soul_harvest.advance(delta_ms)
	step.released_flights = _release_due_twins(delta_ms)

	var still_flying: Array[FireballFlight] = []
	for flight in _flights:
		ProjectileCourse.seek_in_arena(flight, targets, delta_ms)
		RuneWordShots.steer(flight)
		flight.advance(delta_ms / 1000.0)
		var hit_radius := config.hit_radius * flight.get_size_growth()
		var struck := flight.find_first_target(targets, hit_radius)
		if struck == null:
			struck = ProjectileCourse.find_pulled_target(flight, targets, hit_radius)
		if struck != null:
			if _resolve_hit(flight, struck, targets, step):
				still_flying.append(flight)
			continue
		if ProjectileCourse.bounce(flight, play_rect):
			still_flying.append(flight)
			var parts := RuneWordShots.split_on_bounce(flight)
			still_flying.append_array(parts)
			step.released_flights.append_array(parts)
			continue
		var status := flight.get_status_in(
			null, config.hit_radius, play_rect, config.arena_exit_margin
		)
		if status == FireballFlight.Status.FLYING:
			still_flying.append(flight)
			continue
		_resolve_miss(flight, play_rect, step)
	_flights = still_flying
	_explode_charges(delta_ms, targets, step)
	return step


## Der zweite Feuerball des Zwillingsfeuers, der auf seinen Start wartet.
class PendingTwin:
	var remaining_ms: float
	var flight: FireballFlight


## Ein Treffer: Einschlag, Meldung, und weiter nur, wenn er durchschlägt (Schlüsselknoten, nie durch
## die Wand des Käfigs); dann trifft er dieses Ziel nicht noch einmal. Gibt zurück, ob er
## weiterfliegt.
func _resolve_hit(
	flight: FireballFlight,
	struck: CombatTarget,
	targets: Array[CombatTarget],
	step: BossFireballVolleyStep
) -> bool:
	step.add_impact(flight.position)
	var first_target_factor := 1.0
	if flight.specialization != null and not flight.has_struck_a_target():
		first_target_factor = flight.specialization.projectile.get_first_target_factor()
	var course := flight.rune_course
	if course != null and course.has_delayed_blast():
		var damage := flight.damage_roll.damage * first_target_factor
		_charges.add(
			flight,
			str(struck.target_id),
			struck.hitbox.center,
			damage * course.delayed_blast_percent / 100.0
		)
		return false
	var pierces := flight.pierce_hits_remaining > 0 and struck.kind != CombatTarget.Kind.CAGE
	if pierces:
		flight.pierce_hits_remaining -= 1
		flight.register_strike(struck.target_id)
	_report_hit(flight, struck, targets, step, first_target_factor)
	if pierces:
		RuneWordShots.hunt_in_arena(flight, targets)
	return pierces


## Der zweite Feuerball des Zwillingsfeuers meldet sich als Effekt-Treffer; ein Treffer mit
## Explosion (Glutkern, Schlüsselknoten) meldet zusätzlich die Explosion an jedem Ziel, dessen
## Kreis im Radius liegt (auch am getroffenen). `first_target_factor`: Meisterschaft „Volltreffer“
## am Haupttreffer; die Explosion trifft mit „Brennpunkt“ und „Gedränge“.
func _report_hit(
	flight: FireballFlight,
	struck: CombatTarget,
	targets: Array[CombatTarget],
	step: BossFireballVolleyStep,
	first_target_factor: float = 1.0
) -> void:
	if flight.is_twin:
		step.add_effect_hit(
			flight.position, flight.damage_roll, flight.lifesteal_coefficient, struck.target_id
		)
		return

	var main_roll := flight.damage_roll
	if first_target_factor != 1.0:
		main_roll = DamageRoll.create(main_roll.damage * first_target_factor, main_roll.is_crit)
		main_roll.meter_source = flight.damage_roll.meter_source
	step.add_hit(flight.position, main_roll, struck.target_id)
	_soul_harvest.add()
	if flight.explosion_radius <= 0.0:
		return
	var explosion_damage := flight.damage_roll.damage * flight.explosion_damage_multiplier
	var reached: Array[CombatTarget] = []
	for target in targets:
		var reach := flight.explosion_radius + target.hitbox.radius
		if flight.position.distance_to(target.hitbox.center) <= reach:
			reached.append(target)
	for target in reached:
		var area_factor := 1.0
		if flight.specialization != null:
			area_factor = flight.specialization.area.get_factor(
				flight.position.distance_to(target.hitbox.center),
				flight.explosion_radius,
				reached.size()
			)
		var blast := DamageRoll.create(explosion_damage * area_factor, false)
		blast.chill_fill = flight.explosion_chill_fill
		blast.meter_source = DamageMeterSource.part_of(
			flight.damage_roll.meter_source, DamageMeterSource.PART_SPLASH
		)
		step.add_effect_hit(
			flight.position, blast, flight.explosion_lifesteal_coefficient, target.target_id
		)


## Zeitzünder: Die Ladungen wandern mit ihren Zielen; fällige explodieren. Das Ziel, in dem eine
## steckte, bekommt einen Treffer (er zählt für Boss-Mechaniken und gibt einen Stapel der
## Seelenernte; beim zweiten Feuerball des Zwillingsfeuers ein Effekt-Treffer), Boss und Diener im
## Umkreis Effekt-Treffer mit dem Lebensraub der Explosion. Ist das Ziel weg, explodiert sie, wo es
## zuletzt war, nur mit Effekt-Treffern. Käfigwand, Siegel und Kristalle trifft nur eine Ladung,
## die in ihnen steckt.
func _explode_charges(
	delta_ms: float, targets: Array[CombatTarget], step: BossFireballVolleyStep
) -> void:
	if _charges.is_empty():
		return
	var centers: Dictionary[String, Vector2] = {}
	for target in targets:
		centers[str(target.target_id)] = target.hitbox.center
	for charge in _charges.advance(delta_ms, centers):
		var flight := charge.flight
		step.add_impact(charge.position)
		for target in targets:
			var is_stuck := str(target.target_id) == charge.target_key
			if is_stuck and not flight.is_twin:
				step.add_hit(charge.position, charge.damage_roll, target.target_id)
				_soul_harvest.add()
				continue
			if not is_stuck and not _is_in_blast(charge, target):
				continue
			var lifesteal := (
				flight.lifesteal_coefficient if is_stuck else flight.explosion_lifesteal_coefficient
			)
			step.add_effect_hit(charge.position, charge.damage_roll, lifesteal, target.target_id)


## Liegt das Ziel im Umkreis der Explosion (Boss oder Diener, sein Kreis ragt hinein)?
static func _is_in_blast(charge: DelayedBlastCharges.Charge, target: CombatTarget) -> bool:
	if target.kind != CombatTarget.Kind.BOSS and target.kind != CombatTarget.Kind.ADD:
		return false
	var reach := charge.radius_px + target.hitbox.radius
	return charge.position.distance_to(target.hitbox.center) <= reach


## Die Arena verlassen: Einschlag am Rand und ein Fehlschuss, außer beim zweiten Feuerball des
## Zwillingsfeuers und bei einem, der vorher schon ein Ziel getroffen hat (Durchschlag): Getroffen
## ist getroffen, sonst heilte sich der Warlock an jedem durchschlagenden Geschoss.
func _resolve_miss(flight: FireballFlight, play_rect: Rect2, step: BossFireballVolleyStep) -> void:
	var impact_position := flight.get_impact_position_in(play_rect)
	step.add_impact(impact_position)
	if not flight.is_twin and not flight.is_split_part and not flight.has_struck_a_target():
		step.add_miss(impact_position)


## Lässt die wartenden Zwillinge laufen; wer an der Reihe ist, fliegt jetzt los (und bewegt sich
## noch in diesem Frame). Gibt die gestarteten zurück.
func _release_due_twins(delta_ms: float) -> Array[FireballFlight]:
	var released: Array[FireballFlight] = []
	var still_waiting: Array[PendingTwin] = []
	for twin in _pending_twins:
		twin.remaining_ms -= delta_ms
		if twin.remaining_ms <= 0.0:
			released.append(twin.flight)
			_flights.append(twin.flight)
		else:
			still_waiting.append(twin)
	_pending_twins = still_waiting
	return released


## Ein Feuerball mit eigenem Wurf und den Features der Schlüsselknoten (Tempo, Durchschlag,
## Explosion); `stats` tragen den Schadensfaktor schon. Im Damage-Meter gehört er der Zeile seines
## Zaubers (Frostlanze oder Feuerball, auch als Kopie: Zwilling, Spiegelbild, Fächer).
func _launch_boosted(
	origin: Vector2, direction_rad: float, stats: SpellCombatStats, rng: RandomNumberGenerator
) -> FireballFlight:
	var flight := _attack.launch(origin, direction_rad, stats, rng)
	var owner_id := (
		DamageMeterSource.OWNER_FROST_LANCE if boost.is_lance else DamageMeterSource.OWNER_FIREBALL
	)
	flight.damage_roll.meter_source = DamageMeterSource.create(
		owner_id, DamageMeterSource.PART_DIRECT
	)
	boost.apply_to_flight(flight)
	flight.specialization = specialization
	return flight


## Die zusätzlichen Feuerbälle der Schlüsselknoten: je einer im Fächer um die Flugrichtung, mit
## seinem Anteil am Schaden. Mit Sperrfeuer (`projectile_factor` über 1) fliegt jeder Schuss
## mehrfach; die Geschosse des Rings fliegen mit Sonnenrad eine Spirale.
func _launch_extra_projectiles(
	origin: Vector2,
	direction_rad: float,
	stats: SpellCombatStats,
	rng: RandomNumberGenerator,
	projectile_factor: int = 1
) -> Array[FireballFlight]:
	var extras: Array[FireballFlight] = []
	var plans := RuneWordCasting.multiply_plans(
		boost.projectile_plans, projectile_factor, boost.rune_words.barrage_spread_deg
	)
	for plan: AbilityProjectilePlan in plans.slice(1):
		var share := SpellCombatStats.create(
			stats.damage * plan.damage_multiplier,
			stats.crit_chance,
			stats.crit_damage,
			stats.cooldown_reduction
		)
		var angle := direction_rad + deg_to_rad(plan.angle_offset_deg)
		var extra := _launch_boosted(origin, angle, share, rng)
		if plan.is_ring:
			RuneWordShots.start_spiral(extra, origin)
		if plan.delay_ms <= 0.0:
			extras.append(extra)
			continue
		# Gebündelt (Stabeigenschaft Brennglas): Er startet später, wie der Zwilling des
		# Zwillingsfeuers, zählt aber als eigener Feuerball (Treffer und Fehlschuss).
		var delayed := PendingTwin.new()
		delayed.remaining_ms = plan.delay_ms
		delayed.flight = extra
		_pending_twins.append(delayed)
	return extras
