class_name DungeonBoundCaster
extends RefCounted
## Der gebundene Zauber eines Boss-Stabs im Dungeon (PRD Zauber, Auslöser, Runenwörter 5.2), neben
## dem Start-Zauber des `DungeonSpellcaster`: Er wirkt nie von selbst, nur wenn ein Auslöser ihn
## zündet (`fire`), dann einmal, mit `BoundSpellConfig.triggered_damage_percent` seines Schadens, am
## Ziel des Auslösers (`fire_at_figure`: an der Figur). Er hat eine eigene Instanz seines Zaubers
## (eigene Geschosse, Minen, Geister und Optik), seine Grundwerte und sein Element; die Runen des
## Stabs und die Karten des Laufs gelten nicht für ihn, Schlüsselknoten und Berufung, wo sie zu
## seinen Tags passen (`BoundSpell.effects`), danach die Talente seines eigenen Baums (PRD
## Talentbäume der Zauber 4; nur im Dungeon, deshalb nicht in `BoundSpell`). Blinkfeuer, Ruhige
## Hand, Meisterschaften, Aderlass und Zauberecho gehören dem Hauptzauber.
##
## Einmal wirken heißt: Feuerball und Frostlanze ein Geschoss von der Stabspitze auf das Ziel,
## Kettenblitz eine Kette ab dem Ziel, Pulsschlag ein Puls um die Figur, Glutstrahl
## `beam_duration_ms` Strahl auf das Ziel (die Figur läuft dabei nicht langsamer), Glutgeister ein
## zusätzlicher Geist für `spirit_lifetime_ms` (höchstens `max_extra_spirits`), Runenmine eine Mine
## am Ziel. Die Treffer gehören dem gebundenen Zauber (`AbilityHit.source_ability_id`). Was ihn
## auslöst, setzen die Auslöser-Runen um (Etappe 11). Zustand eines Laufs.

## Der Lichtfaden vom Auslöser zur Stabspitze (Etappe 12; `null`: keiner).
var trigger_fx: TriggerFxView = null

var _bound: BoundSpell
## Schlüsselknoten und Berufung (`BoundSpell.effects`), dann die Talente seines Baums.
var _leading_effects: Array[AbilityUpgradeEffect] = []
var _spell: StartSpell
var _abilities: DungeonAbilitiesConfig
var _limits: UpgradeLimits
var _player: PlayerCharacter
var _rng: RandomNumberGenerator
## Die Geschosse des Laufs (ihr Spielbereich gilt auch für die eigenen).
var _main_view: DungeonFireball
## Die eigenen Geschosse (Feuerball, Frostlanze), sonst `null`.
var _shots_view: DungeonFireball = null
## Die Optik je Zauber (`null`, wo er sie nicht braucht).
var _fx: StartSpellFx = null
## Das Element des letzten Wurfs (Farbe der nachträglich landenden Kettenblitz-Sprünge).
var _element: Element.Kind = Element.Kind.NONE
var _beam_view: EmberBeamView = null
var _spirits_view: EmberSpiritsView = null
var _mines_view: RuneMineView = null
## Ausgelöste Würfe, die im nächsten Bild wirken.
var _pending: Array[PendingFire] = []
## Glutstrahl: wie lange er noch brennt und auf wen.
var _beam_left_ms: float = 0.0
var _beam_target_id: String = ""
## Glutgeister: die zusätzlichen Geister und die Config ihres Zaubers (Zahl = die lebenden).
var _extra_spirits: TriggeredSpirits = TriggeredSpirits.new()
var _spirit_config: EmberSpiritsConfig = null
## Treffer aus `cast`, die `advance` zurückgibt.
var _hits: Array[AbilityHit] = []


## Ein ausgelöster Wurf: am Ziel `target_id` an `position`, ohne Ziel (`target_id` leer) an der
## Figur.
class PendingFire:
	var position: Vector2
	var target_id: String


## Der gebundene Zauber `bound` (`null`: keiner, dann `null`) mit den gewählten Talenten seines
## Baums (`talent_effects`). Seine Optik hängt unter `main_view`.
static func create_for(
	bound: BoundSpell,
	talent_effects: Array[AbilityUpgradeEffect],
	main_view: DungeonFireball,
	player: PlayerCharacter,
	content: DungeonContent,
	rng: RandomNumberGenerator
) -> DungeonBoundCaster:
	if bound == null:
		return null
	var caster := DungeonBoundCaster.new()
	caster._bound = bound
	caster._leading_effects = bound.effects.duplicate()
	caster._leading_effects.append_array(talent_effects)
	caster._abilities = content.abilities
	caster._limits = content.dungeon_config.upgrade_limits
	caster._player = player
	caster._rng = rng
	caster._main_view = main_view
	caster._build_spell(content)
	caster._add_views(main_view, content.abilities)
	return caster


## Ein Auslöser zündet den Zauber am Gegner `target_id` an `at`; er wirkt im nächsten Bild. Ein
## Lichtfaden läuft von `at` (dem Auslöser) zur Stabspitze.
func fire(at: Vector2, target_id: String) -> void:
	var pending := PendingFire.new()
	pending.position = at
	pending.target_id = target_id
	_pending.append(pending)
	if trigger_fx != null:
		trigger_fx.show_trigger(at)


## Ein Auslöser ohne Ziel (z. B. der Schmerz-Auslöser): Der Zauber wirkt an der Figur.
func fire_at_figure() -> void:
	fire(_player.position, "")


## Wie viele zusätzliche Glutgeister gerade leben (0 bei jedem anderen Zauber).
func get_extra_spirit_count() -> int:
	return _extra_spirits.get_count()


## Die Toten eines Bildes: Eingefroren Gestorbene gebären Lanzen der gebundenen Frostlanze; Kills
## der gebundenen Glutgeister zählen für ihre Talente.
func note_deaths(deaths: Array[EnemyDeath]) -> void:
	if _shots_view != null:
		_shots_view.get_shots().lance_ground.note_deaths(deaths)
	var spirits := get_spirits()
	if spirits != null:
		spirits.note_deaths(deaths)


## Die gebundenen Glutgeister (`null` bei jedem anderen Zauber).
func get_spirits() -> EmberSpiritsStartSpell:
	return _spell as EmberSpiritsStartSpell


## Ein Bild, solange die Figur lebt: ausgelöste Würfe wirken, der Strahl brennt, die zusätzlichen
## Geister greifen an. Die Werte kommen aus den Endwerten (`character_stats`, Regel 9).
func cast(
	delta_ms: float, targets: Array[TargetCandidate], character_stats: AbilityCharacterStats
) -> void:
	_spell.note_figure_position(_player.position)
	var stats := _compute_stats(character_stats)
	var fires := _pending
	_pending = []
	_fire_waiting_pulses(delta_ms, targets, stats)
	for pending in fires:
		_release(pending, targets, stats)
	_channel_beam(delta_ms, targets, stats)
	_lead_spirits(delta_ms, targets, stats)


## Ein Bild der eigenen Geschosse, Minen und Nachzuckungen (Kettenblitz): Gibt alle Treffer seit
## dem letzten Bild zurück, im Lauf
## mit dem Lebensraub-Anteil seiner Fähigkeit (`with_lifesteal`).
func advance(
	delta_ms: float, targets: Array[TargetCandidate], world_size: Vector2, with_lifesteal: bool
) -> Array[AbilityHit]:
	var hits := _hits
	_hits = []
	if _shots_view != null:
		_shots_view.play_area = _main_view.play_area
		hits.append_array(_shots_view.advance(delta_ms, targets, world_size, _player.position))
	var chain := _spell as ChainLightningStartSpell
	if chain != null:
		hits.append_array(chain.advance_ground(delta_ms, targets))
		ChainLightningFx.show_late_strikes(_fx, chain, _element)
	var mines := _spell as RuneMineStartSpell
	if mines != null:
		hits.append_array(mines.advance_ground(delta_ms, targets))
		_mines_view.show_mines(
			delta_ms, mines.get_mines(), mines.take_explosions(), mines.get_picture()
		)
	if not with_lifesteal:
		return hits
	var lifesteal := _spell.get_ability_def(_abilities).traits.lifesteal_coefficient
	return AbilityHit.scale_lifesteal_all(hits, lifesteal)


## Die Werte eines Wurfs (Zauberbund: Reichweite und Abklingzeit), wie `_compute_stats`.
func compute_stats(character_stats: AbilityCharacterStats) -> EffectiveAbilityStats:
	return _compute_stats(character_stats)


## Die Werte eines ausgelösten Wurfs: Grundwerte des Zaubers und Endwerte, Schlüsselknoten und
## Berufung nach seinen Tags, seine Talente, ohne Runen und Karten, mal dem Anteil am Schaden.
func _compute_stats(character_stats: AbilityCharacterStats) -> EffectiveAbilityStats:
	var stats := AbilityStats.compute(
		_spell.get_ability_def(_abilities),
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		_limits,
		_leading_effects
	)
	return stats.with_damage_factor(_bound.get_damage_factor())


## Der eigene Zauber: Geschosse mit eigener Szene, Glutgeister mit einer eigenen Config (so viele
## Geister, wie gerade ausgelöst leben, ohne eigene Lebenszeit), sonst wie der Start-Zauber.
func _build_spell(content: DungeonContent) -> void:
	var ability_id := _bound.ability_id
	if ability_id == DungeonAbility.Id.FIREBALL or ability_id == DungeonAbility.Id.FROST_LANCE:
		_shots_view = _create_shots_view(_main_view)
		_spell = DungeonSpellcaster.create_start_spell(ability_id, _shots_view, content)
		# Nachsetzen der Frostlanze wirkt nur am Hauptzauber (keine eigene Abklingzeit).
		_shots_view.get_shots().lance_follow_up = null
		return
	if ability_id == DungeonAbility.Id.EMBER_SPIRITS:
		_spirit_config = create_extra_spirit_config(content.abilities.ember_spirits)
		_spell = EmberSpiritsStartSpell.create(_spirit_config, 0)
		return
	_spell = DungeonSpellcaster.create_start_spell(ability_id, _main_view, content)


## Die Config der Glutgeister für ausgelöste Geister: so viele, wie gesetzt werden (anfangs keiner),
## und eine Lebenszeit, die nie abläuft (die führt `TriggeredSpirits`).
static func create_extra_spirit_config(config: EmberSpiritsConfig) -> EmberSpiritsConfig:
	var extra := config.duplicate() as EmberSpiritsConfig
	extra.spirit_count = 0
	extra.max_spirits = 0
	extra.lifetime_ms = 1.0e12
	return extra


## Eigene Geschosse in der Szene der Feuerbälle (Aussehen, Trefferradius, Rand der Welt), ohne
## Kunstwerke, Relikte, Blinkfeuer und Ruhige Hand.
static func _create_shots_view(main_view: DungeonFireball) -> DungeonFireball:
	var view := DungeonFireball.new()
	view.name = "BoundShots"
	view.fireball_config = main_view.fireball_config
	view.sprite_config = main_view.sprite_config
	view.projectile_scene = main_view.projectile_scene
	view.impact_scene = main_view.impact_scene
	view.steady_hand_view_config = main_view.steady_hand_view_config
	main_view.add_child(view)
	view.effects = FireballEffects.new()
	view.blink_crits = BlinkCritShots.create(0)
	view.end_steady_hand()
	return view


## Die Optik des Zaubers unter `parent`, wie beim Start-Zauber.
func _add_views(parent: Node, abilities: DungeonAbilitiesConfig) -> void:
	var ability_id := _bound.ability_id
	_fx = StartSpellFx.create_for(ability_id, abilities, GameState.game_content.element_config)
	if _fx != null:
		parent.add_child(_fx)
		_fx.put_ground_at(DungeonSpellcaster.ground_z_of(ability_id, abilities))
	if _spell is EmberBeamStartSpell:
		_beam_view = EmberBeamView.create(abilities.ember_beam)
		parent.add_child(_beam_view)
	if _spell is EmberSpiritsStartSpell:
		_spirits_view = EmberSpiritsView.create(abilities.ember_spirits)
		parent.add_child(_spirits_view)
	if _spell is RuneMineStartSpell:
		_mines_view = RuneMineView.create(abilities.rune_mine)
		parent.add_child(_mines_view)
		_mines_view.put_ground_at(_mines_view.get_look().dungeon_ground_z_index)


## Ein ausgelöster Wurf wirkt: am Ziel, ohne Ziel am nächsten Gegner bzw. an der Figur.
func _release(
	pending: PendingFire, targets: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> void:
	match _bound.ability_id:
		DungeonAbility.Id.FIREBALL, DungeonAbility.Id.FROST_LANCE:
			_launch_shot(pending, targets, stats)
		DungeonAbility.Id.EMBER_BEAM:
			_beam_left_ms = _bound.config.beam_duration_ms
			_beam_target_id = pending.target_id
		DungeonAbility.Id.EMBER_SPIRITS:
			_extra_spirits.add(
				_bound.config.spirit_lifetime_ms * stats.spirit_talents.get_lifetime_factor(),
				_bound.config.max_extra_spirits
			)
		DungeonAbility.Id.PULSE:
			_strike(stats, _player.position, "", targets)
		_:
			_strike(stats, pending.position, pending.target_id, targets)


## Ein Geschoss von der Stabspitze auf das Ziel (ohne Ziel auf den nächsten Gegner, ohne Gegner nach
## rechts).
func _launch_shot(
	pending: PendingFire, targets: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> void:
	var body_center := _player.position
	var aim_point := pending.position
	if pending.target_id.is_empty():
		var nearest := Targeting.find_nearest_target(body_center, targets, INF)
		aim_point = nearest.position if nearest != null else body_center + Vector2.RIGHT
	var muzzle := _player.get_muzzle_position()
	var angle := Aim.launch_angle_rad(body_center, muzzle, aim_point)
	_shots_view.launch_shot(
		_spell.adapt(stats, 1.0), angle, muzzle, _rng, muzzle.distance_to(aim_point)
	)


## Ein Wurf ohne Flug (Kettenblitz ab `origin`, Puls um `origin`, Mine an `origin`) mit seiner
## Optik.
func _strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	target_id: String,
	targets: Array[TargetCandidate]
) -> void:
	var instant := _spell as InstantStartSpell
	_element = stats.element
	var struck := instant.strike(stats, origin, target_id, targets, _rng)
	_hits.append_array(struck)
	if _fx == null:
		return
	_fx.set_crowd_size(targets.size())
	var chain := _spell as ChainLightningStartSpell
	if chain != null:
		if not struck.is_empty():
			var muzzle := _player.get_muzzle_position()
			_fx.show_strike(muzzle, muzzle, chain.get_last_strike_impacts(), 0.0, stats.element)
		return
	(_fx as PulseFx).show_pulse(
		(_spell as PulseStartSpell).get_last_pulse(),
		DungeonSpellcaster.impacts_of(struck),
		stats.element,
		stats.area_shape.pull_px
	)


## Die wartenden Pulse des gebundenen Pulsschlags (Zwillingspuls, Mittelschlag der Implosion) mit
## ihrem Ring. Zähes Feuer heilt nur am Hauptzauber (die gesammelte Heilung verfällt hier).
func _fire_waiting_pulses(
	delta_ms: float, targets: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> void:
	var pulse := _spell as PulseStartSpell
	if pulse == null:
		return
	for fired in pulse.advance_pulses(delta_ms, targets):
		_hits.append_array(fired.hits)
		if _fx != null:
			(_fx as PulseFx).show_pulse(
				fired,
				DungeonSpellcaster.impacts_of(fired.hits),
				stats.element,
				stats.area_shape.pull_px
			)
	pulse.take_heal_percent()


## Ein Bild des ausgelösten Glutstrahls: Er brennt auf seinem Ziel (lebt es nicht mehr, auf dem
## nächsten Gegner in Reichweite), bis seine Zeit um ist; die Figur läuft dabei nicht langsamer.
func _channel_beam(
	delta_ms: float, targets: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> void:
	var beam := _spell as EmberBeamStartSpell
	if beam == null:
		return
	if _beam_left_ms > 0.0:
		_beam_left_ms -= delta_ms
		beam.focus_id = _beam_target_id
		_hits.append_array(beam.channel(delta_ms, _player.position, targets, stats, _rng))
		beam.take_started_casts()
		if _beam_left_ms <= 0.0:
			beam.stop()
	_beam_view.show_beam(
		_player.get_muzzle_position(),
		beam.get_beam_ends(),
		beam.get_heat_fraction(),
		beam.get_picture()
	)


## Ein Bild der ausgelösten Glutgeister: so viele, wie gerade leben, greifen im Takt des Zaubers an.
func _lead_spirits(
	delta_ms: float, targets: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> void:
	var spirits := _spell as EmberSpiritsStartSpell
	if spirits == null:
		return
	_extra_spirits.advance(delta_ms)
	_spirit_config.spirit_count = _extra_spirits.get_count()
	_spirit_config.max_spirits = _extra_spirits.get_count()
	_hits.append_array(spirits.lead(delta_ms, _player.position, targets, stats, _rng))
	spirits.take_started_casts()
	_spirits_view.show_spirits(
		delta_ms,
		_player.position,
		spirits.get_pack(),
		spirits.take_strike_points(),
		spirits.take_burst_points(),
		EmberSpiritsPicture.create(spirits, stats)
	)
