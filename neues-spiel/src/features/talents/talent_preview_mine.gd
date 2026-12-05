class_name TalentPreviewMine
extends TalentPreviewSpell
## Die Runenmine in der Vorschau der Formen (PRD Talentbäume der Zauber 8, Etappe 13b): der echte
## Zauber (`RuneMineStartSpell`, als Hauptzauber) legt seine Minen reihum an Plätze um die Figur,
## mit ihrer Optik (`RuneMineView`: springende Minen mit Spur, Ring aus kleinen Minen, tickende
## Zeitbomben), stumm. Die Übungsziele stehen still und nehmen keinen Schaden.

var _view: RuneMineView = null
var _spell: RuneMineStartSpell = null
var _stats: EffectiveAbilityStats = null
var _lay_offsets: PackedVector2Array = PackedVector2Array()
var _lays: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Die Mine mit den Werten `stats` (samt Talent) auf der Bühne `stage`; `lay_offsets`: die Plätze
## (relativ zur Figur), an die sie reihum gelegt wird.
static func create(
	stage: Node2D,
	config: RuneMineConfig,
	stats: EffectiveAbilityStats,
	lay_offsets: PackedVector2Array,
	interval_ms: float,
	warmup: float
) -> TalentPreviewMine:
	var preview := TalentPreviewMine.new()
	preview._view = RuneMineView.create(config)
	preview._view.is_muted = true
	stage.add_child(preview._view)
	# Erst im Baum abschalten (beim Eintreten schaltet Godot `_process` sonst wieder ein).
	preview._view.set_process(false)
	preview._spell = RuneMineStartSpell.create(config, 0)
	preview._spell.is_main = true
	preview._stats = stats
	preview._lay_offsets = lay_offsets
	preview._rng.seed = 1
	preview.cast_interval_ms = interval_ms
	preview.warmup_ms = warmup
	return preview


func cast(figure: Vector2, targets: Array[TargetCandidate]) -> void:
	var origin := figure + _lay_offsets[_lays % _lay_offsets.size()]
	_lays += 1
	_spell.strike(_stats, origin, targets[0].id, targets, _rng)


func advance(delta_ms: float, _figure: Vector2, targets: Array[TargetCandidate]) -> void:
	_spell.advance_ground(delta_ms, targets)
	_view.show_mines(delta_ms, _spell.get_mines(), _spell.take_explosions(), _spell.get_picture())
	_view.advance(delta_ms / 1000.0)


func get_view() -> Node2D:
	return _view
