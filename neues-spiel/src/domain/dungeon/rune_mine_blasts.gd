class_name RuneMineBlasts
extends RefCounted
## Die Explosionen der Runenmine an einem Ort (PRD Zauber, Auslöser, Runenwörter 4.4) und die, die
## erst später kommen (PRD Talentbäume der Zauber 7.4: Nachbeben, Doppelsprung). Eine Explosion
## trifft jeden Gegner, dessen Trefferkreis in ihren Umkreis ragt, einmal mit vollem Schaden,
## mit den Meisterschaften „Flächen“, dem Runenwort Mahlstrom und dem Zug von Strudel. Zuordnen
## (Quelle, Element) muss der `RuneMineStartSpell`. Zustand eines Laufs.


## Eine Explosion, die noch wartet.
class Pending:
	var center: Vector2
	var radius_px: float
	var damage: float
	var is_crit: bool
	var wait_ms: float
	var stats: EffectiveAbilityStats


var _pending: Array[Pending] = []


## Merkt eine Explosion vor, die nach `wait_ms` an `center` kommt.
func add(
	center: Vector2,
	radius_px: float,
	roll: DamageRoll,
	wait_ms: float,
	stats: EffectiveAbilityStats
) -> void:
	var pending := Pending.new()
	pending.center = center
	pending.radius_px = radius_px
	pending.damage = roll.damage
	pending.is_crit = roll.is_crit
	pending.wait_ms = wait_ms
	pending.stats = stats
	_pending.append(pending)


## Ein Bild: Gibt die Explosionen zurück, deren Zeit gekommen ist (und vergisst sie).
func take_due(delta_ms: float) -> Array[Pending]:
	var due: Array[Pending] = []
	var waiting: Array[Pending] = []
	for pending in _pending:
		pending.wait_ms -= delta_ms
		if pending.wait_ms <= 0.0:
			due.append(pending)
		else:
			waiting.append(pending)
	_pending = waiting
	return due


## Die Treffer einer Explosion an `center` mit diesem Schaden an `enemies`.
static func hits_in(
	center: Vector2,
	radius_px: float,
	damage: float,
	is_crit: bool,
	stats: EffectiveAbilityStats,
	enemies: Array[TargetCandidate],
	specialization: AreaSpecializationRule
) -> Array[AbilityHit]:
	var reached: Array[TargetCandidate] = []
	for enemy in enemies:
		if PulseWave.get_gap(center, enemy.position, enemy.radius) <= radius_px:
			reached.append(enemy)
	var hits: Array[AbilityHit] = []
	for enemy in reached:
		var gap := PulseWave.get_gap(center, enemy.position, enemy.radius)
		var factor := 1.0
		if specialization != null:
			factor = specialization.get_factor(gap, radius_px, reached.size())
		factor *= stats.rune_words.get_maelstrom_factor(gap, radius_px)
		var hit := AbilityHit.create(enemy.id, damage * factor, is_crit)
		var to_center := center - enemy.position
		if not to_center.is_zero_approx():
			hit.push = to_center.normalized() * stats.area_shape.get_pull_distance(gap)
		hits.append(hit)
	return hits
