class_name BossFightSimulation
extends RefCounted
## Ein simulierter Boss-Kampf (PRD Balancing-Simulation 2.2 und 2.3): der echte Boss-Zustand (über
## `SimulatedBoss`), die echten Feuerbälle (`BossFireballVolley`), Leben, Regeneration und
## Lebensraub der Figur (`PlayerVitals`), Kontaktschaden (`ContactDamage`) und die Faktoren der
## Stufe (`BossTierModifiers`), in festen Schritten und mit einem Zufall aus festem Seed. Statt
## Maus und Tastatur steht die Figur an ihrem Start, zielt auf das Ziel, das der Boss vorgibt, und
## feuert, sobald sie darf; das Ausweichen würfelt der `DodgeHitFilter`. Verdeckt ein Ziel, das
## Treffer abwehrt (der immune Seelenhirte), die Schusslinie, geht sie seitlich um es herum
## (`SimulatedMovement`, Daniel 19.11.2026), im Knochengefängnis nur innerhalb des Käfigs.
##
## Ein Schritt folgt der Reihenfolge eines Frames der Arena (`BossArena._run_fight_frame`): Zeit,
## Bewegung, Blink, Leben (Unverwundbarkeit, Regeneration), Boss mit Schaden und Kontakt,
## Feuerbälle mit Treffern und Fehlschüssen, Schuss, Entscheidung. Nicht simuliert:
## Kunstwerk-Effekte (die Referenzfiguren tragen keine).

var _boss: SimulatedBoss
var _modifiers: BossTierModifiers
var _assumptions: SimulationAssumptionsConfig
var _rng: RandomNumberGenerator
var _stats: FinalStats
var _fireball_stats: SpellCombatStats
var _vitals: PlayerVitals
var _volley: BossFireballVolley
var _blink: BlinkAbility
var _dodge_filter: DodgeHitFilter
var _position: Vector2
var _facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT
var _fight_ms: float = 0.0
var _misses: int = 0
## Der Schaden, der bei den Zielen ankam (für den Schaden pro Sekunde).
var _damage_dealt: float = 0.0
## Wo jedes Ziel im letzten Schritt war (für das Vorhalten).
var _last_target_centers: Dictionary[int, Vector2] = {}
## Wie schnell sich jedes Ziel zuletzt bewegt hat (Einheiten je Sekunde).
var _target_velocities: Dictionary[int, Vector2] = {}


static func create(
	boss: SimulatedBoss,
	fighter: SimulatedFighter,
	modifiers: BossTierModifiers,
	assumptions: SimulationAssumptionsConfig,
	run_seed: int
) -> BossFightSimulation:
	var fight := BossFightSimulation.new()
	fight._boss = boss
	fight._modifiers = modifiers
	fight._assumptions = assumptions
	fight._rng = RandomNumberGenerator.new()
	fight._rng.seed = run_seed
	fight._stats = fighter.final_stats
	fight._fireball_stats = SpellCombatStats.from_final_stats(fighter.final_stats)
	fight._vitals = PlayerVitals.create(
		fighter.final_stats.max_hp.total, assumptions.player_combat_config.barrier
	)
	fight._vitals.set_maximums(fighter.final_stats.max_hp.total, fighter.final_stats.barrier.total)
	fight._volley = BossFireballVolley.create(assumptions.fireball_config)
	fight._volley.boost = BossFireballBoost.from_effects(
		fighter.get_boss_effects(), fighter.upgrade_limits, fighter.final_stats.area_of_effect.total
	)
	fight._volley.blink_crits = BlinkCritShots.create(fight._volley.boost.crit_shots_after_blink)
	fight._blink = BlinkAbility.create(assumptions.blink_config)
	fight._position = assumptions.arena_config.get_player_start_position()
	fight._dodge_filter = DodgeHitFilter.create(
		assumptions, fight._rng, fight._blink.is_ready, fight._use_blink
	)
	boss.set_hit_filter(fight._dodge_filter)
	return fight


## Läuft bis Sieg, Tod oder Zeitlimit und gibt das Ergebnis zurück.
func run() -> SimulationRunResult:
	var step_ms := _assumptions.time_step_ms
	var limit_ms := _assumptions.time_limit_s * 1000.0
	while true:
		_step(step_ms)
		if _boss.is_defeated():
			return _result(true, false)
		if not _vitals.is_alive():
			return _result(false, false)
		if _fight_ms >= limit_ms:
			return _result(false, true)
	return null


func _step(delta_ms: float) -> void:
	var arena_size := _assumptions.arena_config.get_size()
	_fight_ms += delta_ms
	_move(delta_ms)
	_blink.tick(delta_ms)
	_vitals.tick(delta_ms)
	_vitals.regenerate(
		_stats.hp_regen.total * _get_healing_multiplier(),
		delta_ms,
		_assumptions.player_combat_config.hp_regen_enabled_in_boss_fight
	)
	var boss_delta_ms := delta_ms * _modifiers.speed_multiplier
	_damage_player(_boss.advance(boss_delta_ms, _get_hitbox(), arena_size, _rng))
	for hit in _boss.pull_mechanic_hits():
		hit.apply_to(_vitals)
	_apply_contact_damage()
	var targets := _boss.get_targets()
	_track_targets(targets, delta_ms)
	for event in _volley.advance(delta_ms, arena_size, targets).events:
		_handle_event(event)
	if _vitals.is_alive():
		_try_fire()


## Die Figur geht einen Schritt, wenn sie ihr Ziel von hier nicht treffen kann: zurück, wenn es
## näher als ihre Stabspitze ist (die Seite, zu der sie beim Schuss schaut), seitlich, wenn ein
## Ziel, das Treffer abwehrt, die Linie von der Stabspitze verdeckt; sonst steht sie. Im
## Knochengefängnis bleibt ihre Hitbox im Käfig (wie `BossArena._move_player`).
func _move(delta_ms: float) -> void:
	var direction := _choose_direction()
	if direction == Vector2.ZERO:
		return
	var position_before := _get_hitbox().center
	_position = PlayerMovement.advance_position(
		_position,
		direction,
		_stats.move_speed.total,
		delta_ms / 1000.0,
		_get_hitbox().radius,
		_assumptions.arena_config.get_size()
	)
	var constraint := _boss.get_player_constraint()
	if constraint != null and constraint.contains(position_before):
		var hitbox := _get_hitbox()
		_position += constraint.clamp_center(hitbox) - hitbox.center


## Wohin die Figur jetzt geht (`_move`), oder `Vector2.ZERO`.
func _choose_direction() -> Vector2:
	var aimed := _boss.choose_aim_target()
	if aimed == null:
		return Vector2.ZERO
	var wizard := _assumptions.wizard_config
	var hit_radius := _volley.config.hit_radius
	var shot_facing := PlayerMovement.resolve_facing_toward_aim(
		aimed.hitbox.center.x - _position.x, _facing, wizard.facing_deadzone_px
	)
	var muzzle := PlayerBody.get_muzzle_position(_position, shot_facing, wizard)
	var back_off := SimulatedMovement.back_off_direction(_position, muzzle, aimed, hit_radius)
	if back_off != Vector2.ZERO:
		return back_off
	var blocker := SimulatedMovement.find_blocker(
		muzzle, aimed, _boss.get_targets(), _boss.deflects_hit, hit_radius
	)
	if blocker == null:
		return Vector2.ZERO
	return SimulatedMovement.strafe_direction(_position, blocker.hitbox.center, aimed.hitbox.center)


## Die Position der Figur (zum Prüfen).
func get_position() -> Vector2:
	return _position


## Der Schaden an der Figur mit dem Faktor der Stufe (samt Wut-Timer „Ungeduldig“).
func _damage_player(boss_damage: float) -> void:
	if boss_damage <= 0.0:
		return
	_vitals.take_damage(boss_damage * _modifiers.get_damage_multiplier_at(_fight_ms / 1000.0))


## Kontaktschaden wie in der Arena: höchstens einmal je Schritt, danach unverwundbar; ausweichen
## lässt sich wie jeder Mechanik.
func _apply_contact_damage() -> void:
	var combat := _assumptions.player_combat_config
	for contact_hitbox in _boss.get_contact_hitboxes():
		if not ContactDamage.is_hit(contact_hitbox, _get_hitbox(), _vitals.is_invulnerable()):
			continue
		var damage := _dodge_filter.filter(CombatMechanic.Kind.CONTACT, combat.contact_damage)
		if damage > 0.0:
			_vitals.grant_invulnerability(combat.contact_invulnerability_s * 1000.0)
			_damage_player(damage)
		return


func _handle_event(event: BossFireballVolleyStep.Event) -> void:
	match event.kind:
		BossFireballVolleyStep.Kind.HIT:
			_hit(event.damage_roll, 1.0, event.target_id)
		BossFireballVolleyStep.Kind.EFFECT_HIT:
			_hit(event.damage_roll, event.lifesteal_coefficient, event.target_id)
		BossFireballVolleyStep.Kind.MISS:
			_misses += 1
			if _boss.heals_on_player_miss():
				_boss.heal_on_player_miss()


## Ein Treffer wie `BossArena._on_effect_hit`: abgewehrt zählt nichts; sonst Lebensraub auf den
## Schaden, der ankommt, und der Schaden am Ziel (der Boss wendet seinen Faktor selbst an).
func _hit(damage_roll: DamageRoll, lifesteal_factor: float, target_id: int) -> void:
	if _boss.deflects_hit(target_id):
		return
	var dealt := damage_roll.damage * _boss.get_damage_taken_multiplier(target_id)
	_damage_dealt += dealt
	_vitals.apply_lifesteal(
		dealt, _stats.lifesteal.total * lifesteal_factor * _get_healing_multiplier()
	)
	_boss.take_damage_on(target_id, damage_roll.damage)


## Feuern, sobald die Abklingzeit es erlaubt und es ein Ziel gibt: Blick zum Ziel, Start an der
## Stabspitze (im Käfig höchstens auf dessen Rand, wie `BossArena._launch_fireball`), gerade auf
## die Stelle, an der das Ziel nach der Flugzeit sein wird, wenn es seine Bewegung beibehält (ein
## Spieler hält vor).
func _try_fire() -> void:
	if not _volley.can_throw():
		return
	var target := _boss.choose_aim_target()
	if target == null:
		return
	var wizard := _assumptions.wizard_config
	var aim_point := _lead_aim(target)
	_volley.start_cooldown(_fireball_stats.cooldown_reduction)
	_facing = PlayerMovement.resolve_facing_toward_aim(
		aim_point.x - _position.x, _facing, wizard.facing_deadzone_px
	)
	var muzzle := PlayerBody.get_muzzle_position(_position, _facing, wizard)
	var direction_rad := Aim.launch_angle_rad(_position, muzzle, aim_point)
	var constraint := _boss.get_player_constraint()
	if constraint != null and constraint.contains(_get_hitbox().center):
		muzzle = constraint.clamp_point(muzzle)
	_volley.launch(muzzle, direction_rad, _fireball_stats, _rng)


## Wo das Ziel nach der Flugzeit des Feuerballs bis zu seiner jetzigen Mitte wäre, wenn es sich
## weiter wie im letzten Schritt bewegt.
func _lead_aim(target: CombatTarget) -> Vector2:
	var flight_s := _position.distance_to(target.hitbox.center) / _volley.config.projectile_speed
	var velocity: Vector2 = _target_velocities.get(target.target_id, Vector2.ZERO)
	return target.hitbox.center + velocity * flight_s


## Merkt sich, wo jedes Ziel ist und wie schnell es sich seit dem letzten Schritt bewegt hat.
func _track_targets(targets: Array[CombatTarget], delta_ms: float) -> void:
	var centers: Dictionary[int, Vector2] = {}
	var velocities: Dictionary[int, Vector2] = {}
	for target in targets:
		var center := target.hitbox.center
		centers[target.target_id] = center
		if _last_target_centers.has(target.target_id):
			var moved := center - _last_target_centers[target.target_id]
			velocities[target.target_id] = moved / (delta_ms / 1000.0)
	_last_target_centers = centers
	_target_velocities = velocities


## Blink beim Ausweichen: Abklingzeit, kurze Unverwundbarkeit, Blinkfeuer. Die Figur bleibt stehen.
func _use_blink() -> void:
	var bounds := ArenaGeometry.get_walkable_rect(
		_get_hitbox().radius, _assumptions.arena_config.get_size()
	)
	var jump := _blink.use(_position, Vector2.LEFT, bounds, _stats.cooldown_reduction.total)
	if jump == null:
		return
	_vitals.grant_invulnerability(jump.invulnerability_ms)
	_volley.blink_crits.on_blink()


func _get_hitbox() -> CircleHitbox:
	return PlayerBody.get_hitbox(_position, _assumptions.wizard_config)


func _get_healing_multiplier() -> float:
	return _boss.get_player_healing_multiplier() * _modifiers.player_healing_multiplier


func _result(victory: bool, timed_out: bool) -> SimulationRunResult:
	var result := SimulationRunResult.create(
		victory,
		timed_out,
		_fight_ms / 1000.0,
		clampf(_vitals.hp / _vitals.max_hp, 0.0, 1.0),
		_dodge_filter.hits,
		_dodge_filter.dodges,
		_misses
	)
	result.damage_dealt = _damage_dealt
	return result
