class_name DungeonSpellcaster
extends RefCounted
## Der Start-Zauber der Figur im Dungeon (PRD Kettenblitz/Pulsschlag 4.1), aus der Welt
## herausgelöst wie der `PlayerSpellcaster` aus der Boss-Arena: Der `StartSpell` entscheidet (Ziel,
## Abklingzeit, Salve), die Figur spielt die Cast-Animation und gibt den Wurf an der Stabspitze frei
## (samt Spiegelbild), die Szene des Zaubers lässt ihn fliegen. Ein Zauber ohne Flug
## (`InstantStartSpell`, z. B. der Kettenblitz) trifft mit seinem freigegebenen Wurf im nächsten
## Bild mit den Gegnern dieses Bildes. Die Treffer gibt `advance` zurück; anwenden muss sie die Welt
## (Call down, signal up per Rückgabe). Die zweischneidigen Zusatzboni wirken je freigegebenem Wurf
## (`CorruptionCast`): Aderlass kostet Leben, Instabil lässt ihn doppelt kommen oder ausfallen;
## Glaskern setzt den Schaden an der Figur. Schlüsselknoten: Zauberecho wiederholt jeden Wurf nach
## kurzer Zeit (längere Abklingzeit), Ruhepol ändert die Flächen je nach Stillstand. Meisterschaften
## (PRD Berufungen und Passivbaum 5.4, `SpecializationCasting`): jeder n-te Wurf stärker,
## Krit-Chance bis zum nächsten Krit (alle Treffer eines Bildes zählen zusammen als einer, weil
## Explosion und Kette keinen eigenen Krit würfeln), Fehlschuss erstattet Abklingzeit, EP-Kugeln
## verkürzen sie, ein Level-up heilt; Geschosse und Puls tragen „Geschosse“ und „Flächen“. Zustand
## eines Laufs.

## Aderlass hat Leben gekostet (die Welt zeigt es wie jede andere Änderung des Lebens).
signal life_paid(hp: float, max_hp: float)

## Der Start-Zauber des Laufs: der der Fertigkeits-Rune im Stab (Feuerball, Kettenblitz,
## Pulsschlag, Frostlanze, Glutstrahl, Glutgeister oder Runenmine).
var spell: StartSpell
## Die Auslöser-Rune des gebundenen Zaubers im Lauf (`null`: keiner); die Fähigkeitsleiste zeigt
## ihre Sperrzeit (Etappe 12).
var trigger_state: TriggerRuneState = null
## Die Wegmarken des Laufs (Zauberbund); `null` ohne Lauf (Tests, Boss-Vorschau).
var bond_source: RunWaypoints = null

var _view: DungeonFireball
var _player: PlayerCharacter
var _behaviors: UpgradeBehaviors
var _content: DungeonContent
## Die gewählten Upgrade-Effekte einer Fähigkeit (`func(DungeonAbility.Id) -> Array`).
var _effects_for: Callable
var _rng: RandomNumberGenerator
## Würfe eines Zaubers ohne Flug, die die Cast-Animation freigegeben hat; sie treffen im nächsten
## Bild.
var _pending_strikes: Array[PendingStrike] = []
## Optik und Töne eines Zaubers ohne Flug (`null` beim Feuerball, der seine Szene hat).
var _fx: StartSpellFx = null
## Der liegende Boden der Rune Verweilen (`null` beim Feuerball, dessen Pfützen seine Szene zeigt).
var _ground_view: EmberPuddlesView = null
## Die vorläufige Optik des Glutstrahls (`null` bei jedem anderen Zauber).
var _beam_view: EmberBeamView = null
## Die vorläufige Optik der Glutgeister (`null` bei jedem anderen Zauber).
var _spirits_view: EmberSpiritsView = null
## Die vorläufige Optik der Runenmine (`null` bei jedem anderen Zauber).
var _mines_view: RuneMineView = null
## Die Treffer der Zauber ohne Wurf aus `cast` (Takte des Glutstrahls, Stöße der Glutgeister);
## `advance` gibt sie mit den übrigen Treffern zurück.
var _own_hits: Array[AbilityHit] = []
## Wo die Figur im vorigen Bild stand (Rune Sturmschritt: Würfe im Stillstand).
var _last_player_position: Vector2 = Vector2.INF
## Das Leben der Figur (aus `cast`; Aderlass zahlt damit, Glaskern setzt seinen Faktor).
var _vitals: PlayerVitals = null
## Die zweiten Würfe des Zauberechos, die noch warten.
var _echoes: SpellEchoQueue = SpellEchoQueue.new()
## Die Meisterschaften der Figur (aus dem ersten `cast`) und was sie über den Lauf zählen.
var _specialization: SpecializationRules = null
var _casting: SpecializationCasting = SpecializationCasting.create(null)
## Die volle Abklingzeit des letzten Wurfs (Erstattung, EP-Kugeln) und das zuletzt gesehene Level.
var _full_cooldown_ms: float = 0.0
var _last_level: int = 0
## Der gebundene Zauber eines Boss-Stabs (PRD Zauber, Auslöser, Runenwörter 5.2); `null` = keiner.
var _bound: DungeonBoundCaster = null
## Die Zauber aus Zauberbund (PRD Karten, Builds und Entwicklungen 10.3), je Zauber einer.
var _bonds: Array[DungeonSpellBond] = []
## Was etwas auslöst: Auslöser-Rune, Widerhall, Todesfunke, Überladung (PRD 5.3, 5.4).
var _triggers: DungeonTriggers = DungeonTriggers.new()
## Die Werte des letzten Wurfs vor der Überladung (Nova des Todesfunkens); `null` vor dem ersten.
var _last_stats: EffectiveAbilityStats = null
## Die Träger der Entwicklungen (PRD Karten, Builds und Entwicklungen 9.4) und die Gegner des
## letzten Bildes, auf die sie zielen.
var _carriers: DungeonSpellCarriers = null
var _last_targets: Array[TargetCandidate] = []
## Der Spielbereich aus dem letzten `advance` (Himmelsfeuer startet nie darüber).
var _world: Rect2 = Rect2()


## Ein freigegebener Wurf eines Zaubers ohne Flug: von wo, auf wen, mit welchen Werten.
class PendingStrike:
	var origin: Vector2
	var target_id: String
	var stats: EffectiveAbilityStats
	## Ein Puls des Dornenschlags (Pulsschlag-Talent), kein Wurf.
	var is_thorn: bool = false
	## Ein Wurf eines Trägers oder ein weiteres Startziel (Zweig): kein eigener Wurf, er verbraucht
	## keine Ladung der Talente.
	var is_carrier: bool = false
	## Ein Wurf der Leiterbahn (seine Getroffenen zählen nur mit Kaskade).
	var is_conductor: bool = false


## `effects_for` liefert die Upgrade-Effekte, die für eine Fähigkeit gelten (die Welt kennt den
## Lauf).
## Die Kunstwerke hören ab jetzt auf Treffer und Kills dieses Zaubers (Glutsprung, Aschenwirbel).
static func create(
	view: DungeonFireball,
	player: PlayerCharacter,
	behaviors: UpgradeBehaviors,
	content: DungeonContent,
	effects_for: Callable,
	rng: RandomNumberGenerator
) -> DungeonSpellcaster:
	var caster := DungeonSpellcaster.new()
	caster._view = view
	caster._player = player
	caster._behaviors = behaviors
	caster._content = content
	caster._effects_for = effects_for
	caster._rng = rng
	caster._carriers = DungeonSpellCarriers.create(view, content.abilities.carriers_look)
	caster._use_start_spell(GameState.get_start_ability_id())
	var bound_spell := GameState.get_bound_spell()
	var bound_talents: Array[AbilityUpgradeEffect] = []
	if bound_spell != null:
		bound_talents = GameState.get_talent_effects(bound_spell.get_source_id())
	caster._bound = DungeonBoundCaster.create_for(
		bound_spell, bound_talents, view, player, content, rng
	)
	caster._triggers = DungeonTriggers.create(caster._bound, bound_spell)
	caster.trigger_state = caster._triggers.get_rune_state()
	caster._add_trigger_fx(view, bound_spell)
	behaviors.enemies_died.connect(caster._on_enemies_died)
	return caster


## Die Optik der Auslöser über den Gegnern (Etappe 12): Lichtfaden des gebundenen Zaubers,
## Widerhall, Nova und Überladung.
func _add_trigger_fx(view: Node, bound_spell: BoundSpell) -> void:
	var catalog := GameState.game_content.runes
	if catalog == null or catalog.trigger_look == null:
		return
	var spell_id := bound_spell.ability_id if bound_spell != null else DungeonAbility.Id.FIREBALL
	var fx := TriggerFxView.create(catalog, _player, spell_id)
	fx.z_as_relative = false
	fx.z_index = EnemyView.MAX_Z_INDEX
	view.add_child(fx)
	_triggers.fx = fx
	if _bound != null:
		_bound.trigger_fx = fx


## Der gebundene Zauber des Stabs (er wirkt nur, wenn ein Auslöser ihn zündet); `null` = keiner.
func get_bound() -> DungeonBoundCaster:
	return _bound


## Dev-Schalter „Start-Zauber wechseln“ (PRD Kettenblitz/Pulsschlag 8, nur im Debug-Build): Ab jetzt
## zaubert die Figur diesen Start-Zauber, mit seiner Optik und seinem Boden. Runen im Stab und
## Karten des Laufs bleiben; es wirkt, was zum neuen Zauber passt. Würfe, die noch auf ihr Bild
## warten, fallen weg.
func switch_start_spell(ability_id: DungeonAbility.Id) -> void:
	if spell != null and spell.get_ability_id() == ability_id:
		return
	for old_view: Node in [_fx, _ground_view, _beam_view, _spirits_view, _mines_view]:
		if old_view != null:
			old_view.queue_free()
	_fx = null
	_ground_view = null
	_beam_view = null
	_spirits_view = null
	_mines_view = null
	_own_hits.clear()
	_player.channel_speed_factor = 1.0
	_pending_strikes.clear()
	_echoes.clear()
	_use_start_spell(ability_id)


## Baut den Start-Zauber dieser Fähigkeit mit Optik und Boden; die Kunstwerke hören auf ihn.
func _use_start_spell(ability_id: DungeonAbility.Id) -> void:
	spell = create_start_spell(ability_id, _view, _content)
	_fx = StartSpellFx.create_for(
		spell.get_ability_id(), _content.abilities, GameState.game_content.element_config
	)
	if _fx != null:
		_view.add_child(_fx)
		_fx.put_ground_at(ground_z_of(spell.get_ability_id(), _content.abilities))
	if spell is InstantStartSpell:
		_ground_view = EmberPuddlesView.new()
		_view.add_child(_ground_view)
	if spell is EmberBeamStartSpell:
		(spell as EmberBeamStartSpell).is_main = true
		_beam_view = EmberBeamView.create(_content.abilities.ember_beam)
		_view.add_child(_beam_view)
	if spell is EmberSpiritsStartSpell:
		(spell as EmberSpiritsStartSpell).is_main = true
		_spirits_view = EmberSpiritsView.create(_content.abilities.ember_spirits)
		_view.add_child(_spirits_view)
	if spell is RuneMineStartSpell:
		(spell as RuneMineStartSpell).is_main = true
		_mines_view = RuneMineView.create(_content.abilities.rune_mine)
		_view.add_child(_mines_view)
		_mines_view.put_ground_at(_mines_view.get_look().dungeon_ground_z_index)
	if _behaviors.actives != null:
		_behaviors.actives.start_spell_source = spell.get_source_id()
	_give_specialization()


## Die Meisterschaften „Geschosse“ und „Flächen“ an die Feuerbälle, den Puls und die Minen.
func _give_specialization() -> void:
	if _specialization == null:
		return
	_view.get_shots().specialization = _specialization
	var pulse := spell as PulseStartSpell
	if pulse != null:
		pulse.specialization = _specialization.area
	var mines := spell as RuneMineStartSpell
	if mines != null:
		mines.specialization = _specialization.area


## Die Werte des Start-Zaubers: Charakterwerte, gewählte Talente, dann die Upgrades des Laufs.
func compute_stats(character_stats: AbilityCharacterStats) -> EffectiveAbilityStats:
	var effects: Array[AbilityUpgradeEffect] = _effects_for.call(spell.get_ability_id())
	return AbilityStats.compute(
		spell.get_ability_def(_content.abilities),
		character_stats,
		effects,
		_content.dungeon_config.upgrade_limits,
		GameState.get_mastery_effects(spell.get_source_id())
	)


## Ein Bild (`AbilityController.update`): zielt auf den nächsten Gegner, startet die Cast-Animation,
## und die Figur gibt den Wurf an der Stabspitze frei. Ein Dev-Schalter (nur im Debug-Build)
## schaltet den Zauber ab. `vitals`: das Leben der Figur (Blutmagie, Aderlass, Glaskern).
func cast(
	delta_ms: float,
	targets: Array[TargetCandidate],
	character_stats: AbilityCharacterStats,
	vitals: PlayerVitals,
	is_debug_build: bool
) -> void:
	_vitals = vitals
	if _specialization == null:
		_specialization = vitals.get_rules().get_specialization()
		_casting = SpecializationCasting.create(_specialization.casting)
		_give_specialization()
	_triggers.advance(delta_ms, vitals)
	if _bound != null:
		_bound.cast(delta_ms, targets, character_stats)
	_cast_bonds(delta_ms, targets, character_stats)
	_echoes.advance(delta_ms)
	var is_standing := _player.position.is_equal_approx(_last_player_position)
	_last_player_position = _player.position
	spell.note_figure_position(_player.position)
	var disabled := _content.dev_config.get_disabled_ability_ids(is_debug_build)
	if disabled.has(spell.get_ability_id()):
		return
	var computed := compute_stats(character_stats)
	vitals.damage_taken_factor = (
		CorruptionCast.get_damage_taken_factor(computed.corruption_shape)
		* _get_guard_factor(computed, targets)
	)
	var stats := spell.adapt(computed, vitals.get_hp_fraction())
	var standstill_factor := stats.trade_shape.get_standstill_factor(is_standing)
	if standstill_factor != 1.0:
		stats = stats.with_damage_factor(standstill_factor)
	var beam := spell as EmberBeamStartSpell
	var spirits := spell as EmberSpiritsStartSpell
	stats = _casting.adapt_ability_stats(
		_apply_keystones(stats, vitals.get_rules(), is_standing, beam == null and spirits == null)
	)
	_last_stats = stats
	_last_targets = targets
	_carriers.advance(delta_ms, _player.position, targets, stats)
	_launch_stored(delta_ms, stats, targets)
	_drive_pulse_carriers(stats, targets)
	_drive_mine_carriers(stats)
	_queue_thorns(delta_ms, stats, vitals)
	stats = _triggers.adapt_stats(stats, vitals.get_hp_fraction())
	_full_cooldown_ms = stats.cooldown_ms
	if beam != null:
		_channel_beam(beam, delta_ms, targets, stats)
		return
	if spirits != null:
		_lead_spirits(spirits, delta_ms, targets, stats)
		return
	var target := spell.plan_cast(
		delta_ms, _player.position, targets, stats, _content.dungeon_config.cooldown_while_no_target
	)
	if target == null:
		return
	target = _carriers.chain.choose_start_target(target, _player.position, targets, stats)
	stats = DungeonSpellCarriers.with_ramp(stats, spell.auto_cast.pattern)
	_casting.count_cast()
	_triggers.on_cast()
	var body_center := _player.position
	_player.play_cast(
		target.position.x - body_center.x, func() -> void: _release(stats, body_center, target)
	)


## Faktor auf die Heilung der Regeneration (Rune Lebensquell im Stab: halb), sonst 1. Die Runen im
## Stab kommen wie in `compute_stats` über die Effekte des Start-Zaubers.
func get_regen_heal_factor() -> float:
	var effects: Array[AbilityUpgradeEffect] = _effects_for.call(spell.get_ability_id())
	effects.append_array(GameState.get_mastery_effects(spell.get_source_id()))
	return AbilityEffectTally.from_effects(effects).trade_shape.regen_heal_factor


## Die Salve startet an der Stabspitze und zielt von dort GERADE auf das Ziel (`launchAngleRad`);
## das Spiegelbild schießt mit.
func launch_volley(stats: EffectiveAbilityStats, body_center: Vector2, aim_point: Vector2) -> void:
	var muzzle := _player.get_muzzle_position()
	var angle := Aim.launch_angle_rad(body_center, muzzle, aim_point)
	_view.launch_shot(stats, angle, muzzle, _rng, muzzle.distance_to(aim_point))
	_behaviors.fire_mirror(_view, stats, aim_point, _rng)


## Ein Bild der Geschosse: Gibt ihre Treffer zurück, im Lauf mit dem Lebensraub-Anteil des Zaubers
## (`with_lifesteal`); im Sterben der Figur ohne ihn, wie bisher. Die Treffer des gebundenen Zaubers
## kommen danach, mit seinem eigenen Anteil und ohne die Meisterschaften.
func advance(
	delta_ms: float, targets: Array[TargetCandidate], world_size: Vector2, with_lifesteal: bool
) -> Array[AbilityHit]:
	var hits := _view.advance(delta_ms, targets, world_size, _player.position)
	var origin := _view.play_area.get_origin() if _view.play_area != null else Vector2.ZERO
	_world = Rect2(origin, world_size)
	hits.append_array(_strike_pending(delta_ms, targets))
	hits.append_array(_own_hits)
	_own_hits = []
	_note_specialization(hits)
	if _last_stats != null:
		hits.append_array(_triggers.on_main_hits(hits, targets, _last_stats))
	if with_lifesteal:
		var lifesteal := spell.get_ability_def(_content.abilities).traits.lifesteal_coefficient
		hits = AbilityHit.scale_lifesteal_all(hits, lifesteal)
	for bound in _get_bound_casters():
		hits.append_array(bound.advance(delta_ms, targets, world_size, with_lifesteal))
	return hits


## Nach dem Einsammeln eines Bildes: `orb_count` EP-Kugeln verkürzen die laufende Abklingzeit
## (Meisterschaft „Erfahrungsfluss“), ein neues Level im Lauf heilt (Meisterschaft „Zweiter
## Atem“; die Welt zeigt es über `life_paid`); Sammelgeister ziehen die Kugeln am Ort ihrer Stöße
## aus `loot` zur Figur. Gibt `orb_count` zurück.
func on_loot_collected(orb_count: int, run: DungeonRun, loot: DungeonRunLoot = null) -> int:
	_collect_with_spirits(loot)
	var now_ms := run.get_elapsed_seconds() * 1000.0
	spell.get_cooldown().shorten(
		_casting.take_orb_reduction_ms(orb_count, _full_cooldown_ms, now_ms)
	)
	var level := run.get_leveling().get_level()
	var heal_percent := (
		_specialization.life.level_up_heal_percent if _specialization != null else 0.0
	)
	if level > _last_level and _last_level > 0 and heal_percent > 0.0 and _vitals != null:
		var healed := _vitals.heal(
			_vitals.max_hp * heal_percent / 100.0, PlayerVitals.SOURCE_UPGRADE
		)
		if healed > 0.0:
			life_paid.emit(_vitals.hp, _vitals.max_hp)
	_last_level = level
	return orb_count


## Sammelgeister (Glutgeister-Talent): EP- und Gold-Kugeln am Ort der Stöße (Haupt- und gebundene
## Geister) ziehen zur Figur.
func _collect_with_spirits(loot: DungeonRunLoot) -> void:
	if loot == null:
		return
	var casters: Array[EmberSpiritsStartSpell] = [spell as EmberSpiritsStartSpell]
	for bound in _get_bound_casters():
		casters.append(bound.get_spirits())
	for spirits in casters:
		if spirits == null or spirits.get_collect_points().is_empty():
			continue
		var radius := spirits.get_collect_radius()
		loot.get_exp_orbs().pull_near(spirits.get_collect_points(), radius)
		loot.get_gold_orbs().pull_near(spirits.get_collect_points(), radius)


## Die Treffer eines Bildes für die Meisterschaften: Krit oder nicht (alle Treffer ohne Takte
## zusammen; vom Glutstrahl nur der Takt, der zählt) und Feuerbälle ohne Treffer (Erstattung der
## Abklingzeit).
func _note_specialization(hits: Array[AbilityHit]) -> void:
	var has_hit := false
	var has_crit := false
	for hit in hits:
		if not hit.is_burn and not hit.is_minor_tick:
			has_hit = true
			has_crit = has_crit or hit.is_crit
	if has_hit:
		_casting.note_hit(has_crit)
	for miss in _view.get_shots().take_miss_count():
		spell.get_cooldown().shorten(_casting.take_miss_refund_ms(_full_cooldown_ms))


## Die Figur ist geblinkt (Blinkfeuer des Start-Zaubers; der Blink-Auslöser wirkt dort, wo sie vor
## dem Blink stand).
func on_blink() -> void:
	spell.on_blink()
	_queue_march_beat()
	var start := _last_player_position
	_lay_mine_on_blink(_player.position if start == Vector2.INF else start)
	_triggers.on_blink(_player.position if start == Vector2.INF else start)


## Minenleger (Mechanik-Karte, PRD Karten 7): Ein Blink legt eine Mine am Startpunkt (ein eigener
## Wurf ohne Aderlass und ohne Auslöser je Wurf).
func _lay_mine_on_blink(at: Vector2) -> void:
	if not spell is RuneMineStartSpell or _last_stats == null:
		return
	if not _last_stats.trap_shape.lays_on_blink:
		return
	var strike := PendingStrike.new()
	strike.origin = at
	strike.stats = _last_stats
	_pending_strikes.append(strike)


## Die Träger der Runenmine in diesem Bild: Golems suchen Gruppen so groß wie eine Explosion; ist
## die Linie des Minenteppichs voll, liegen alle Minen auf einmal (eigene Würfe mit dem Anteil der
## Entwicklung, über der Höchstzahl erlaubt).
func _drive_mine_carriers(stats: EffectiveAbilityStats) -> void:
	var mines := spell as RuneMineStartSpell
	if mines == null:
		return
	var evolution := stats.spell_evolution
	_carriers.mine.group_radius_px = mines.get_radius(stats)
	var is_carpet := (
		evolution != null and evolution.carrier == SpellEvolutionEffect.Carrier.MINE_CARPET
	)
	mines.extra_max_mines = evolution.count * evolution.line_count if is_carpet else 0
	for spot in _carriers.mine.take_carpet(_player.position, evolution):
		var strike := PendingStrike.new()
		strike.origin = spot
		strike.stats = stats.with_damage_factor(evolution.get_damage_factor())
		_pending_strikes.append(strike)


## Marschtakt (Pulsschlag): Ein Blink löst sofort Pulse aus. Sie sind eigene Pulse (Taktgefühl,
## Glutstau), aber kein Wurf (kein Auslöser, keine Abklingzeit).
func _queue_march_beat() -> void:
	var evolution := _last_stats.spell_evolution if _last_stats != null else null
	if spell as PulseStartSpell == null or evolution == null:
		return
	if evolution.carrier != SpellEvolutionEffect.Carrier.STEP_PULSE:
		return
	for _pulse in evolution.count:
		var strike := PendingStrike.new()
		strike.origin = _player.position
		strike.stats = _last_stats
		_pending_strikes.append(strike)


## Die Toten eines Bildes: Kills des Start-Zaubers zünden den Todes-Auslöser und den Todesfunken;
## eingefroren Gestorbene gebären Lanzen (Eisgeburt, Haupt- und gebundener Zauber).
func _on_enemies_died(deaths: Array[EnemyDeath]) -> void:
	_triggers.on_deaths(deaths, spell.get_source_id(), _last_stats)
	if spell is ChainLightningStartSpell and _last_stats != null:
		_queue_carrier_strikes(
			_carriers.chain.on_deaths(deaths, _last_targets, _last_stats), _last_stats
		)
	_view.get_shots().lance_ground.note_deaths(deaths)
	if spell is RuneMineStartSpell and _last_stats != null:
		(spell as RuneMineStartSpell).lay_corpse_mines(deaths, _last_stats, _rng)
	var spirits := spell as EmberSpiritsStartSpell
	if spirits != null:
		spirits.note_deaths(deaths)
	for bound in _get_bound_casters():
		bound.note_deaths(deaths)


## Der Start-Zauber zu dieser Fähigkeit (`GameState.get_start_ability_id`): ein Zauber ohne Flug
## mit dem Blinkfeuer der Schlüsselknoten, sonst ein Geschoss der Szene (Frostlanze oder Feuerball).
static func create_start_spell(
	ability_id: DungeonAbility.Id, view: DungeonFireball, content: DungeonContent
) -> StartSpell:
	var passive_tally := AbilityEffectTally.from_effects(GameState.get_passive_effects())
	match ability_id:
		DungeonAbility.Id.CHAIN_LIGHTNING:
			return ChainLightningStartSpell.create(
				content.abilities.chain_lightning, passive_tally.crit_shots_after_blink
			)
		DungeonAbility.Id.PULSE:
			return PulseStartSpell.create(
				content.abilities.pulse, passive_tally.crit_shots_after_blink
			)
		DungeonAbility.Id.FROST_LANCE:
			return FrostLanceStartSpell.create(view.get_shots(), content.abilities.frost_lance)
		DungeonAbility.Id.EMBER_BEAM:
			return EmberBeamStartSpell.create(
				content.abilities.ember_beam, passive_tally.crit_shots_after_blink
			)
		DungeonAbility.Id.EMBER_SPIRITS:
			return EmberSpiritsStartSpell.create(
				content.abilities.ember_spirits, passive_tally.crit_shots_after_blink
			)
		DungeonAbility.Id.RUNE_MINE:
			return RuneMineStartSpell.create(
				content.abilities.rune_mine, passive_tally.crit_shots_after_blink
			)
	return FireballStartSpell.create(view.get_shots())


## Die Cast-Animation gibt den Wurf frei: Feuerbälle fliegen los, ein Zauber ohne Flug wartet auf
## das nächste Bild (dann mit den Gegnern von da). Aderlass zahlt je Wurf, Instabil entscheidet,
## ob er ausfällt (er verpufft sichtbar an der Stabspitze) oder doppelt kommt (die zweite Kopie
## leicht gedreht).
func _release(stats: EffectiveAbilityStats, body_center: Vector2, target: TargetCandidate) -> void:
	var shape := stats.corruption_shape
	var hp_before := _vitals.hp if _vitals != null else 0.0
	var copies := 0
	if CorruptionCast.pay_cost(shape, _vitals):
		copies = CorruptionCast.roll_copies(shape, _rng)
	if _vitals != null and _vitals.hp != hp_before:
		life_paid.emit(_vitals.hp, _vitals.max_hp)
	if copies == 0:
		CastFizzle.spawn(_player.get_parent(), _player.get_muzzle_position())
		return
	_release_copies(stats, body_center, target, copies)
	_release_carriers(stats, target)
	var echo := _vitals.get_rules().get_spell_echo() if _vitals != null else null
	if echo != null:
		_echoes.add(
			echo.echo_delay_ms,
			func() -> void: _release_copies(stats, _player.position, target, copies)
		)


## Zauberecho und Ruhepol an den Werten des nächsten Wurfs: längere Abklingzeit, Flächen je nach
## Stillstand. `with_echo` false (Glutstrahl, Glutgeister): Das Zauberecho wiederholt nichts und
## verlängert darum auch nichts.
static func _apply_keystones(
	stats: EffectiveAbilityStats, rules: CharacterRules, is_standing: bool, with_echo: bool = true
) -> EffectiveAbilityStats:
	var adapted := stats
	var area_rule := rules.get_standstill_area()
	if area_rule != null:
		adapted = adapted.with_area_scale(area_rule.get_area_factor(is_standing))
	var echo := rules.get_spell_echo()
	if echo != null and with_echo:
		adapted = adapted.with_cooldown_factor(echo.get_cooldown_factor())
	return adapted


## Ein Bild des Glutstrahls (PRD Zauber, Auslöser, Runenwörter 4.2): Er brennt ohne
## Cast-Animation; je begonnenem Wurf (jede volle Sekunde) zahlt Aderlass und zählt der Wurf für die
## Meisterschaften. Kann Aderlass nicht zahlen, geht der Strahl aus (dieses Bild ohne Treffer).
## Solange er brennt, läuft die Figur langsamer. Instabil und Zauberecho wirken auf ihn nicht.
func _channel_beam(
	beam: EmberBeamStartSpell,
	delta_ms: float,
	targets: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> void:
	var hits: Array[AbilityHit] = []
	var burst := _carriers.beam.advance_burst(delta_ms, stats.spell_evolution)
	if burst == BeamCarriers.Burst.PAUSED:
		beam.stop()
	beam.ignites_full = beam.ignites_full or burst == BeamCarriers.Burst.STARTS_HOT
	var is_paused := (
		burst == BeamCarriers.Burst.PAUSED or burst == BeamCarriers.Burst.PAUSED_KEEPING_HEAT
	)
	if not is_paused:
		hits = beam.channel(delta_ms, _player.position, targets, stats, _rng)
	var ends := beam.get_beam_ends()
	var main_target := ends[0] if not is_paused and not ends.is_empty() else Vector2.INF
	_own_hits.append_array(
		_carriers.beam.advance(
			delta_ms,
			_player.position,
			main_target,
			targets,
			stats,
			_content.abilities.ember_beam,
			_rng
		)
	)
	_carriers.show_tower_beams(_content.abilities.ember_beam)
	for _cast in beam.take_started_casts():
		var hp_before := _vitals.hp
		var is_paid := CorruptionCast.pay_cost(stats.corruption_shape, _vitals)
		if _vitals.hp != hp_before:
			life_paid.emit(_vitals.hp, _vitals.max_hp)
		if not is_paid:
			beam.stop()
			hits.clear()
			break
		_casting.count_cast()
		_triggers.on_cast()
	_own_hits.append_array(hits)
	_heal_by_percent(beam.take_heal_percent())
	_player.channel_speed_factor = beam.get_move_speed_factor()
	_beam_view.show_beam(
		_player.get_muzzle_position(),
		beam.get_beam_ends() if not is_paused else PackedVector2Array(),
		beam.get_heat_fraction(),
		beam.get_picture()
	)


## Ein Bild der Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3): Sie greifen ohne
## Cast-Animation an; je Angriffstakt (ein Wurf) zahlt Aderlass und zählt der Wurf für die
## Meisterschaften. Kann Aderlass nicht zahlen, fällt der Angriff dieses Bildes aus. Instabil und
## Zauberecho wirken auf sie nicht.
func _lead_spirits(
	spirits: EmberSpiritsStartSpell,
	delta_ms: float,
	targets: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> void:
	spirits.life_fraction = _vitals.get_hp_fraction()
	var hits := spirits.lead(delta_ms, _player.position, targets, stats, _rng)
	_own_hits.append_array(
		_carriers.spirits.advance(
			delta_ms, _player.position, targets, stats, _content.abilities.ember_spirits, _rng
		)
	)
	_carriers.show_spirit_carriers(delta_ms, stats, _content.abilities.ember_spirits)
	_heal_by_percent(spirits.take_heal_percent())
	for _cast in spirits.take_started_casts():
		var hp_before := _vitals.hp
		var is_paid := CorruptionCast.pay_cost(stats.corruption_shape, _vitals)
		if _vitals.hp != hp_before:
			life_paid.emit(_vitals.hp, _vitals.max_hp)
		if not is_paid:
			hits.clear()
			break
		_casting.count_cast()
		_triggers.on_cast()
	_own_hits.append_array(hits)
	_spirits_view.show_spirits(
		delta_ms,
		_player.position,
		spirits.get_pack(),
		spirits.take_strike_points(),
		spirits.take_burst_points(),
		EmberSpiritsPicture.create(spirits, stats)
	)


## Die Kopien eines Wurfs (Instabil: die zweite leicht gedreht): Feuerbälle fliegen los, ein Zauber
## ohne Flug wartet auf das nächste Bild.
func _release_copies(
	stats: EffectiveAbilityStats, body_center: Vector2, target: TargetCandidate, copies: int
) -> void:
	var shape := stats.corruption_shape
	var origin := _player.position
	if spell as PulseStartSpell != null:
		origin = _carriers.pulse.own_origin(_player.position, _last_targets, stats.spell_evolution)
	if spell as RuneMineStartSpell != null:
		origin = _carriers.mine.own_origin(_player.position, stats.spell_evolution)
	for copy in copies:
		if spell is RuneMineStartSpell and _carriers.mine.store_lay(stats.spell_evolution):
			continue
		if spell as InstantStartSpell == null:
			if _carriers.fireball.store_throw(stats.spell_evolution):
				continue
			launch_volley(
				stats,
				body_center,
				CorruptionCast.aim_of_copy(target.position, body_center, copy, shape)
			)
			continue
		var strike := PendingStrike.new()
		strike.origin = origin
		strike.target_id = target.id
		strike.stats = stats
		_pending_strikes.append(strike)


## Die Träger werfen mit dem eigenen Wurf mit (einmal je Wurf, nicht je Kopie): Feuerbälle fliegen
## los, Kettenblitze warten wie der eigene auf das nächste Bild.
func _release_carriers(stats: EffectiveAbilityStats, target: TargetCandidate) -> void:
	if spell as InstantStartSpell == null:
		var flights := _carriers.fireball.on_throw(
			stats, _player.position, _last_targets, _rng, _world, target
		)
		if not flights.is_empty():
			_view.launch_volley(flights)
		return
	if spell as PulseStartSpell != null:
		var pulses := _carriers.pulse.on_throw(
			_player.position, _last_targets, stats.spell_evolution
		)
		_queue_carrier_strikes(pulses, stats)
		return
	if spell as ChainLightningStartSpell == null:
		return
	var strikes := _carriers.chain_strikes_on_throw(stats, target, _player.position, _last_targets)
	_queue_carrier_strikes(strikes, stats)


## Die Träger des Pulsschlags in diesem Bild: Steine und Gruppe lösen ihn mit aus, Schrittpuls macht
## die Abklingzeit frei, sobald die Figur die Schrittweite gelaufen ist.
func _drive_pulse_carriers(stats: EffectiveAbilityStats, targets: Array[TargetCandidate]) -> void:
	var pulse := spell as PulseStartSpell
	if pulse == null:
		return
	_carriers.pulse.group_radius_px = pulse.get_radius(stats)
	pulse.reach_origins = _carriers.pulse.get_reach_origins(
		_player.position, targets, stats.spell_evolution
	)
	if _carriers.pulse_steps > 0:
		pulse.get_cooldown().shorten(pulse.get_cooldown().get_remaining_ms())


## Kältestau (Frostlanze, Etappe B2): Ist der Takt um, fliegen die gesammelten Würfe als eigene
## Würfe mit dem Anteil der Entwicklung von der Stabspitze los.
func _launch_stored(
	delta_ms: float, stats: EffectiveAbilityStats, targets: Array[TargetCandidate]
) -> void:
	if spell as InstantStartSpell != null:
		return
	var evolution := stats.spell_evolution
	var aims := _carriers.fireball.release_stored(
		delta_ms, evolution, _player.position, targets, stats.range_px
	)
	for aim in aims:
		launch_volley(
			stats.with_damage_factor(evolution.get_damage_factor()), _player.position, aim.position
		)


## Die Verschmelzungen des Start-Zaubers (PRD Karten 9.5) nach den Fähigkeiten dieses Bildes, mit
## den Werten des letzten eigenen Wurfs: Glutring und Dornenmantel werfen Geschosse, Gewitterkrone
## und Minenwelle warten wie eigene Würfe aufs nächste Bild, Sonnenkorona und Feuerdrachen treffen
## sofort (Bild: `SpellFusionView`). Die Schockfront hängt am eigenen Puls (`_strike_pending`).
func throw_fusions(unlocked: UnlockedAbilities) -> void:
	var stats := _last_stats
	if stats == null or stats.spell_fusion == null:
		return
	if spell as InstantStartSpell == null:
		var flights := SpellFusionThrows.wave_flights(stats, unlocked.firewave_pulses, _rng)
		flights.append_array(
			SpellFusionThrows.coldest_lances(
				stats, _player.position, unlocked.flame_cloak_pulses, _last_targets, _rng
			)
		)
		if not flights.is_empty():
			_view.launch_volley(flights)
		return
	if spell is ChainLightningStartSpell:
		_queue_carrier_strikes(
			SpellFusionThrows.cloak_strikes(
				stats, _player.position, unlocked.flame_cloak_tick_targets
			),
			stats
		)
	if spell is RuneMineStartSpell:
		_queue_carrier_strikes(SpellFusionThrows.wave_mines(stats, unlocked.firewave_pulses), stats)
	var ids: Array[String] = []
	var part := DamageMeterSource.PART_SIDE_BEAM
	if spell is EmberBeamStartSpell:
		ids = SpellFusionThrows.cloak_targets(stats, unlocked.flame_cloak_pulses)
		var ends := SpellFusionThrows.positions_of(ids, _last_targets)
		SpellFusionView.on(_beam_view, stats.spell_fusion).show_rays(
			_player.position, ends, stats.element
		)
	if spell is EmberSpiritsStartSpell:
		part = DamageMeterSource.PART_METEOR
		ids = SpellFusionThrows.impact_targets(
			stats, unlocked.meteor_impacts, unlocked.meteor_radius_px, _last_targets
		)
		if stats.spell_fusion.trigger == SpellFusionEffect.Trigger.METEOR_IMPACT:
			SpellFusionView.on(_spirits_view, stats.spell_fusion).show_drakes(
				unlocked.meteor_impacts, unlocked.meteor_radius_px, stats.element
			)
	_own_hits.append_array(
		SpellFusionThrows.fusion_hits(stats, ids, spell.get_source_id(), part, _rng)
	)


## Die Würfe der Träger des Kettenblitzes als wartende Würfe mit ihrem Anteil am Schaden.
func _queue_carrier_strikes(
	strikes: Array[ChainCarriers.CarrierStrike], stats: EffectiveAbilityStats
) -> void:
	for carrier_strike in strikes:
		var strike := PendingStrike.new()
		strike.origin = carrier_strike.origin
		strike.target_id = carrier_strike.target_id
		strike.stats = stats.with_damage_factor(carrier_strike.damage_factor)
		strike.is_carrier = true
		strike.is_conductor = carrier_strike.is_conductor
		_pending_strikes.append(strike)


## Seelenernte eines Zaubers ohne Flug, sein liegender Boden (Rune Verweilen) und seine
## freigegebenen Würfe; leer beim Feuerball.
func _strike_pending(delta_ms: float, targets: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var instant := spell as InstantStartSpell
	if instant == null:
		return hits
	instant.track_kills(delta_ms, targets)
	hits.append_array(instant.advance_ground(delta_ms, targets))
	if _last_stats != null:
		ChainLightningFx.show_late_strikes(
			_fx, instant as ChainLightningStartSpell, _last_stats.element
		)
	_ground_view.show_puddles(instant.get_ground())
	var strikes := _pending_strikes
	_pending_strikes = []
	if _fx != null:
		_fx.set_crowd_size(targets.size())
	var pulse := spell as PulseStartSpell
	if pulse != null:
		hits.append_array(_fire_waiting_pulses(pulse, delta_ms, targets))
	var chain := spell as ChainLightningStartSpell
	for strike in strikes:
		if chain != null:
			chain.is_carrier_strike = strike.is_carrier
		if pulse != null:
			pulse.is_carrier_strike = strike.is_carrier
		var struck := (
			(instant as PulseStartSpell).strike_thorns(strike.stats, strike.origin, targets, _rng)
			if strike.is_thorn
			else instant.strike(strike.stats, strike.origin, strike.target_id, targets, _rng)
		)
		_show_strike(strike, struck)
		hits.append_array(struck)
		if pulse != null and not strike.is_carrier and not strike.is_thorn:
			var fronts := SpellFusionThrows.pulse_fronts(
				strike.stats, strike.origin, pulse.get_facing()
			)
			_queue_carrier_strikes(fronts, strike.stats)
		if chain != null:
			_carriers.chain.note_struck(
				DungeonSpellCarriers.ids_of(struck),
				strike.stats.spell_evolution,
				strike.is_conductor
			)
	if chain != null:
		chain.is_carrier_strike = false
		_heal_by_percent(chain.take_heal_percent())
	if pulse != null:
		pulse.is_carrier_strike = false
		_heal_by_tough_fire(pulse)
	var mines := spell as RuneMineStartSpell
	if mines != null:
		_mines_view.show_mines(
			delta_ms, mines.get_mines(), mines.take_explosions(), mines.get_picture()
		)
		_player.channel_speed_factor = mines.get_move_speed_factor()
	return hits


## Die wartenden Pulse des Pulsschlags (Zwillingspuls, Mittelschlag der Implosion) mit ihrem Ring.
## Vor den neuen Würfen dieses Bildes, damit ein eben gelegter Puls nicht schon dieses Bild wartet.
func _fire_waiting_pulses(
	pulse: PulseStartSpell, delta_ms: float, targets: Array[TargetCandidate]
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for fired in pulse.advance_pulses(delta_ms, targets):
		hits.append_array(fired.hits)
		if _fx != null and _last_stats != null:
			(_fx as PulseFx).show_pulse(
				fired, impacts_of(fired.hits), _last_stats.element, _last_stats.area_shape.pull_px
			)
	return hits


## Zähes Feuer (Pulsschlag-Talent): heilt, was die Pulse dieses Bildes gesammelt haben.
func _heal_by_tough_fire(pulse: PulseStartSpell) -> void:
	_heal_by_percent(pulse.take_heal_percent())


## Heilt die Figur um so viel Prozent ihres Lebens (Zähes Feuer, Wärmequelle).
func _heal_by_percent(heal_percent: float) -> void:
	if heal_percent > 0.0 and _vitals != null:
		var healed := _vitals.heal(
			_vitals.max_hp * heal_percent / 100.0, PlayerVitals.SOURCE_UPGRADE
		)
		if healed > 0.0:
			life_paid.emit(_vitals.hp, _vitals.max_hp)


## Standhaft (Pulsschlag-Talent): Faktor auf den Schaden an der Figur mit den Gegnern im Radius;
## Hitzeschild (Glutstrahl-Talent) bei voller Hitze; Geisterwacht (Glutgeister-Talent) je lebendem
## Geist, auch ausgelösten; bei jedem anderen Zauber 1.
func _get_guard_factor(stats: EffectiveAbilityStats, targets: Array[TargetCandidate]) -> float:
	var beam := spell as EmberBeamStartSpell
	if beam != null:
		return beam.get_damage_taken_factor()
	var spirits := spell as EmberSpiritsStartSpell
	if spirits != null:
		return spirits.get_damage_taken_factor(_bound.get_extra_spirit_count() if _bound else 0)
	var pulse := spell as PulseStartSpell
	if pulse == null:
		return 1.0
	return pulse.get_damage_taken_factor(stats, _player.position, targets)


## Dornenschlag (Pulsschlag-Talent): Hat die Figur seit dem letzten Bild Schaden genommen, pulst der
## Pulsschlag im nächsten Bild um sie, ohne Cast-Animation, ohne Abklingzeit und ohne als Wurf zu
## zählen (kein Auslöser, keine Meisterschaft); höchstens einmal je Sperrzeit.
func _queue_thorns(delta_ms: float, stats: EffectiveAbilityStats, vitals: PlayerVitals) -> void:
	var pulse := spell as PulseStartSpell
	if pulse == null:
		return
	if not pulse.take_thorn_pulse(delta_ms, vitals.damage_taken_count, stats.pulse_talents):
		return
	var strike := PendingStrike.new()
	strike.origin = _player.position
	strike.stats = stats
	strike.is_thorn = true
	_pending_strikes.append(strike)


## Die Optik des Start-Zaubers (`null` beim Feuerball).
func get_fx() -> StartSpellFx:
	return _fx


## Zeigt einen Wurf: den Kettenblitz von der Stabspitze durch die getroffenen Gegner (nichts, wenn
## er niemanden mehr fand), den Puls um die Figur.
func _show_strike(strike: PendingStrike, hits: Array[AbilityHit]) -> void:
	if _fx == null:
		return
	var chain := spell as ChainLightningStartSpell
	if chain != null:
		if hits.is_empty():
			return
		var muzzle := strike.origin if strike.is_carrier else _player.get_muzzle_position()
		_fx.show_strike(muzzle, muzzle, chain.get_last_strike_impacts(), 0.0, strike.stats.element)
		return
	(_fx as PulseFx).show_pulse(
		(spell as PulseStartSpell).get_last_pulse(),
		impacts_of(hits),
		strike.stats.element,
		strike.stats.area_shape.pull_px
	)


## Die Treffer eines Pulses als Einschläge für die Optik (nur Schaden und Krit-Flag zählen dort).
static func impacts_of(hits: Array[AbilityHit]) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	for index in hits.size():
		var roll := DamageRoll.create(hits[index].amount, hits[index].is_crit)
		impacts.append(SpellImpact.create(index, Vector2.ZERO, roll))
	return impacts


## Die Tiefe des Bodens (Nachleuchten, Brandspur) aus dem Look des Zaubers.
static func ground_z_of(ability_id: DungeonAbility.Id, abilities: DungeonAbilitiesConfig) -> int:
	if ability_id == DungeonAbility.Id.CHAIN_LIGHTNING:
		return abilities.chain_lightning.look.dungeon_ground_z_index
	return abilities.pulse.look.dungeon_ground_z_index


## Zauberbund: Neu gebundene Zauber bekommen ihren Wurf, dann zaubern alle.
func _cast_bonds(
	delta_ms: float, targets: Array[TargetCandidate], character_stats: AbilityCharacterStats
) -> void:
	if bond_source == null:
		return
	var percent := _content.waypoints.bond_damage_percent if _content.waypoints != null else 0.0
	for bond_index in range(_bonds.size(), bond_source.bond_ability_ids.size()):
		var ability_id := bond_source.bond_ability_ids[bond_index]
		_bonds.append(DungeonSpellBond.create(ability_id, percent, _view, _player, _content, _rng))
	for bond in _bonds:
		bond.cast(delta_ms, targets, _player.position, character_stats)


## Der gebundene Zauber des Stabs und die Zauber aus Zauberbund (Treffer, Tode, Geister).
func _get_bound_casters() -> Array[DungeonBoundCaster]:
	var casters: Array[DungeonBoundCaster] = []
	if _bound != null:
		casters.append(_bound)
	for bond in _bonds:
		casters.append(bond.get_caster())
	return casters
