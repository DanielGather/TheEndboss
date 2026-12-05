class_name TalentPreviewLance
extends TalentPreviewSpell
## Die Frostlanze in der Vorschau der Formen (PRD Talentbäume der Zauber 8, Etappe 13a): echte
## Geschosse der Szene `DungeonFireball` mit ihrer Optik (Lanzen, Fächer-Bogen, Wände, Ringe,
## Kältewellen), stumm, ohne die Kunstwerke, Relikte und das Blinkfeuer des Spielers: nur die Form.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")

var _weapon: DungeonFireball = null
var _spell: FrostLanceStartSpell = null
var _stats: EffectiveAbilityStats = null
var _world: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Die Lanze mit den Werten `stats` (samt Talent) auf der Bühne `stage`, deren Welt `world` groß
## ist (dort enden die Lanzen).
static func create(
	stage: Node2D, config: FrostLanceConfig, stats: EffectiveAbilityStats, world: Vector2
) -> TalentPreviewLance:
	var preview := TalentPreviewLance.new()
	preview._weapon = SCENE.instantiate() as DungeonFireball
	preview._weapon.is_muted = true
	stage.add_child(preview._weapon)
	preview._weapon.effects = FireballEffects.create(ArtworkEffectSet.new())
	preview._weapon.blink_crits = BlinkCritShots.create(0)
	preview._weapon.end_steady_hand()
	preview._spell = FrostLanceStartSpell.create(preview._weapon.get_shots(), config)
	preview._stats = stats
	preview._world = world
	preview._rng.seed = 1
	return preview


func cast(figure: Vector2, targets: Array[TargetCandidate]) -> void:
	var aim := targets[0].position
	_weapon.launch_shot(
		_spell.adapt(_stats, 1.0), (aim - figure).angle(), figure, _rng, figure.distance_to(aim)
	)


func advance(delta_ms: float, figure: Vector2, targets: Array[TargetCandidate]) -> void:
	_weapon.advance(delta_ms, targets, _world, figure)


func get_view() -> Node2D:
	return _weapon
