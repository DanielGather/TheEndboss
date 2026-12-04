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
## kurzer Zeit (längere Abklingzeit), Ruhepol ändert die Flächen je nach Stillstand. Zustand eines
## Laufs.

## Aderlass hat Leben gekostet (die Welt zeigt es wie jede andere Änderung des Lebens).
signal life_paid(hp: float, max_hp: float)

## Der Start-Zauber des Laufs: der der Fertigkeits-Rune im Stab (Feuerball, Kettenblitz oder
## Pulsschlag).
var spell: StartSpell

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
## Wo die Figur im vorigen Bild stand (Rune Sturmschritt: Würfe im Stillstand).
var _last_player_position: Vector2 = Vector2.INF
## Das Leben der Figur (aus `cast`; Aderlass zahlt damit, Glaskern setzt seinen Faktor).
var _vitals: PlayerVitals = null
## Die zweiten Würfe des Zauberechos, die noch warten.
var _echoes: SpellEchoQueue = SpellEchoQueue.new()


## Ein freigegebener Wurf eines Zaubers ohne Flug: von wo, auf wen, mit welchen Werten.
class PendingStrike:
	var origin: Vector2
	var target_id: String
	var stats: EffectiveAbilityStats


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
	caster._use_start_spell(GameState.get_start_ability_id())
	return caster


## Dev-Schalter „Start-Zauber wechseln“ (PRD Kettenblitz/Pulsschlag 8, nur im Debug-Build): Ab jetzt
## zaubert die Figur diesen Start-Zauber, mit seiner Optik und seinem Boden. Runen im Stab und
## Karten des Laufs bleiben; es wirkt, was zum neuen Zauber passt. Würfe, die noch auf ihr Bild
## warten, fallen weg.
func switch_start_spell(ability_id: DungeonAbility.Id) -> void:
	if spell != null and spell.get_ability_id() == ability_id:
		return
	for old_view: Node in [_fx, _ground_view]:
		if old_view != null:
			old_view.queue_free()
	_fx = null
	_ground_view = null
	_pending_strikes.clear()
	_echoes.clear()
	_use_start_spell(ability_id)


## Baut den Start-Zauber dieser Fähigkeit mit Optik und Boden; die Kunstwerke hören auf ihn.
func _use_start_spell(ability_id: DungeonAbility.Id) -> void:
	spell = _create_start_spell(ability_id, _view, _content)
	_fx = StartSpellFx.create_for(
		spell.get_ability_id(), _content.abilities, GameState.game_content.element_config
	)
	if _fx != null:
		_view.add_child(_fx)
		_fx.put_ground_at(_ground_z_of(spell.get_ability_id(), _content.abilities))
	if spell is InstantStartSpell:
		_ground_view = EmberPuddlesView.new()
		_view.add_child(_ground_view)
	if _behaviors.actives != null:
		_behaviors.actives.start_spell_source = spell.get_source_id()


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
	_echoes.advance(delta_ms)
	var is_standing := _player.position.is_equal_approx(_last_player_position)
	_last_player_position = _player.position
	var disabled := _content.dev_config.get_disabled_ability_ids(is_debug_build)
	if disabled.has(spell.get_ability_id()):
		return
	var computed := compute_stats(character_stats)
	vitals.damage_taken_factor = CorruptionCast.get_damage_taken_factor(computed.corruption_shape)
	var stats := spell.adapt(computed, vitals.get_hp_fraction())
	var standstill_factor := stats.trade_shape.get_standstill_factor(is_standing)
	if standstill_factor != 1.0:
		stats = stats.with_damage_factor(standstill_factor)
	stats = _apply_keystones(stats, vitals.get_rules(), is_standing)
	var target := spell.plan_cast(
		delta_ms, _player.position, targets, stats, _content.dungeon_config.cooldown_while_no_target
	)
	if target == null:
		return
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
	_view.launch_shot(stats, angle, muzzle, _rng)
	_behaviors.fire_mirror(_view, stats, aim_point, _rng)


## Ein Bild der Geschosse: Gibt ihre Treffer zurück, im Lauf mit dem Lebensraub-Anteil des Zaubers
## (`with_lifesteal`); im Sterben der Figur ohne ihn, wie bisher.
func advance(
	delta_ms: float, targets: Array[TargetCandidate], world_size: Vector2, with_lifesteal: bool
) -> Array[AbilityHit]:
	var hits := _view.advance(delta_ms, targets, world_size, _player.position)
	hits.append_array(_strike_pending(delta_ms, targets))
	if not with_lifesteal:
		return hits
	var lifesteal := spell.get_ability_def(_content.abilities).traits.lifesteal_coefficient
	return AbilityHit.scale_lifesteal_all(hits, lifesteal)


## Der Start-Zauber zu dieser Fähigkeit (`GameState.get_start_ability_id`): ein Zauber ohne Flug
## mit dem Blinkfeuer der Schlüsselknoten, sonst der Feuerball der Szene.
static func _create_start_spell(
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
	var echo := _vitals.get_rules().get_spell_echo() if _vitals != null else null
	if echo != null:
		_echoes.add(
			echo.echo_delay_ms,
			func() -> void: _release_copies(stats, _player.position, target, copies)
		)


## Zauberecho und Ruhepol an den Werten des nächsten Wurfs: längere Abklingzeit, Flächen je nach
## Stillstand.
static func _apply_keystones(
	stats: EffectiveAbilityStats, rules: CharacterRules, is_standing: bool
) -> EffectiveAbilityStats:
	var adapted := stats
	var area_rule := rules.get_standstill_area()
	if area_rule != null:
		adapted = adapted.with_area_scale(area_rule.get_area_factor(is_standing))
	var echo := rules.get_spell_echo()
	if echo != null:
		adapted = adapted.with_cooldown_factor(echo.get_cooldown_factor())
	return adapted


## Die Kopien eines Wurfs (Instabil: die zweite leicht gedreht): Feuerbälle fliegen los, ein Zauber
## ohne Flug wartet auf das nächste Bild.
func _release_copies(
	stats: EffectiveAbilityStats, body_center: Vector2, target: TargetCandidate, copies: int
) -> void:
	var shape := stats.corruption_shape
	for copy in copies:
		if spell as InstantStartSpell == null:
			launch_volley(
				stats,
				body_center,
				CorruptionCast.aim_of_copy(target.position, body_center, copy, shape)
			)
			continue
		var strike := PendingStrike.new()
		strike.origin = _player.position
		strike.target_id = target.id
		strike.stats = stats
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
	_ground_view.show_puddles(instant.get_ground())
	var strikes := _pending_strikes
	_pending_strikes = []
	if _fx != null:
		_fx.set_crowd_size(targets.size())
	for strike in strikes:
		var struck := instant.strike(strike.stats, strike.origin, strike.target_id, targets, _rng)
		_show_strike(strike, struck)
		hits.append_array(struck)
	return hits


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
		var muzzle := _player.get_muzzle_position()
		_fx.show_strike(muzzle, muzzle, chain.get_last_links(), 0.0, strike.stats.element)
		return
	var pulse := (spell as PulseStartSpell).get_last_pulse()
	_fx.show_strike(
		pulse.center,
		pulse.center,
		_impacts_of(hits),
		pulse.radius,
		strike.stats.element,
		strike.stats.area_shape.pull_px
	)


## Die Treffer eines Pulses als Einschläge für die Optik (nur Schaden und Krit-Flag zählen dort).
static func _impacts_of(hits: Array[AbilityHit]) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	for index in hits.size():
		var roll := DamageRoll.create(hits[index].amount, hits[index].is_crit)
		impacts.append(SpellImpact.create(index, Vector2.ZERO, roll))
	return impacts


## Die Tiefe des Bodens (Nachleuchten, Brandspur) aus dem Look des Zaubers.
static func _ground_z_of(ability_id: DungeonAbility.Id, abilities: DungeonAbilitiesConfig) -> int:
	if ability_id == DungeonAbility.Id.CHAIN_LIGHTNING:
		return abilities.chain_lightning.look.dungeon_ground_z_index
	return abilities.pulse.look.dungeon_ground_z_index
