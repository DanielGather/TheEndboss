class_name DungeonRelicBehaviors
extends RefCounted
## Die Verhalten der Relikte im Lauf (PRD_Relikte_Katalog 3 und 7), aus der Welt herausgelöst: die
## Brandflächen der Aschekrone nach jeder Feuerwelle. Die Stärken kommen aus den `RunModifiers`, die
## festen Werte aus der `RelicRunConfig`. Ohne die passenden Relikte tut es nichts.

var _modifiers: RunModifiers
var _config: RelicRunConfig
var _view: RelicEffectsView
var _ash_fields: AshFields


## `view_parent` bekommt die Ansicht (unter den Figuren). Gibt dem Feuerball seine Schuss-Relikte
## und den Funken die Seelenkette.
static func create(
	modifiers: RunModifiers,
	config: RelicRunConfig,
	view_parent: Node,
	fireball: DungeonFireball,
	upgrade_behaviors: UpgradeBehaviors
) -> DungeonRelicBehaviors:
	var behaviors := DungeonRelicBehaviors.new()
	behaviors._modifiers = modifiers
	behaviors._config = config
	behaviors._ash_fields = AshFields.create(config)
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
