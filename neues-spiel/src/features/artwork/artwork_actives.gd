class_name ArtworkActives
extends Node2D
## Die Kunstwerke der Schmiede mit eigener Wirkung im Kampf (PRD Schmiede-Kunstwerke 3): Glutorbit
## und Rachefeuer treffen Gegner, Hitzestau lässt die Figur glühen (den Schaden rechnet
## `ArtworkOffense`); Runde 2: Glutsprung (fliegende Kugel nach Kills des Feuerballs), Aschenwirbel
## (Treffer des Feuerballs ziehen Gegner zusammen; Züge sind Treffer ohne Schaden mit `push`) und
## Glutherz (Funken aus Kills heilen, abzuholen mit `consume_heal_fraction`); Runde 3: Feuernova
## (jeder n-te Kill startet eine große Welle um die Figur) und das Glühen des Letzten Funken (Krits
## und Tempo rechnet `ArtworkOffense`), Phasenglut (Spur und Explosion des Blinks, gemeldet mit
## `on_blink`) und Spiegelbild (das Abbild schießt mit: im Boss-Kampf über `on_fireball_launched`,
## im Dungeon über `cast_mirror_toward`). Ein Baustein für
## Dungeon und Boss-Kampf, damit beide nur wenige Zeilen dazubekommen: Die Szene ruft jedes Bild
## `advance` und
## wendet die gelieferten Treffer an, meldet mit `on_player_damaged`, dass die Figur Schaden
## genommen hat, und (nur der Dungeon, so entschieden) mit `on_hits` und `on_deaths` Treffer und
## Kills.
## Gezeichnet wird in Welt-Koordinaten (der Knoten sitzt im Ursprung der Welt), additiv, damit es
## leuchtet; Funken und Glutspuren sind `CPUParticles2D`. Alle Farben und Mengen stehen in den
## Effekt-Configs.

## Rachefeuer möchte die Kamera wackeln lassen (Stärke in Pixeln, Dauer in Millisekunden).
signal shake_requested(shake_px: float, shake_ms: float)
## Das Spiegelbild schießt einen Feuerball von `origin` in Richtung `direction_rad` (Bogenmaß) mit
## diesen Werten; die Szene lässt ihn fliegen.
signal mirror_shot_requested(origin: Vector2, direction_rad: float, stats: SpellCombatStats)

## Wie viele Schichten das weiche Glühen hat (mehr = weicher).
const GLOW_LAYERS: int = 6
## So viele Punkte hat ein gezeichneter Ring.
const RING_POINTS: int = 96

## Der Zufall für die Funken des Glutherz (ein Test setzt einen mit festem Seed).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Wem die Treffer und Kills gehören, auf die Glutsprung und Aschenwirbel hören: dem Start-Zauber
## (PRD Kettenblitz 4.4, A7). Der Dungeon setzt ihn (`DungeonSpellcaster`).
var start_spell_source: StringName = AbilityHit.SOURCE_FIREBALL

var _offense: ArtworkOffense = ArtworkOffense.new()
var _heat_def: HeatBuildUpEffectDef = null
var _heat_embers: CPUParticles2D = null
var _orbit_def: EmberOrbitEffectDef = null
var _orbit: EmberOrbit = null
var _orbit_trails: Array[CPUParticles2D] = []
var _ring_def: RetaliationRingEffectDef = null
var _ring: RetaliationRing = null
var _ring_burst: CPUParticles2D = null
var _leap_def: EmberLeapEffectDef = null
var _leap: EmberLeap = null
## Die Spur je Glutkugel (so viele, wie Kugeln zugleich fliegen dürfen).
var _leap_trails: Array[CPUParticles2D] = []
var _vortex_def: AshVortexEffectDef = null
var _vortex: AshVortex = null
var _vortex_particles: CPUParticles2D = null
var _heart_def: EmberHeartEffectDef = null
var _heart: EmberHeart = null
var _nova_def: FireNovaEffectDef = null
var _nova: FireNova = null
var _nova_burst: CPUParticles2D = null
var _spark_def: LastSparkEffectDef = null
var _spark_embers: CPUParticles2D = null
var _phase_def: PhaseEmberEffectDef = null
var _phase: PhaseEmber = null
var _phase_view: PhaseEmberView = null
var _mirror_def: MirrorImageEffectDef = null
var _mirror: MirrorImage = null
var _mirror_figure: MirrorFigure = null
var _pending_heal_fraction: float = 0.0
var _player_position: Vector2 = Vector2.ZERO
var _target_positions: Dictionary[String, Vector2] = {}
var _time_s: float = 0.0


## Der Baustein für die Effekte dieses Sets. `offense` ist die Schadens-Rechnung des Laufs (sie
## hält den Hitzestau).
static func create(effect_set: ArtworkEffectSet, offense: ArtworkOffense) -> ArtworkActives:
	var actives := ArtworkActives.new()
	actives.name = "ArtworkActives"
	actives._offense = offense
	actives.material = _additive_material()
	for effect in effect_set.get_effects():
		if effect is HeatBuildUpEffectDef:
			actives._setup_heat(effect)
		elif effect is EmberOrbitEffectDef:
			actives._setup_orbit(effect)
		elif effect is RetaliationRingEffectDef:
			actives._setup_ring(effect)
		elif effect is EmberLeapEffectDef:
			actives._setup_leap(effect)
		elif effect is AshVortexEffectDef:
			actives._setup_vortex(effect)
		elif effect is EmberHeartEffectDef:
			actives._heart_def = effect
			actives._heart = EmberHeart.create(effect)
		elif effect is FireNovaEffectDef:
			actives._setup_nova(effect)
		elif effect is LastSparkEffectDef:
			actives._setup_last_spark(effect)
		elif effect is PhaseEmberEffectDef:
			actives._setup_phase(effect)
		elif effect is MirrorImageEffectDef:
			actives._setup_mirror(effect)
	actives.rng.randomize()
	return actives


## Die Ziele des Boss-Kampfs als Kandidaten (die ID als Text).
static func to_candidates(targets: Array[CombatTarget]) -> Array[TargetCandidate]:
	var candidates: Array[TargetCandidate] = []
	for target in targets:
		candidates.append(
			TargetCandidate.create(
				str(target.target_id), target.hitbox.center, target.hitbox.radius
			)
		)
	return candidates


## Ein Bild: Steine und Ring bewegen sich und treffen Gegner. `hit_damage` ist der Treffer-Schaden
## des Feuerballs (Regel 9). Gibt die Treffer dieses Bildes zurück.
func advance(
	delta_ms: float, player_position: Vector2, targets: Array[TargetCandidate], hit_damage: float
) -> Array[AbilityHit]:
	_time_s += delta_ms / 1000.0
	_player_position = player_position
	_target_positions.clear()
	for target in targets:
		_target_positions[target.id] = target.position
	var hits: Array[AbilityHit] = []
	if _orbit != null:
		var orbit_ids := _orbit.advance(delta_ms, player_position, targets)
		hits.append_array(
			_build_hits(
				orbit_ids,
				hit_damage,
				_orbit_def.damage_percent,
				_orbit_def.lifesteal_coefficient,
				DamageMeterSource.OWNER_EMBER_ORBIT
			)
		)
	if _ring != null:
		var ring_ids := _ring.advance(delta_ms, targets)
		hits.append_array(
			_build_hits(
				ring_ids,
				hit_damage,
				_ring_def.damage_percent,
				_ring_def.lifesteal_coefficient,
				DamageMeterSource.OWNER_RETALIATION_RING
			)
		)
	hits.append_array(_advance_leap(delta_ms, targets, hit_damage))
	hits.append_array(_advance_phase(delta_ms, targets, hit_damage))
	if _mirror != null:
		_mirror.tick(delta_ms)
		_mirror_figure.set_fade(_get_mirror_fade())
	if _nova != null:
		var nova_ids := _nova.advance(delta_ms, targets)
		hits.append_array(
			_build_hits(
				nova_ids,
				hit_damage,
				_nova_def.damage_percent,
				_nova_def.lifesteal_coefficient,
				DamageMeterSource.OWNER_FIRE_NOVA
			)
		)
	if _vortex != null:
		var pulls := _vortex.advance(delta_ms, targets)
		for target_id: String in pulls:
			# Ein Zug ohne Schaden hat kein Element.
			var pull := AbilityHit.create(target_id, 0.0)
			pull.push = pulls[target_id]
			pull.lifesteal_coefficient = 0.0
			hits.append(pull)
	if _heart != null:
		_pending_heal_fraction += _heart.advance(delta_ms, player_position)
	_update_particles()
	queue_redraw()
	return hits


## Die Figur hat Schaden genommen und steht jetzt bei `hp_fraction` ihres Lebens: Hitzestau fällt
## auf 0, Rachefeuer startet einen Ring und der Letzte Funke beginnt, wenn ihre Schwellen
## unterschritten sind.
func on_player_damaged(hp_fraction: float) -> void:
	if _offense.on_player_damaged(hp_fraction) and _spark_def != null:
		shake_requested.emit(_spark_def.shake_px, _spark_def.shake_ms)
	if _ring == null or not _ring.trigger(_player_position, hp_fraction):
		return
	if _ring_burst != null:
		_ring_burst.position = _player_position
		_ring_burst.restart()
	shake_requested.emit(_ring_def.shake_px, _ring_def.shake_ms)


## Treffer dieses Bildes: Der erste Treffer des Start-Zaubers auf ein bekanntes Ziel startet den
## Aschenwirbel an dessen Stelle (wenn die Wartezeit um ist).
func on_hits(hits: Array[AbilityHit]) -> void:
	if _vortex == null:
		return
	for hit in hits:
		if hit.source_ability_id != start_spell_source or hit.amount <= 0.0:
			continue
		if not _target_positions.has(hit.target_id):
			continue
		var center := _target_positions[hit.target_id]
		if _vortex.trigger(center) and _vortex_particles != null:
			_vortex_particles.position = center
			_vortex_particles.restart()
		return


## Kills dieses Bildes: Ein Kill des Start-Zaubers startet eine Kette des Glutsprungs, jeder Kill
## kann einen Funken des Glutherz fallen lassen und zählt für die Feuernova.
func on_deaths(deaths: Array[EnemyDeath]) -> void:
	for death in deaths:
		if _leap != null and death.source_ability_id == start_spell_source:
			_leap.trigger(death.position)
		if _heart != null:
			_heart.on_kill(death.position, rng.randf())
	if _nova == null or not _nova.on_kills(deaths.size(), _player_position):
		return
	if _nova_burst != null:
		_nova_burst.position = _player_position
		_nova_burst.restart()
	shake_requested.emit(_nova_def.shake_px, _nova_def.shake_ms)


## Die Figur ist von `start` nach `end` geblinkt: Das Spiegelbild bleibt am Start stehen,
## Phasenglut legt eine Spur und explodiert am Ziel (die Treffer kommen mit dem nächsten `advance`).
func on_blink(start: Vector2, end: Vector2) -> void:
	if _mirror != null:
		_mirror.on_blink(start)
		_mirror_figure.appear(start, end.x - start.x)
	if _phase == null:
		return
	_phase.on_blink(start, end)
	_phase_view.on_blink(start, end)


## Die Figur hat einen Feuerball auf `aim_point` geschossen (mit `stats`): Steht das Spiegelbild,
## schießt es auf denselben Punkt mit (`mirror_shot_requested`).
func on_fireball_launched(aim_point: Vector2, stats: SpellCombatStats) -> void:
	if not is_mirror_standing():
		return
	var origin := cast_mirror_toward(aim_point)
	mirror_shot_requested.emit(
		origin, (aim_point - origin).angle(), _mirror.build_shot_stats(stats)
	)


## Steht gerade ein Spiegelbild?
func is_mirror_standing() -> bool:
	return _mirror != null and _mirror.is_active()


## Das Spiegelbild zaubert zum Zielpunkt; gibt seine Stabspitze zurück (dort startet sein
## Feuerball). Nur rufen, wenn `is_mirror_standing`.
func cast_mirror_toward(aim_point: Vector2) -> Vector2:
	return _mirror_figure.cast_toward(aim_point)


## Mit welchem Anteil am Schaden der Figur das Spiegelbild schießt (0 ohne Spiegelbild).
func get_mirror_damage_factor() -> float:
	return _mirror.get_damage_factor() if _mirror != null else 0.0


## Wie viel des vollen Lebens die angekommenen Funken heilen (setzt zurück).
func consume_heal_fraction() -> float:
	var fraction := _pending_heal_fraction
	_pending_heal_fraction = 0.0
	return fraction


## Wo dieses Ziel im letzten Bild stand (für die Schadenszahl).
func get_target_position(target_id: String) -> Vector2:
	return _target_positions.get(target_id, _player_position)


## Hat das Set einen der Effekte dieses Bausteins?
func has_any() -> bool:
	return (
		_heat_def != null
		or _orbit != null
		or _ring != null
		or _leap != null
		or _vortex != null
		or _heart != null
		or _nova != null
		or _spark_def != null
		or _phase != null
		or _mirror != null
	)


## Läuft gerade ein Ring des Rachefeuers?
func is_ring_active() -> bool:
	return _ring != null and _ring.is_active()


func _setup_heat(def: HeatBuildUpEffectDef) -> void:
	_heat_def = def
	_heat_embers = _build_particles(def.ember_count, 0.9, def.ember_color)
	_heat_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_heat_embers.emission_sphere_radius = def.glow_radius * 0.5
	_heat_embers.direction = Vector2.UP
	_heat_embers.spread = 35.0
	_heat_embers.gravity = Vector2(0.0, -40.0)
	_heat_embers.initial_velocity_min = 30.0
	_heat_embers.initial_velocity_max = 70.0
	_heat_embers.emitting = false
	add_child(_heat_embers)


func _setup_orbit(def: EmberOrbitEffectDef) -> void:
	_orbit_def = def
	_orbit = EmberOrbit.create(def)
	for _stone in def.stone_count:
		var trail := _build_particles(def.trail_particle_count, 0.35, def.stone_color)
		trail.spread = 180.0
		trail.initial_velocity_max = 12.0
		trail.scale_amount_min = def.stone_radius * 0.25
		trail.scale_amount_max = def.stone_radius * 0.45
		add_child(trail)
		_orbit_trails.append(trail)


func _setup_ring(def: RetaliationRingEffectDef) -> void:
	_ring_def = def
	_ring = RetaliationRing.create(def)
	_ring_burst = _build_burst(
		def.burst_particle_count, def.max_radius, def.expand_ms, def.burst_color
	)


## Feuernova: die Welle und ein Funkenstoß wie beim Rachefeuer, nur größer.
func _setup_nova(def: FireNovaEffectDef) -> void:
	_nova_def = def
	_nova = FireNova.create(def)
	_nova_burst = _build_burst(
		def.burst_particle_count, def.max_radius, def.expand_ms, def.burst_color
	)


## Phasenglut: erst die Explosion am Ziel, dann die Takte der Spuren.
func _advance_phase(
	delta_ms: float, targets: Array[TargetCandidate], hit_damage: float
) -> Array[AbilityHit]:
	if _phase == null:
		return [] as Array[AbilityHit]
	var lifesteal := _phase_def.lifesteal_coefficient
	var hits := _build_hits(
		_phase.take_explosion_hits(targets),
		hit_damage,
		_phase_def.explosion_damage_percent,
		lifesteal,
		DamageMeterSource.OWNER_PHASE_EMBER,
		DamageMeterSource.PART_EXPLOSION
	)
	hits.append_array(
		_build_hits(
			_phase.advance(delta_ms, targets),
			hit_damage,
			_phase_def.trail_damage_percent,
			lifesteal,
			DamageMeterSource.OWNER_PHASE_EMBER,
			DamageMeterSource.PART_TRAIL
		)
	)
	_phase_view.advance(delta_ms)
	return hits


## Phasenglut: Die Domain entscheidet die Treffer, `PhaseEmberView` zeichnet Spur, Boden und
## Explosion.
func _setup_phase(def: PhaseEmberEffectDef) -> void:
	_phase_def = def
	_phase = PhaseEmber.create(def)
	_phase_view = PhaseEmberView.create(def, _phase)
	add_child(_phase_view)


## Letzter Funke: helle Funken, die um die Figur aufsteigen, solange er läuft.
func _setup_last_spark(def: LastSparkEffectDef) -> void:
	_spark_def = def
	_spark_embers = _build_particles(def.ember_count, 0.8, def.ember_color)
	_spark_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_spark_embers.emission_sphere_radius = def.glow_radius * 0.6
	_spark_embers.direction = Vector2.UP
	_spark_embers.spread = 60.0
	_spark_embers.initial_velocity_min = 40.0
	_spark_embers.initial_velocity_max = 90.0
	_spark_embers.emitting = false
	add_child(_spark_embers)


## Funken, die beim Auslösen einer Welle nach außen fliegen und etwa bei `max_radius` liegen
## bleiben; `null` ohne Funken.
func _build_burst(count: int, max_radius: float, expand_ms: float, color: Color) -> CPUParticles2D:
	if count <= 0:
		return null
	var expand_s := expand_ms / 1000.0
	var burst := _build_particles(count, expand_s * 1.3, color)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.emitting = false
	burst.spread = 180.0
	burst.initial_velocity_min = max_radius / expand_s * 0.7
	burst.initial_velocity_max = max_radius / expand_s
	burst.damping_min = max_radius * 0.6
	burst.damping_max = max_radius
	burst.scale_amount_min = 3.0
	burst.scale_amount_max = 6.0
	add_child(burst)
	return burst


## Glutsprung: Die Kugeln fliegen; wen sie erreichen, der wird getroffen.
func _advance_leap(
	delta_ms: float, targets: Array[TargetCandidate], hit_damage: float
) -> Array[AbilityHit]:
	if _leap == null:
		return [] as Array[AbilityHit]
	return _build_hits(
		_leap.advance(delta_ms, targets),
		hit_damage,
		_leap_def.damage_percent,
		_leap_def.lifesteal_coefficient,
		DamageMeterSource.OWNER_EMBER_LEAP
	)


## Glutsprung: je mögliche Kugel eine Funkenspur, die nur sprüht, solange die Kugel fliegt.
func _setup_leap(def: EmberLeapEffectDef) -> void:
	_leap_def = def
	_leap = EmberLeap.create(def)
	for _ember in def.max_chains:
		var trail := _build_particles(def.trail_particle_count, 0.3, def.ember_color)
		trail.spread = 180.0
		trail.initial_velocity_max = 15.0
		trail.scale_amount_min = def.ember_radius * 0.4
		trail.scale_amount_max = def.ember_radius * 0.7
		trail.emitting = false
		add_child(trail)
		_leap_trails.append(trail)


## Aschenwirbel: Asche auf einem Ring, die nach innen gesaugt wird und dabei kreist.
func _setup_vortex(def: AshVortexEffectDef) -> void:
	_vortex_def = def
	_vortex = AshVortex.create(def)
	var lifetime_s := def.duration_ms / 1000.0
	_vortex_particles = _build_particles(def.particle_count, lifetime_s, def.ash_color)
	_vortex_particles.one_shot = true
	_vortex_particles.explosiveness = 0.6
	_vortex_particles.emitting = false
	_vortex_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	_vortex_particles.emission_ring_radius = def.radius
	_vortex_particles.emission_ring_inner_radius = def.radius * 0.7
	_vortex_particles.radial_accel_min = -def.pull_speed * 2.0
	_vortex_particles.radial_accel_max = -def.pull_speed
	_vortex_particles.tangential_accel_min = def.pull_speed * 0.6
	_vortex_particles.tangential_accel_max = def.pull_speed
	add_child(_vortex_particles)


## Funken, die in der Welt zurückbleiben (`local_coords` aus: eine Spur), additiv, von der Farbe
## ins Durchsichtige.
func _build_particles(count: int, lifetime_s: float, color: Color) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.amount = count
	particles.lifetime = lifetime_s
	particles.local_coords = false
	particles.gravity = Vector2.ZERO
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.material = _additive_material()
	var fade := Gradient.new()
	fade.set_color(0, color)
	var transparent := color
	transparent.a = 0.0
	fade.set_color(1, transparent)
	particles.color_ramp = fade
	return particles


static func _additive_material() -> CanvasItemMaterial:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return additive


func _update_particles() -> void:
	if _heat_embers != null:
		_heat_embers.position = _player_position
		_heat_embers.emitting = _offense.get_heat_fraction() >= _heat_def.embers_from_fraction
	if _spark_embers != null:
		_spark_embers.position = _player_position
		_spark_embers.emitting = _offense.get_last_spark_fraction() > 0.0
	if _orbit != null:
		var stones := _orbit.get_stone_positions(_player_position)
		for stone_index in _orbit_trails.size():
			_orbit_trails[stone_index].position = stones[stone_index]
	if _leap != null:
		var embers := _leap.get_ember_positions()
		for trail_index in _leap_trails.size():
			var is_flying := trail_index < embers.size()
			_leap_trails[trail_index].emitting = is_flying
			if is_flying:
				_leap_trails[trail_index].position = embers[trail_index]


## Die Treffer eines Kunstwerks: Feuer, `damage_percent` von `hit_damage`, im Damage-Meter in der
## Zeile `meter_owner` (jedes Kunstwerk eine eigene) mit dem Teil `meter_part`.
func _build_hits(
	target_ids: Array[String],
	hit_damage: float,
	damage_percent: float,
	lifesteal: float,
	meter_owner: StringName,
	meter_part: StringName = DamageMeterSource.PART_DIRECT
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var source := DamageMeterSource.create(meter_owner, meter_part)
	for target_id in target_ids:
		var hit := AbilityHit.create(target_id, hit_damage * damage_percent / 100.0)
		hit.lifesteal_coefficient = lifesteal
		hit.element = Element.Kind.FIRE
		hit.meter_source = source
		hits.append(hit)
	return hits


func _draw() -> void:
	if _heat_def != null:
		var fraction := _offense.get_heat_fraction()
		if fraction > 0.0:
			# Bei voller Hitze pulsiert das Glühen leicht.
			var pulse := 1.0 + 0.08 * sin(_time_s * 6.0) * fraction
			_draw_glow(
				_player_position, _heat_def.glow_radius * pulse, _heat_def.glow_color, fraction
			)
	if _spark_def != null:
		var spark_fraction := _offense.get_last_spark_fraction()
		if spark_fraction > 0.0:
			# Das Glühen pulsiert und wird zum Ende hin schwächer.
			var pulse := 1.0 + 0.12 * sin(_time_s * 10.0)
			var glow_radius := _spark_def.glow_radius * pulse
			_draw_glow(_player_position, glow_radius, _spark_def.glow_color, spark_fraction)
	if _orbit != null:
		for stone in _orbit.get_stone_positions(_player_position):
			var glow_radius := _orbit_def.stone_radius * _orbit_def.glow_scale
			_draw_glow(stone, glow_radius, _orbit_def.stone_color, 0.8)
			draw_circle(stone, _orbit_def.stone_radius * 0.55, Color(1.0, 0.95, 0.8, 1.0))
	if _ring != null and _ring.is_active():
		_draw_wave(
			_ring.get_center(),
			_ring.get_radius(),
			_ring.get_progress(),
			_ring_def.ring_color,
			_ring_def.ring_width_px
		)
	if _nova != null and _nova.is_active():
		_draw_nova()
	if _mirror != null and _mirror.is_active():
		_draw_mirror()
	if _leap != null:
		for ember in _leap.get_ember_positions():
			var glow_radius := _leap_def.ember_radius * _leap_def.glow_scale
			_draw_glow(ember, glow_radius, _leap_def.ember_color, 1.0)
			draw_circle(ember, _leap_def.ember_radius, Color(1.0, 0.95, 0.8, 1.0))
	if _vortex != null and _vortex.is_active():
		_draw_vortex()
	if _heart != null:
		for spark in _heart.get_sparks():
			_draw_glow(spark, _heart_def.spark_radius * 2.5, _heart_def.spark_color, 1.0)
			draw_circle(spark, _heart_def.spark_radius * 0.6, Color(1.0, 0.9, 0.85, 1.0))


## Der Aschenwirbel: Bögen, die sich drehen und zur Mitte schrumpfen.
func _draw_vortex() -> void:
	var progress := _vortex.get_progress()
	var color := _vortex_def.ash_color
	color.a *= 1.0 - progress
	for arm in 3:
		var start := _time_s * 6.0 + TAU * arm / 3.0
		var radius := _vortex_def.radius * (1.0 - progress * 0.8)
		draw_arc(_vortex.get_center(), radius, start, start + PI * 0.6, 24, color, 4.0)


## Ein weiches Glühen: Kreise von außen nach innen, die sich additiv aufhellen.
func _draw_glow(center: Vector2, radius: float, color: Color, strength: float) -> void:
	for layer in GLOW_LAYERS:
		var layer_color := color
		layer_color.a = color.a * strength / GLOW_LAYERS
		draw_circle(center, radius * (1.0 - float(layer) / GLOW_LAYERS), layer_color)


## Spiegelbild: ein flackerndes Glühen unter dem Abbild, das mit ihm verblasst.
func _draw_mirror() -> void:
	var flicker := 0.8 + 0.2 * sin(_time_s * 14.0)
	var strength := _get_mirror_fade() * flicker
	_draw_glow(_mirror.get_position(), _mirror_def.image_radius, _mirror_def.image_color, strength)


## Spiegelbild: Das Abbild ist eine verkleinerte Kopie der Figur (`MirrorFigure`).
func _setup_mirror(def: MirrorImageEffectDef) -> void:
	_mirror_def = def
	_mirror = MirrorImage.create(def)
	_mirror_figure = MirrorFigure.create(def.figure_look, def.figure_scale, def.figure_tint)
	add_child(_mirror_figure)


## Wie sichtbar das Abbild ist: voll, bis sein letzter Anteil (`fade_out_share`) beginnt.
func _get_mirror_fade() -> float:
	return minf(1.0, _mirror.get_remaining_fraction() / _mirror_def.fade_out_share)


## Feuernova: die Welle und eine schwächere zweite, die ihr nachläuft.
func _draw_nova() -> void:
	var center := _nova.get_center()
	var progress := _nova.get_progress()
	var color := _nova_def.wave_color
	_draw_wave(center, _nova.get_radius(), progress, color, _nova_def.wave_width_px)
	color.a *= 0.5
	var inner_radius := _nova.get_radius() * 0.7
	_draw_wave(center, inner_radius, progress, color, _nova_def.wave_width_px * 0.6)


## Eine Welle (Rachefeuer, Feuernova): ein heller Rand mit weichem Saum nach innen, der beim
## Wachsen (`progress` 0 bis 1) verblasst.
func _draw_wave(
	center: Vector2, radius: float, progress: float, base_color: Color, width: float
) -> void:
	var fade := 1.0 - progress * progress
	for layer in 4:
		var layer_color := base_color
		layer_color.a *= fade * (1.0 - layer * 0.22)
		draw_arc(
			center,
			maxf(radius - layer * width * 0.8, 1.0),
			0.0,
			TAU,
			RING_POINTS,
			layer_color,
			width * (1.0 - layer * 0.15)
		)
