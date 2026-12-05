class_name FireballWeapon
extends Node2D
## Der Feuerball der Spielfigur als Szene (`FireballAttack` und `WizardFireballVisuals` in
## fireball.behavior.ts und wizardFireball.visuals.ts in TheIdle): Sie führt aus, was die Domain
## entscheidet (`BossFireballVolley`: Abklingzeit, Abschuss, Flug, Treffer, Durchschlag, Explosion,
## Zwillinge), und zeigt es: ein Geschoss je Feuerball, ein Einschlag am Treffer und am Bahnende.
## Die Waffe sitzt im Ursprung der Arena, ihre Kinder haben Arena-Koordinaten.
##
## Sie meldet Treffer und Fehlschüsse per Signal; was ein Treffer anrichtet (Schaden am Ziel,
## Lebensraub, Schadenszahl), entscheidet der Aufrufer (die Arena, Regel 10: Call down, signal up).
## Der Aufrufer ruft `advance` einmal je Frame mit dem gedeckelten Delta (Beschluss 24), startet die
## Abklingzeit beim Schussbefehl (`start_cooldown`) und löst den Abschuss aus (`launch`), wenn die
## Cast-Animation den Feuerball freigibt.

## Ein Feuerball hat ein Ziel getroffen: wo (Arena-Einheiten), mit welchem Wurf und welches Ziel
## (`CombatTarget.target_id`).
signal hit_registered(hit_position: Vector2, damage_roll: DamageRoll, target_id: int)
## Ein Feuerball eines Kunstwerk-Effekts hat getroffen (der zweite des Zwillingsfeuers oder die
## Explosion eines Glutkerns): wo, mit welchem Wurf, mit welchem Anteil des Lebensraubs und welches
## Ziel. Der Aufrufer behandelt ihn wie einen Treffer, nur ohne Fehlschuss-Folgen.
signal effect_hit_registered(
	hit_position: Vector2, damage_roll: DamageRoll, lifesteal_factor: float, target_id: int
)
## Ein Feuerball hat die Arena verlassen, ohne zu treffen: wo er am Rand einschlägt.
signal fireball_missed(impact_position: Vector2)

## Geschwindigkeit, Basis-Abklingzeit, Trefferradius und Rand der Arena.
@export var fireball_config: FireballConfig:
	set(value):
		fireball_config = value
		_volley.config = value
## Flug- und Einschlag-Clips, Größe und Drehpunkt (Optik).
@export var sprite_config: FireballSpriteConfig
## Die Szene eines Geschosses (`FireballProjectile`).
@export var projectile_scene: PackedScene
## Die Szene eines Einschlags (`FireballImpact`).
@export var impact_scene: PackedScene

## Die Zufallsquelle für den Krit-Wurf (Regel 5: als Parameter, nicht `randf()`). In `_ready()` aus
## dem Zufall gesät; ein Test setzt einen mit festem Seed.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Die Kunstwerk-Effekte des Feuerballs. `_ready` füllt sie aus dem aktiven Raster (sie gelten für
## den ganzen Kampf); ein Test setzt eigene.
var effects: FireballEffects:
	get:
		return _volley.effects
	set(value):
		_volley.effects = value

## Die Features der Schlüsselknoten des Passivbaums (mehr Feuerbälle, Durchschlag, Explosion,
## Tempo, Abklingzeit, Schaden). `_ready` füllt sie aus dem Spielstand; ein Test setzt eigene.
var boost: BossFireballBoost:
	get:
		return _volley.boost
	set(value):
		_volley.boost = value
## Blinkfeuer: die kritischen Schüsse nach einem Blink (die Arena meldet den Blink mit `on_blink`).
var blink_crits: BlinkCritShots:
	get:
		return _volley.blink_crits
	set(value):
		_volley.blink_crits = value

var _volley: BossFireballVolley = BossFireballVolley.new()
var _sprite_frames: SpriteFrames = null
## Die Geschosse in der Luft, je Feuerball der Salve eins, in der Reihenfolge des Abschusses.
var _projectiles: Array[FireballProjectile] = []
var _impacts: Array[FireballImpact] = []
var _is_debug_visible: bool = false
## Das Aussehen je Element (Wechsel-Rune, PRD Elemente und Zustände 6.5).
var _looks: ElementFireballLooks = null
## Die steckenden Geschosse der Rune Zeitzünder (PRD Zauber, Auslöser, Runenwörter 4.10).
var _charge_marks: DelayedChargeMarks = null


func _ready() -> void:
	rng.randomize()
	_volley = BossFireballVolley.create(fireball_config)
	effects = FireballEffects.create(GameState.get_active_artwork_effects())
	boost = BossFireballBoost.from_effects(
		GameState.get_boss_ability_effects(),
		GameState.get_upgrade_limits(),
		GameState.get_final_stats().area_of_effect.total
	)
	blink_crits = BlinkCritShots.create(boost.crit_shots_after_blink)
	# Eine `SpriteFrames` für alle Geschosse und Einschläge: Die Clips ändern sich nie.
	_sprite_frames = SpriteFramesBuilder.build(sprite_config.get_clips(), sprite_config.frame_size)
	_charge_marks = DelayedChargeMarks.create(sprite_config.course_look)
	add_child(_charge_marks)


## Darf jetzt geworfen werden?
func can_throw() -> bool:
	return _volley.can_throw()


## Startet die Abklingzeit (Basis aus der Config, `cooldown_reduction` aus den Endwerten): beim
## Schussbefehl, nicht erst beim Erzeugen des Feuerballs. Ein Schlüsselknoten verkürzt sie weiter.
func start_cooldown(cooldown_reduction: float) -> void:
	_volley.start_cooldown(cooldown_reduction)


## Die Abklingzeit des Feuerballs (die Anzeige liest Restzeit und Fortschritt).
func get_cooldown() -> AbilityCooldown:
	return _volley.get_cooldown()


## Die volle Abklingzeit eines Schusses mit dieser Verringerung, mit den Schlüsselknoten (ohne den
## Rhythmus einer Salve).
func get_cooldown_duration_ms(cooldown_reduction: float) -> float:
	return _volley.get_cooldown_duration_ms(cooldown_reduction)


## Die Salve hinter der Waffe (der `FireballArenaSpell` liest sie).
func get_volley() -> BossFireballVolley:
	return _volley


## Ab jetzt wirft die Waffe die Geschosse dieser Salve (die Frostlanze, PRD Zauber, Auslöser,
## Runenwörter 4.1); Aussehen, Treffer und Fehlschüsse bleiben die der Waffe.
func use_volley(volley: BossFireballVolley) -> void:
	_volley = volley


## Erzeugt einen Feuerball an `origin` (Stabspitze) mit fester Flugrichtung `direction_rad`
## (Bogenmaß, `Aim.launch_angle_rad`). Der Schaden wird jetzt aus den Charakterwerten gewürfelt. Ist
## der Schuss ein Glutkern, ist der Feuerball größer und explodiert; ein Zwillings-Schuss schickt
## nach der Verzögerung einen zweiten Feuerball mit eigenem Wurf hinterher. Die Schlüsselknoten des
## Passivbaums (`boost`) gelten für jeden Feuerball; ihre zusätzlichen Feuerbälle fliegen im Fächer
## mit eigenem Wurf und ihrem Anteil am Schaden (ohne Zwillingsfeuer und Glutkern).
func launch(origin: Vector2, direction_rad: float, stats: SpellCombatStats) -> void:
	var is_lance := _volley.boost != null and _volley.boost.is_lance
	AudioService.play(SoundEvent.Id.FROST_LANCE_CAST if is_lance else SoundEvent.Id.FIREBALL_CAST)
	for flight in _volley.launch(origin, direction_rad, stats, rng):
		_add_projectile(flight)


## Ein Feuerball des Spiegelbilds (PRD Schmiede-Kunstwerke 3, Runde 3): fliegt und trifft wie jeder
## andere, zählt aber nicht als eigener Schuss (kein Zwillingsfeuer, kein Glutkern, kein Ton).
func launch_echo(origin: Vector2, direction_rad: float, stats: SpellCombatStats) -> void:
	_add_projectile(_volley.launch_echo(origin, direction_rad, stats, rng))


## Ein Frame: lässt die Abklingzeit laufen, bewegt jeden Feuerball und meldet Treffer und
## Fehlschüsse. `delta_ms` ist schon auf `max_frame_delta_ms` gedeckelt, `targets` sind die Ziele,
## die die Feuerbälle treffen können (leer: nichts zu treffen); ein Feuerball trifft das erste auf
## seinem Weg (`FireballFlight.find_first_target`).
func advance(delta_ms: float, arena_size: Vector2, targets: Array[CombatTarget]) -> void:
	advance_in(delta_ms, Rect2(Vector2.ZERO, arena_size), targets)


## Wie `advance` für einen Bereich, der nicht im Ursprung beginnt.
func advance_in(delta_ms: float, play_rect: Rect2, targets: Array[CombatTarget]) -> void:
	var step := _volley.advance_in(delta_ms, play_rect, targets)
	for flight in step.released_flights:
		_add_projectile(flight)
	_sync_projectiles()
	if _charge_marks != null:
		_charge_marks.show_charges(_volley.get_charges())
	for event in step.events:
		_show_event(event)


## Die Feuerbälle in der Luft, in der Reihenfolge des Abschusses.
func get_projectiles() -> Array[FireballProjectile]:
	return _projectiles.duplicate()


## Die Einschläge, die gerade spielen, der älteste zuerst.
func get_impacts() -> Array[FireballImpact]:
	return _impacts.duplicate()


## Zeigt den Trefferkreis jedes Feuerballs (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_is_debug_visible = should_show
	for projectile in _projectiles:
		projectile.set_debug_visible(should_show)


func is_debug_visible() -> bool:
	return _is_debug_visible


## Das Element, in dem dieser Feuerball aussieht: das der Wechsel-Rune (`boost`); der zweite
## Feuerball des Zwillingsfeuers ist ein Kunstwerk und bleibt Feuer wie seine Treffer.
func get_element_of(flight: FireballFlight) -> Element.Kind:
	if flight.is_twin or boost == null:
		return Element.Kind.FIRE
	return boost.element


## Bewegt die Geschosse mit ihren Feuerbällen und räumt die ab, deren Feuerball nicht mehr fliegt.
func _sync_projectiles() -> void:
	var flying := _volley.get_flights()
	var still_flying: Array[FireballProjectile] = []
	for projectile in _projectiles:
		if flying.has(projectile.flight):
			projectile.sync_to_flight()
			still_flying.append(projectile)
		else:
			projectile.queue_free()
	_projectiles = still_flying


## Zeigt ein Ereignis der Salve (Einschlag) oder meldet es (Treffer, Effekt-Treffer, Fehlschuss).
func _show_event(event: BossFireballVolleyStep.Event) -> void:
	match event.kind:
		BossFireballVolleyStep.Kind.IMPACT:
			_spawn_impact(event.position)
		BossFireballVolleyStep.Kind.HIT:
			hit_registered.emit(event.position, event.damage_roll, event.target_id)
		BossFireballVolleyStep.Kind.EFFECT_HIT:
			effect_hit_registered.emit(
				event.position, event.damage_roll, event.lifesteal_coefficient, event.target_id
			)
		BossFireballVolleyStep.Kind.MISS:
			fireball_missed.emit(event.position)


func _add_projectile(flight: FireballFlight) -> void:
	var projectile := projectile_scene.instantiate() as FireballProjectile
	var element := get_element_of(flight)
	projectile.setup(
		flight,
		_sprite_frames,
		_get_looks().sprite_config_for(element),
		fireball_config.hit_radius,
		_get_looks().look_for(element),
		_get_looks().is_simple_at(_projectiles.size())
	)
	projectile.set_debug_visible(_is_debug_visible)
	add_child(projectile)
	_projectiles.append(projectile)


## Spielt den Einschlag einmalig an. Über `impact_max_concurrent` hinaus wird der älteste entfernt.
func _spawn_impact(impact_position: Vector2) -> void:
	while _impacts.size() >= sprite_config.impact_max_concurrent:
		var oldest: FireballImpact = _impacts.pop_front()
		oldest.queue_free()

	var impact := impact_scene.instantiate() as FireballImpact
	var element := boost.element if boost != null else Element.Kind.FIRE
	var looks := _get_looks()
	impact.setup(
		_sprite_frames,
		looks.sprite_config_for(element),
		looks.look_for(element),
		looks.get_flash_factor_now()
	)
	impact.position = impact_position
	impact.finished.connect(_on_impact_finished)
	add_child(impact)
	_impacts.append(impact)


func _on_impact_finished(impact: FireballImpact) -> void:
	_impacts.erase(impact)


## Das Aussehen je Element, neu, wenn ein Test die Config getauscht hat.
func _get_looks() -> ElementFireballLooks:
	if _looks == null or _looks.get_sprite_config() != sprite_config:
		_looks = ElementFireballLooks.from_game_state(sprite_config)
	return _looks
