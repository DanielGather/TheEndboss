class_name DungeonSpellcaster
extends RefCounted
## Der Start-Zauber der Figur im Dungeon (PRD Kettenblitz/Pulsschlag 4.1), aus der Welt
## herausgelöst wie der `PlayerSpellcaster` aus der Boss-Arena: Der `StartSpell` entscheidet (Ziel,
## Abklingzeit, Salve), die Figur spielt die Cast-Animation und gibt den Wurf an der Stabspitze frei
## (samt Spiegelbild), die Szene des Zaubers lässt ihn fliegen. Die Treffer gibt `advance` zurück;
## anwenden muss sie die Welt (Call down, signal up per Rückgabe). Zustand eines Laufs.

## Der Start-Zauber des Laufs (heute immer der Feuerball).
var spell: StartSpell

var _view: DungeonFireball
var _player: PlayerCharacter
var _behaviors: UpgradeBehaviors
var _content: DungeonContent
## Die gewählten Upgrade-Effekte einer Fähigkeit (`func(DungeonAbility.Id) -> Array`).
var _effects_for: Callable
var _rng: RandomNumberGenerator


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
	caster.spell = FireballStartSpell.create(view.get_shots())
	caster._view = view
	caster._player = player
	caster._behaviors = behaviors
	caster._content = content
	caster._effects_for = effects_for
	caster._rng = rng
	if behaviors.actives != null:
		behaviors.actives.start_spell_source = caster.spell.get_source_id()
	return caster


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
## schaltet den Zauber ab.
func cast(
	delta_ms: float,
	targets: Array[TargetCandidate],
	character_stats: AbilityCharacterStats,
	hp_fraction: float,
	is_debug_build: bool
) -> void:
	var disabled := _content.dev_config.get_disabled_ability_ids(is_debug_build)
	if disabled.has(spell.get_ability_id()):
		return
	var stats := spell.adapt(compute_stats(character_stats), hp_fraction)
	var target := spell.plan_cast(
		delta_ms, _player.position, targets, stats, _content.dungeon_config.cooldown_while_no_target
	)
	if target == null:
		return
	var body_center := _player.position
	_player.play_cast(
		target.position.x - body_center.x,
		func() -> void: launch_volley(stats, body_center, target.position)
	)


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
	if not with_lifesteal:
		return hits
	var lifesteal := spell.get_ability_def(_content.abilities).traits.lifesteal_coefficient
	return AbilityHit.scale_lifesteal_all(hits, lifesteal)
