class_name TalentPreviewSpirits
extends TalentPreviewSpell
## Die Glutgeister in der Vorschau der Formen (PRD Talentbäume der Zauber 8, Etappe 13b): der echte
## Zauber (`EmberSpiritsStartSpell`) führt seine Geister um die Figur, mit ihrer Optik
## (`EmberSpiritsView`: Koloss mit Stampfring, violette Geister des Geisterschwarms, Glutkugeln
## der Irrlichter), stumm. Die Geister handeln von selbst; die Vorschau wirft nicht. Damit der
## Geisterschwarm wächst, zählt jedes getroffene Übungsziel als Kill der Geister (es steht sofort
## wieder da und nimmt keinen Schaden).

var _view: EmberSpiritsView = null
var _spell: EmberSpiritsStartSpell = null
var _stats: EffectiveAbilityStats = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(
	stage: Node2D, config: EmberSpiritsConfig, stats: EffectiveAbilityStats, warmup: float
) -> TalentPreviewSpirits:
	var preview := TalentPreviewSpirits.new()
	preview._view = EmberSpiritsView.create(config)
	preview._view.is_muted = true
	stage.add_child(preview._view)
	# Erst im Baum abschalten (beim Eintreten schaltet Godot `_process` sonst wieder ein).
	preview._view.set_process(false)
	preview._spell = EmberSpiritsStartSpell.create(config, 0)
	preview._stats = stats
	preview._rng.seed = 1
	preview.warmup_ms = warmup
	return preview


## Die Geister handeln von selbst.
func cast(_figure: Vector2, _targets: Array[TargetCandidate]) -> void:
	pass


func advance(delta_ms: float, figure: Vector2, targets: Array[TargetCandidate]) -> void:
	var hits := _spell.lead(delta_ms, figure, targets, _stats, _rng)
	_spell.take_started_casts()
	if _stats.spirit_talents.form == EmberSpiritsTalents.Form.SWARM:
		_spell.note_deaths(_deaths_of(hits, targets))
	_view.show_spirits(
		delta_ms,
		figure,
		_spell.get_pack(),
		_spell.take_strike_points(),
		_spell.take_burst_points(),
		EmberSpiritsPicture.create(_spell, _stats)
	)
	_view.advance(delta_ms / 1000.0)


func get_view() -> Node2D:
	return _view


## Jedes Übungsziel, das ein Treffer mit Schaden erreicht hat, zählt als Kill der Geister.
static func _deaths_of(
	hits: Array[AbilityHit], targets: Array[TargetCandidate]
) -> Array[EnemyDeath]:
	var deaths: Array[EnemyDeath] = []
	for target in targets:
		var is_struck := hits.any(
			func(hit: AbilityHit) -> bool: return hit.target_id == target.id and hit.amount > 0.0
		)
		if not is_struck:
			continue
		var death := EnemyDeath.create(target.position, null)
		death.enemy_id = target.id
		death.source_ability_id = AbilityHit.SOURCE_EMBER_SPIRITS
		deaths.append(death)
	return deaths
