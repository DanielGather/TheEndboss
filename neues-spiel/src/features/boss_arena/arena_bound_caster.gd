class_name ArenaBoundCaster
extends Node2D
## Der gebundene Zauber eines Boss-Stabs im Boss-Kampf (PRD Zauber, Auslöser, Runenwörter 5.2),
## neben dem Start-Zauber des `PlayerSpellcaster`: Er wirkt nie von selbst, nur wenn ein Auslöser
## ihn zündet (`fire`), dann einmal, mit `BoundSpellConfig.triggered_damage_percent` des Schadens
## aus den Endwerten (Regel 9), am Ziel des Auslösers. Er hat eine eigene Instanz seines Zaubers
## (eigene Waffe für Feuerball und Frostlanze, eigene Minen, Geister und Optik) und eigene Features
## (`BossFireballBoost` aus Schlüsselknoten und Berufung nach seinen Tags, ohne die Runen des
## Stabs).
##
## Seine Treffer meldet er über die Signale des `PlayerSpellcaster` (die Arena behandelt sie wie
## jeden Treffer, Boss-Mechaniken je Treffer eingeschlossen; je Wurf ist nur der erste Einschlag ein
## Treffer). Solange er meldet (`is_reporting`), gelten in `BossArenaConditions` sein Element, sein
## Zuschlag und seine Frostlanze; die Meisterschaften des Hauptzaubers zählen ihn nicht. Verlässt
## ein ausgelöstes Geschoss die Arena, heilt es den Warlock wie ein Fehlschuss des Hauptzaubers.
##
## Einmal wirken heißt: Feuerball und Frostlanze ein Geschoss von der Stabspitze zum Ziel,
## Kettenblitz eine Kette zum Ziel, Pulsschlag ein Puls um die Figur, Glutstrahl `beam_duration_ms`
## Strahl zum Ziel (ohne die Figur zu bremsen), Glutgeister ein zusätzlicher Geist auf Zeit,
## Runenmine eine Mine am Ziel. Die Arena-Koordinaten gelten für ihn wie für den
## `PlayerSpellcaster`, an dem er hängt.

## Der Lichtfaden vom Auslöser zur Stabspitze (Etappe 12; `null`: keiner).
var trigger_fx: TriggerFxView = null

var _bound: BoundSpell
var _caster: PlayerSpellcaster
var _player: PlayerCharacter
var _spell: ArenaSpell = null
var _boost: BossFireballBoost
## Die Werte aus den Endwerten mal dem Anteil am Schaden (`refresh_stats`).
var _stats: SpellCombatStats = SpellCombatStats.create(0.0, 0.0, 1.0, 0.0)
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Die eigene Waffe (Feuerball, Frostlanze), sonst `null`; ihre Vorlage ist die Hauptwaffe.
var _weapon: FireballWeapon = null
var _fx: StartSpellFx = null
var _beam_view: EmberBeamView = null
var _spirits_view: EmberSpiritsView = null
var _mines_view: RuneMineView = null
## Ausgelöste Würfe (Zielpunkte), die im nächsten Frame wirken.
var _pending: PackedVector2Array = PackedVector2Array()
## Glutstrahl: wie lange er noch brennt und wohin.
var _beam_left_ms: float = 0.0
var _beam_aim: Vector2 = Vector2.ZERO
var _extra_spirits: TriggeredSpirits = TriggeredSpirits.new()
var _spirit_config: EmberSpiritsConfig = null
## Zustände des Kampfs: Sie rechnen seine Treffer mit seinem Element (`null` = keine).
var _conditions: BossArenaConditions = null
var _is_reporting: bool = false


## Der gebundene Zauber `bound` (`null`: keiner, dann `null`) für die Figur `player`; Treffer gehen
## über die Signale von `caster`, die eigene Waffe sieht aus wie `main_weapon`.
static func create_for(
	bound: BoundSpell,
	main_weapon: FireballWeapon,
	player: PlayerCharacter,
	caster: PlayerSpellcaster
) -> ArenaBoundCaster:
	if bound == null:
		return null
	var abilities := GameState.game_content.dungeon.abilities
	var bound_caster := ArenaBoundCaster.new()
	bound_caster.name = "BoundSpellcaster"
	bound_caster._bound = bound
	bound_caster._caster = caster
	bound_caster._player = player
	bound_caster._rng.randomize()
	bound_caster._boost = BossFireballBoost.from_effects(
		bound.effects,
		GameState.get_upgrade_limits(),
		GameState.get_final_stats().area_of_effect.total,
		abilities.get_start_spell_def(bound.ability_id).traits.get_element()
	)
	bound_caster._build_spell(abilities, main_weapon)
	bound_caster._add_views(abilities)
	return bound_caster


## Die eigene Waffe bekommt ihre Features, wenn sie bereit ist (sie liest beim Start die des
## Hauptzaubers).
func _ready() -> void:
	if _weapon == null:
		return
	_weapon.effects = FireballEffects.new()
	_weapon.blink_crits = BlinkCritShots.create(0)
	if _bound.ability_id == DungeonAbility.Id.FROST_LANCE:
		var lance := GameState.game_content.dungeon.abilities.frost_lance
		_weapon.use_volley(FrostLanceArenaSpell.build_volley(_weapon.get_volley(), lance, _boost))
		_spell = FrostLanceArenaSpell.create(_weapon.get_volley())
		return
	_weapon.boost = _boost
	_spell = FireballArenaSpell.create(_weapon.get_volley())


## Ein Auslöser zündet den Zauber am Zielpunkt `at`; er wirkt im nächsten Frame. Ein Lichtfaden
## läuft vom Auslöser `source` (ohne Angabe: `at`) zur Stabspitze.
func fire(at: Vector2, source: Vector2 = Vector2.INF) -> void:
	_pending.append(at)
	if trigger_fx != null:
		trigger_fx.show_trigger(at if source == Vector2.INF else source)


## Die Zustände des Kampfs rechnen seine Treffer ab jetzt mit seinem Element und seinen Features.
func attach_conditions(conditions: BossArenaConditions) -> void:
	_conditions = conditions
	var tags: int = GameState.game_content.dungeon.abilities.get_ability_tags().get(
		_bound.ability_id, 0
	)
	conditions.set_bound_spell(_boost, (tags & AbilityTag.Tag.COMPANION) != 0)


## Meldet er gerade Treffer (die Meisterschaften des Hauptzaubers zählen sie nicht)?
func is_reporting() -> bool:
	return _is_reporting


## Wie viele zusätzliche Glutgeister gerade leben (0 bei jedem anderen Zauber).
func get_extra_spirit_count() -> int:
	return _extra_spirits.get_count()


## Die Werte aus den Endwerten, ohne die Tausch-Runen des Stabs, mal dem Anteil am Schaden.
func refresh_stats(final_stats: FinalStats) -> void:
	var base := SpellCombatStats.from_final_stats(final_stats)
	_stats = SpellCombatStats.create(
		base.damage * _bound.get_damage_factor(),
		base.crit_chance,
		base.crit_damage,
		base.cooldown_reduction
	)


## Ein Frame (`targets` leer: nichts zu treffen): ausgelöste Würfe wirken von der Stabspitze
## `muzzle` (im Käfig auf seinem Rand), Geschosse fliegen, Strahl, Geister und Minen laufen.
func advance(
	delta_ms: float, play_rect: Rect2, targets: Array[CombatTarget], muzzle: Vector2
) -> void:
	if _spell == null:
		return
	if _weapon != null:
		_weapon.advance_in(delta_ms, play_rect, targets)
	_spell.advance(delta_ms)
	var fires := _pending
	_pending = PackedVector2Array()
	for at in fires:
		_release(at, targets, muzzle)
	_channel_beam(delta_ms, targets, muzzle)
	_lead_spirits(delta_ms, targets)
	var mines := _spell as RuneMineArenaSpell
	if mines != null:
		_report(mines.tend(delta_ms, targets), targets)
		_mines_view.show_mines(delta_ms, mines.get_mines(), mines.take_explosions())


## Der eigene Zauber: Geschosse mit eigener Waffe (bereit in `_ready`), Glutgeister mit einer
## eigenen Config, sonst wie der Start-Zauber mit den eigenen Features.
func _build_spell(abilities: DungeonAbilitiesConfig, main_weapon: FireballWeapon) -> void:
	match _bound.ability_id:
		DungeonAbility.Id.FIREBALL, DungeonAbility.Id.FROST_LANCE:
			_weapon = _create_weapon(main_weapon)
			add_child(_weapon)
			_weapon.hit_registered.connect(_on_weapon_hit)
			_weapon.effect_hit_registered.connect(_on_weapon_effect_hit)
			_weapon.fireball_missed.connect(_on_weapon_missed)
		DungeonAbility.Id.CHAIN_LIGHTNING:
			_spell = ChainLightningArenaSpell.create(abilities.chain_lightning, _boost)
		DungeonAbility.Id.PULSE:
			_spell = PulseArenaSpell.create(abilities.pulse, _boost)
		DungeonAbility.Id.EMBER_BEAM:
			_spell = EmberBeamArenaSpell.create(abilities.ember_beam, _boost)
		DungeonAbility.Id.EMBER_SPIRITS:
			_spirit_config = DungeonBoundCaster.create_extra_spirit_config(abilities.ember_spirits)
			_spell = EmberSpiritsArenaSpell.create(_spirit_config, _boost)
		DungeonAbility.Id.RUNE_MINE:
			_spell = RuneMineArenaSpell.create(abilities.rune_mine, _boost)


## Eine Waffe wie die Hauptwaffe (Aussehen, Trefferradius, Rand der Arena).
static func _create_weapon(main_weapon: FireballWeapon) -> FireballWeapon:
	var weapon := FireballWeapon.new()
	weapon.name = "BoundFireballs"
	weapon.fireball_config = main_weapon.fireball_config
	weapon.sprite_config = main_weapon.sprite_config
	weapon.projectile_scene = main_weapon.projectile_scene
	weapon.impact_scene = main_weapon.impact_scene
	return weapon


## Die Optik des Zaubers über den Zielen, wie beim Start-Zauber.
func _add_views(abilities: DungeonAbilitiesConfig) -> void:
	var ability_id := _bound.ability_id
	_fx = StartSpellFx.create_for(ability_id, abilities, GameState.game_content.element_config)
	if _fx != null:
		_fx.put_above_targets()
		add_child(_fx)
	if ability_id == DungeonAbility.Id.EMBER_BEAM:
		_beam_view = EmberBeamView.create(abilities.ember_beam)
		_beam_view.put_above_targets()
		add_child(_beam_view)
	if ability_id == DungeonAbility.Id.EMBER_SPIRITS:
		_spirits_view = EmberSpiritsView.create(abilities.ember_spirits)
		_spirits_view.put_above_targets()
		add_child(_spirits_view)
	if ability_id == DungeonAbility.Id.RUNE_MINE:
		_mines_view = RuneMineView.create(abilities.rune_mine, abilities.rune_mine.arena_fuse_ms)
		_mines_view.put_above_targets()
		add_child(_mines_view)


## Ein ausgelöster Wurf zum Zielpunkt `at`.
func _release(at: Vector2, targets: Array[CombatTarget], muzzle: Vector2) -> void:
	match _bound.ability_id:
		DungeonAbility.Id.FIREBALL, DungeonAbility.Id.FROST_LANCE:
			var direction_rad := Aim.launch_angle_rad(_player.position, muzzle, at)
			_weapon.launch(muzzle, direction_rad, _stats)
		DungeonAbility.Id.EMBER_BEAM:
			_beam_left_ms = _bound.config.beam_duration_ms
			_beam_aim = at
		DungeonAbility.Id.EMBER_SPIRITS:
			_extra_spirits.add(_bound.config.spirit_lifetime_ms, _bound.config.max_extra_spirits)
		DungeonAbility.Id.PULSE:
			_strike(_player.position, at, targets)
		DungeonAbility.Id.RUNE_MINE:
			_strike(at, at, targets)
		_:
			_strike(muzzle, at, targets)


## Ein Wurf ohne Flug (Kette zum Ziel, Puls um die Figur, Mine am Ziel) mit seiner Optik.
func _strike(origin: Vector2, aim_point: Vector2, targets: Array[CombatTarget]) -> void:
	var instant := _spell as InstantArenaSpell
	var impacts := instant.strike(origin, aim_point, targets, _stats, _rng)
	_report(impacts, targets)
	if _fx == null:
		return
	var pulse := instant as PulseArenaSpell
	var radius := pulse.get_radius() if pulse != null else 0.0
	_fx.show_strike(origin, aim_point, impacts, radius, _boost.element, _boost.area_shape.pull_px)


## Ein Frame des ausgelösten Glutstrahls: Er brennt zum Zielpunkt, bis seine Zeit um ist; die Figur
## läuft dabei nicht langsamer.
func _channel_beam(delta_ms: float, targets: Array[CombatTarget], muzzle: Vector2) -> void:
	var beam := _spell as EmberBeamArenaSpell
	if beam == null:
		return
	if _beam_left_ms > 0.0:
		_beam_left_ms -= delta_ms
		_report(beam.channel(delta_ms, muzzle, _beam_aim, targets, _stats, _rng), targets)
		beam.take_started_casts()
		if _beam_left_ms <= 0.0:
			beam.stop()
	_beam_view.show_beam(muzzle, beam.get_beam_ends(), beam.get_heat_fraction())


## Ein Frame der ausgelösten Glutgeister: so viele, wie gerade leben, greifen von selbst an.
func _lead_spirits(delta_ms: float, targets: Array[CombatTarget]) -> void:
	var spirits := _spell as EmberSpiritsArenaSpell
	if spirits == null:
		return
	_extra_spirits.advance(delta_ms)
	_spirit_config.spirit_count = _extra_spirits.get_count()
	_spirit_config.max_spirits = _extra_spirits.get_count()
	var center := _player.position
	_report(spirits.lead(delta_ms, center, center, false, targets, _stats, _rng), targets)
	spirits.take_started_casts()
	_spirits_view.show_spirits(
		delta_ms,
		center,
		spirits.get_pack(),
		spirits.take_strike_points(),
		spirits.take_burst_points()
	)


## Meldet Einschläge über die Signale des Zaubernden: ein erneuter (`is_repeat`) als Effekt-Treffer,
## sonst als Treffer.
func _report(impacts: Array[SpellImpact], targets: Array[CombatTarget]) -> void:
	if impacts.is_empty():
		return
	_begin_report()
	for impact in impacts:
		var target_id := targets[impact.target_index].target_id
		if impact.is_repeat:
			_caster.effect_hit_registered.emit(impact.position, impact.damage_roll, 1.0, target_id)
		else:
			_caster.hit_registered.emit(impact.position, impact.damage_roll, target_id)
	_end_report()


func _on_weapon_hit(hit_position: Vector2, damage_roll: DamageRoll, target_id: int) -> void:
	_begin_report()
	_caster.hit_registered.emit(hit_position, damage_roll, target_id)
	_end_report()


func _on_weapon_effect_hit(
	hit_position: Vector2, damage_roll: DamageRoll, lifesteal_factor: float, target_id: int
) -> void:
	_begin_report()
	_caster.effect_hit_registered.emit(hit_position, damage_roll, lifesteal_factor, target_id)
	_end_report()


func _on_weapon_missed(impact_position: Vector2) -> void:
	_begin_report()
	_caster.missed.emit(impact_position)
	_end_report()


func _begin_report() -> void:
	_is_reporting = true
	if _conditions != null:
		_conditions.use_bound_spell(true)


func _end_report() -> void:
	_is_reporting = false
	if _conditions != null:
		_conditions.use_bound_spell(false)
