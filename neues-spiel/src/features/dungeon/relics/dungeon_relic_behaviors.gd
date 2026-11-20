class_name DungeonRelicBehaviors
extends RefCounted
## Die Verhalten der Relikte im Lauf (PRD_Relikte_Katalog 3 und 7), aus der Welt herausgelöst: die
## Brandflächen der Aschekrone nach jeder Feuerwelle, die Explosionen des Herz des Vulkans und die
## Zeitlupe des Zeitsands. Die Stärken kommen aus den `RunModifiers`, die
## festen Werte aus der `RelicRunConfig`. Ohne die passenden Relikte tut es nichts.

var _modifiers: RunModifiers
var _config: RelicRunConfig
var _view: RelicEffectsView
var _ash_fields: AshFields
var _vulcan: VulcanHeart
var _time_sand: TimeSand
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _hud: DungeonHud
var _was_slowed: bool = false
var _upgrade_behaviors: UpgradeBehaviors
var _fireball_damage: Callable


## `view_parent` bekommt die Ansicht (unter den Figuren). Gibt dem Feuerball seine Schuss-Relikte
## und den Funken die Seelenkette.
static func create(
	modifiers: RunModifiers,
	view_parent: Node,
	fireball: DungeonFireball,
	upgrade_behaviors: UpgradeBehaviors,
	hud: DungeonHud,
	fireball_damage: Callable
) -> DungeonRelicBehaviors:
	var config := GameState.game_content.relics.run_config
	var behaviors := DungeonRelicBehaviors.new()
	behaviors._upgrade_behaviors = upgrade_behaviors
	behaviors._fireball_damage = fireball_damage
	behaviors._modifiers = modifiers
	behaviors._config = config
	behaviors._ash_fields = AshFields.create(config)
	behaviors._vulcan = VulcanHeart.create(config, modifiers.vulcan_explosion_chance)
	behaviors._time_sand = TimeSand.create(config, modifiers.time_sand_duration_s)
	behaviors._hud = hud
	behaviors._rng.randomize()
	behaviors._view = RelicEffectsView.new()
	behaviors._view.name = "RelicEffects"
	behaviors._view.setup(config)
	view_parent.add_child(behaviors._view)
	fireball.apply_relics(modifiers, config)
	upgrade_behaviors.spark_chain_damage = modifiers.spark_chain_damage
	upgrade_behaviors.spark_chain_range_px = config.spark_chain_range_px
	return behaviors


## Ein Schritt nach den freigeschalteten Fähigkeiten: Jede Feuerwelle dieses Bildes hinterlässt eine
## Brandfläche (Aschekrone); die Flächen ticken. Gibt die Treffer zurück.
func advance(
	delta_ms: float, unlocked: UnlockedAbilities, targets: Array[TargetCandidate]
) -> Array[AbilityHit]:
	if _modifiers.ash_crown_damage > 0.0:
		for pulse in unlocked.firewave_pulses:
			_ash_fields.spawn(
				pulse.center,
				pulse.radius,
				unlocked.firewave_pulse_damage,
				_modifiers.ash_crown_damage
			)
	var hits := _ash_fields.advance(delta_ms, targets)
	_view.show_fields(_ash_fields.get_fields())
	_view.advance(delta_ms)
	return hits


func get_ash_fields() -> AshFields:
	return _ash_fields


func get_vulcan_heart() -> VulcanHeart:
	return _vulcan


## Kills dieses Bildes: Herz des Vulkans (Explosionen mit Ring); der Feuerball-Schaden wird nur
## gerechnet, wenn das Relikt wirkt.
func on_deaths(
	deaths: Array[EnemyDeath], targets: Array[TargetCandidate], elapsed_s: float
) -> Array[AbilityHit]:
	if _modifiers.vulcan_explosion_chance <= 0.0 or deaths.is_empty():
		return []
	var centers := PackedVector2Array()
	var hits := _vulcan.on_deaths(
		deaths, targets, _fireball_damage.call(), elapsed_s, _rng, centers
	)
	for center in centers:
		_view.show_ring(center, _config.vulcan_radius_px)
	return hits


## Der Zeitfaktor der Gegner und ihrer Geschosse: Letzter Funke (Kunstwerk) mal Zeitsand (Relikt);
## beim Beginn einer Zeitlupe ein Banner.
func get_world_time_scale(elapsed_s: float) -> float:
	var is_slowed := _time_sand.is_active(elapsed_s)
	if is_slowed and not _was_slowed and _hud != null:
		_hud.show_banner(_config.time_sand_banner_text)
	_was_slowed = is_slowed
	return (
		_upgrade_behaviors.offense.get_world_time_scale()
		* _time_sand.get_enemy_time_scale(elapsed_s)
	)
