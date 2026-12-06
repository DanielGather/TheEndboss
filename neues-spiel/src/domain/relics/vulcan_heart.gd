class_name VulcanHeart
extends RefCounted
## Das Herz des Vulkans (PRD_Relikte_Katalog 7.1): Ein getöteter Gegner explodiert mit `chance` und
## trifft alles im Radius mit einem Anteil des Feuerball-Schadens (ohne Krit, ohne Lebensraub).
## Kills durch Explosionen können weitere auslösen, höchstens bis `max_chain_depth`; die Tiefe eines
## solchen Kills ist die der Explosion, in deren Radius er lag, plus 1. Höchstens
## `max_explosions_per_second`, überzählige verfallen. Rein: Zufall als Parameter.

## Die Quelle der Treffer (kein Feuerball: zählt für keinen Talentbaum).
const SOURCE: StringName = &"vulcan_heart"
## So lange (Sekunden) merkt sich das Herz eine Explosion für die Tiefe der Folge-Kills.
const MEMORY_S: float = 1.0

## Alle Explosionen dieses Laufs (Statistik).
var explosion_count: int = 0
var _config: RelicRunConfig
var _chance: float
var _recent: Array[Blast] = []


## Eine Explosion: Ort, Zeit und Tiefe.
class Blast:
	extends RefCounted
	var center: Vector2
	var at_s: float
	var depth: int


static func create(config: RelicRunConfig, chance: float) -> VulcanHeart:
	var heart := VulcanHeart.new()
	heart._config = config
	heart._chance = chance
	return heart


## Die Explosionen zu diesen Toden; gibt ihre Treffer zurück (`centers` bekommt die Orte für die
## Anzeige).
func on_deaths(
	deaths: Array[EnemyDeath],
	targets: Array[TargetCandidate],
	fireball_damage: float,
	elapsed_s: float,
	rng: RandomNumberGenerator,
	centers: PackedVector2Array
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	_forget_old(elapsed_s)
	for death in deaths:
		if _chance <= 0.0 or rng.randf() >= _chance:
			continue
		var depth := _depth_of(death)
		if depth > _config.vulcan_max_chain_depth or _count_in_last_second(elapsed_s) >= _limit():
			continue
		var blast := Blast.new()
		blast.center = death.position
		blast.at_s = elapsed_s
		blast.depth = depth
		_recent.append(blast)
		explosion_count += 1
		centers.append(death.position)
		hits.append_array(_hit_all(death.position, targets, fireball_damage))
	return hits


## Tiefe 1 für einen gewöhnlichen Kill; ein Kill durch eine Explosion liegt eine Stufe tiefer als
## die tiefste gemerkte Explosion, in deren Radius er lag.
func _depth_of(death: EnemyDeath) -> int:
	if death.source_ability_id != SOURCE:
		return 1
	var deepest := 0
	for blast in _recent:
		if blast.center.distance_to(death.position) <= _config.vulcan_radius_px:
			deepest = maxi(deepest, blast.depth)
	return deepest + 1


func _count_in_last_second(elapsed_s: float) -> int:
	var count := 0
	for blast in _recent:
		if elapsed_s - blast.at_s < 1.0:
			count += 1
	return count


func _limit() -> int:
	return _config.vulcan_max_explosions_per_second


func _forget_old(elapsed_s: float) -> void:
	var kept: Array[Blast] = []
	for blast in _recent:
		if elapsed_s - blast.at_s <= MEMORY_S:
			kept.append(blast)
	_recent = kept


func _hit_all(
	center: Vector2, targets: Array[TargetCandidate], fireball_damage: float
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for target in targets:
		if target.position.distance_to(center) <= _config.vulcan_radius_px + target.radius:
			var hit := AbilityHit.create(target.id, fireball_damage * _config.vulcan_damage_factor)
			hit.source_ability_id = SOURCE
			hit.meter_source = DamageMeterSource.create(
				DamageMeterSource.OWNER_VULCAN_HEART, DamageMeterSource.PART_DIRECT
			)
			hit.lifesteal_coefficient = 0.0
			hit.element = Element.Kind.FIRE
			hits.append(hit)
	return hits
