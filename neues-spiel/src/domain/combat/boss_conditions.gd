class_name BossConditions
extends RefCounted
## Die Zustände der Ziele im Boss-Kampf (PRD Elemente und Zustände 6.6), je Ziel (`CombatTarget.
## target_id`): Feuer setzt in Brand, Blitz schockt, Frost füllt die Frostleiste (`BossFrostGauge`).
## Brand und Schock haben dieselben Werte wie im Dungeon (`EnemyBurn`, `EnemyShock`), die Talente
## des Feuerballs wirken im Boss-Kampf nicht. Bosse frieren nicht ein und werden nicht langsamer.
## Entscheidet nur: Wer Schaden anwendet, liest die Faktoren und die fälligen Brand-Takte. Zustand
## eines Kampfs.

var _config: StatusEffectConfig = null
var _by_target: Dictionary[int, TargetConditions] = {}
## Die Regeln der Figur (Berufung): verstärken jeden Zustand beim Auflegen.
var _rules: CharacterRules = CharacterRules.create_empty()


## Die Zustände eines Ziels.
class TargetConditions:
	var burn: EnemyBurn = EnemyBurn.new()
	var shock: EnemyShock = EnemyShock.new()
	var frost: BossFrostGauge = BossFrostGauge.new()


## Ein fälliger Brand-Takt: an welchem Ziel, wie viel Schaden (mit dem Faktor von Spröde, ohne den
## eigenen des Ziels), mit welchem Anteil des Lebensraubs und wo (setzt der Aufrufer). Auch
## Explosionen, Blitzschläge, Scherben und Boden kommen so zurück.
class BurnTick:
	var target_id: int
	var damage: float
	var lifesteal_coefficient: float
	var position: Vector2 = Vector2.ZERO
	## Zeile und Teil im Damage-Meter (PRD Damage-Meter A1): der Brand die Zeile seines Entzünders
	## mit dem Teil „Brand“; `null` = nicht zugeordnet. Nur Statistik.
	var meter_source: DamageMeterSource = null

	## Der Takt als Wurf für die Arena: sein Schaden, nie kritisch, mit seiner Meter-Quelle.
	func to_roll() -> DamageRoll:
		var roll := DamageRoll.create(damage, false)
		roll.meter_source = meter_source
		return roll


## Ohne `config` (`null`) legt kein Treffer etwas auf.
static func create(config: StatusEffectConfig) -> BossConditions:
	var conditions := BossConditions.new()
	conditions._config = config
	return conditions


## Ab jetzt verstärken diese Regeln der Figur jeden Zustand (`CharacterRules.boost_status`).
func use_rules(rules: CharacterRules) -> void:
	_rules = rules


## Legt den Zustand des Elements auf das Ziel, aus dem Schaden des Treffers `hit_damage` und der
## Zustandsstärke `status_power` (0,5 = +50 %). `max_hp` ist das volle Leben des Ziels für die
## Frostleiste (0 = es hat keine). `duration_factor` verlängert den Zustand (Nachbrenner);
## `chill_factor` vervielfacht die Füllung der Frostleiste (Frostlanze), `chill_flat` füllt sie fest
## dazu (Runenwort Wintergrab). `hit_meter_source`: die Quelle des Treffers im Damage-Meter; ein
## Brand trägt sie als Teil „Brand“ (`null` = keine).
func apply(
	target_id: int,
	element: Element.Kind,
	status_power: float,
	hit_damage: float,
	max_hp: float,
	duration_factor: float = 1.0,
	chill_factor: float = 1.0,
	chill_flat: float = 0.0,
	hit_meter_source: DamageMeterSource = null
) -> void:
	if _config == null or element == Element.Kind.NONE or hit_damage <= 0.0:
		return
	var status := StatusParams.for_boss_hit(_config, element, status_power)
	status.extend_duration(duration_factor)
	status.chill_buildup_factor *= chill_factor
	status.chill_flat = chill_flat
	_rules.boost_status(status)
	var conditions := _get_or_add(target_id)
	match element:
		Element.Kind.FIRE:
			conditions.burn.ignite(status, hit_damage, &"", hit_meter_source)
		Element.Kind.FROST:
			conditions.frost.add(status, hit_damage, max_hp)
		Element.Kind.LIGHTNING:
			conditions.shock.apply(status)


## Faktor auf einen Treffer am Ziel: ein Krit auf das geschockte mehr, spröde mehr, sonst 1.
func get_hit_factor(target_id: int, is_crit: bool) -> float:
	var conditions := get_target(target_id)
	if conditions == null:
		return 1.0
	return (
		conditions.shock.get_crit_damage_factor(is_crit)
		* conditions.frost.get_damage_taken_factor()
	)


## Lässt alle Zustände laufen (das gedeckelte Delta in Millisekunden) und gibt die fälligen
## Brand-Takte zurück.
func advance(delta_ms: float) -> Array[BurnTick]:
	var ticks: Array[BurnTick] = []
	for target_id in _by_target:
		var conditions := _by_target[target_id]
		var tick_damage := conditions.burn.advance(delta_ms)
		if tick_damage > 0.0:
			var tick := BurnTick.new()
			tick.target_id = target_id
			tick.damage = tick_damage * conditions.frost.get_damage_taken_factor()
			tick.lifesteal_coefficient = conditions.burn.lifesteal_coefficient
			tick.meter_source = conditions.burn.meter_source
			ticks.append(tick)
		conditions.shock.advance(delta_ms)
		conditions.frost.advance(delta_ms)
	return ticks


## Vergisst die Zustände der Ziele, die es nicht mehr gibt (`kept_ids`: die es noch gibt).
func forget_all_except(kept_ids: Array[int]) -> void:
	for target_id: int in _by_target.keys():
		if not kept_ids.has(target_id):
			_by_target.erase(target_id)


## Die Zustände dieses Ziels (`null`, solange es keinen hatte).
func get_target(target_id: int) -> TargetConditions:
	return _by_target.get(target_id, null)


func _get_or_add(target_id: int) -> TargetConditions:
	if not _by_target.has(target_id):
		_by_target[target_id] = TargetConditions.new()
	return _by_target[target_id]
