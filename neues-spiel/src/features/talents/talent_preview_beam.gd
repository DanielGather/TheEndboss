class_name TalentPreviewBeam
extends TalentPreviewSpell
## Der Glutstrahl in der Vorschau der Formen (PRD Talentbäume der Zauber 8, Etappe 13a): der echte
## Strahl (`EmberBeamStartSpell`) brennt jedes Bild auf den Übungszielen und heizt auf, mit seiner
## Optik (`EmberBeamView`: Prisma, Kegel, Leuchtfeuer), stumm. Er wirft nicht; die Zeit seiner
## Optik gibt nur die Vorschau vor.

var _view: EmberBeamView = null
var _spell: EmberBeamStartSpell = null
var _stats: EffectiveAbilityStats = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(
	stage: Node2D, config: EmberBeamConfig, stats: EffectiveAbilityStats
) -> TalentPreviewBeam:
	var preview := TalentPreviewBeam.new()
	preview._view = EmberBeamView.create(config)
	preview._view.is_muted = true
	stage.add_child(preview._view)
	# Erst im Baum abschalten (beim Eintreten schaltet Godot `_process` sonst wieder ein).
	preview._view.set_process(false)
	preview._spell = EmberBeamStartSpell.create(config, 0)
	preview._stats = stats
	preview._rng.seed = 1
	return preview


## Der Strahl wirft nicht; er brennt in jedem Bild.
func cast(_figure: Vector2, _targets: Array[TargetCandidate]) -> void:
	pass


func advance(delta_ms: float, figure: Vector2, targets: Array[TargetCandidate]) -> void:
	_spell.channel(delta_ms, figure, targets, _stats, _rng)
	_view.show_beam(
		figure, _spell.get_beam_ends(), _spell.get_heat_fraction(), _spell.get_picture()
	)
	_view.advance(delta_ms / 1000.0)


func get_view() -> Node2D:
	return _view
