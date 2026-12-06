class_name PulseArenaSpell
extends InstantArenaSpell
## Der Pulsschlag als Start-Zauber im Boss-Kampf (PRD Kettenblitz/Pulsschlag 5.2): Solange `fire`
## gehalten wird, pulst er im Takt seiner Abklingzeit um die Mitte der Figur (nicht um die
## Stabspitze, der Zielpunkt zählt nicht). Getroffen wird jedes Ziel, dessen Trefferkreis in den
## Kreis ragt: Der Boss muss hineinragen. Ein Puls würfelt EINEN Schaden mit Krit; jedes Ziel
## bekommt ihn mit dem Faktor seines Abstands (`PulseWave`), alle tragen das Krit-Flag.
##
## Sitzt die Figur im Käfig des Boss (Knochengefängnis), trifft der Puls nur die Käfigwand, wenn er
## bis dorthin reicht; durch die Wand trifft er nichts. Von den Zielen, die in einer Reihenfolge
## getroffen werden müssen (Siegel und Kristalle des Archivars), trifft ein Puls höchstens das
## nächste: Ein Treffer auf ein falsches bestraft, und zielen lässt sich ein Puls nicht.
## Abklingzeit, Salve, Blinkfeuer und Seelenernte je Treffer hält `InstantArenaSpell`; der Radius
## wächst mit dem Wirkungsbereich und den Flächen-Zuschlägen der Runen und Schlüsselknoten
## (`BossFireballBoost.area_factor`).
##
## Flächen-Runen (Etappe 8): Mit Verweilen bleibt jeder Puls als brennender Boden liegen (Takte
## mit dem Schaden der Mitte, nie an Käfig, Siegeln oder Kristallen; im Käfig legt der Puls keinen
## Boden, durch die Wand brennt nichts). Strudel zieht hier niemanden (Boss und Ziele der Arena
## stehen fest): Jedes Ziel zählt für den Schaden um den Zug näher an der Mitte. Zustand eines
## Kampfs.

## Ziele, die in einer Reihenfolge getroffen werden müssen; ein Puls trifft von ihnen nur das
## nächste.
const PUZZLE_KINDS: Array[CombatTarget.Kind] = [CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL]

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null

var _config: PulseConfig
## Der liegende Boden der Rune Verweilen.
var _ground: EmberPuddleField = EmberPuddleField.new()


## `boost` aus den Runen und Schlüsselknoten, mit dem Element des Pulsschlags als Grundlage.
static func create(config: PulseConfig, boost: BossFireballBoost) -> PulseArenaSpell:
	var spell := PulseArenaSpell.new()
	spell._config = config
	spell._use_boost(boost)
	spell._ground.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_GROUND
	)
	return spell


func get_base_cooldown_s() -> float:
	return _config.base_cooldown_ms / 1000.0


## Der Puls geht von der Mitte der Figur aus.
func get_origin(_muzzle: Vector2, body_center: Vector2) -> Vector2:
	return body_center


## Der Radius mit Wirkungsbereich und Flächen-Zuschlägen.
func get_radius() -> float:
	return _config.base_radius_px * _boost.area_factor


## Ein Puls um `origin` (die Mitte der Figur). Jeder Einschlag ist ein Treffer und gibt einen Stapel
## der Seelenernte; liegt auf dem Rand des Ziels, der der Figur zugewandt ist. Ohne Ziel im Kreis
## leer, ohne einen Wurf des Blinkfeuers zu verbrauchen.
func strike(
	origin: Vector2,
	_aim_point: Vector2,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var radius := get_radius() * stats.area_scale
	var reached := find_reached(origin, targets, radius)
	var impacts: Array[SpellImpact] = []
	if reached.is_empty():
		return impacts
	var boosted := _take_strike_stats(stats)
	var roll := FireballDamage.roll_fireball_damage(
		SpellCombatStats.create(
			boosted.damage * _config.base_damage_factor,
			boosted.crit_chance,
			boosted.crit_damage,
			0.0
		),
		rng
	)
	var shape := _boost.area_shape
	for index in reached:
		var hitbox := targets[index].hitbox
		var gap := gap_to(origin, targets[index])
		gap -= shape.get_pull_distance(gap)
		var factor := PulseWave.get_damage_factor(gap, radius, _config.edge_damage_percent)
		if specialization != null:
			factor *= specialization.get_factor(gap, radius, reached.size())
		factor *= _boost.rune_words.get_maelstrom_factor(gap, radius)
		impacts.append(
			SpellImpact.create(
				index,
				rim_towards(origin, hitbox),
				DamageRoll.create(roll.damage * factor, roll.is_crit)
			)
		)
	_harvest(impacts.size())
	SpellImpact.claim_meter_all(
		impacts,
		DamageMeterSource.create(DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_DIRECT)
	)
	var is_caged := targets[reached[0]].kind == CombatTarget.Kind.CAGE
	if shape.ground != null and not is_caged:
		_ground.spawn_sized(
			origin,
			radius,
			roll.damage,
			shape.ground,
			_boost.element,
			_boost.rune_words.ground_growth_percent_per_s
		)
	return impacts


## Die fälligen Takte des Bodens an Zielen, die er treffen darf (kein Käfig, keine Siegel und
## Kristalle).
func advance_ground(
	delta_ms: float, targets: Array[CombatTarget]
) -> Array[BossConditions.BurnTick]:
	return tick_ground(_ground, delta_ms, targets)


## Die fälligen Takte eines liegenden Bodens `ground` an Zielen, die er treffen darf (kein Käfig,
## keine Siegel und Kristalle); auch für die Explosionen der Runenmine. Die Takte tragen die
## Meter-Quelle des Bodens (`EmberPuddleField.meter_source`).
static func tick_ground(
	ground: EmberPuddleField, delta_ms: float, targets: Array[CombatTarget]
) -> Array[BossConditions.BurnTick]:
	var candidates: Array[TargetCandidate] = []
	for index in targets.size():
		var target := targets[index]
		if target.kind == CombatTarget.Kind.CAGE or PUZZLE_KINDS.has(target.kind):
			continue
		candidates.append(
			TargetCandidate.create(str(index), target.hitbox.center, target.hitbox.radius)
		)
	var ticks: Array[BossConditions.BurnTick] = []
	for hit in ground.advance(delta_ms, candidates):
		var tick := BossConditions.BurnTick.new()
		tick.target_id = targets[int(hit.target_id)].target_id
		tick.damage = hit.amount
		tick.lifesteal_coefficient = hit.lifesteal_coefficient
		tick.meter_source = hit.meter_source
		ticks.append(tick)
	return ticks


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Die Indizes der Ziele im Kreis. Sitzt die Figur in einem Käfig, nur dessen Wand (wenn sie in
## Reichweite ist); sonst jedes Ziel außer Käfigen, von Siegeln und Kristallen nur das nächste.
static func find_reached(
	origin: Vector2, targets: Array[CombatTarget], radius: float
) -> Array[int]:
	var reached: Array[int] = []
	for index in targets.size():
		var target := targets[index]
		if target.kind != CombatTarget.Kind.CAGE:
			continue
		if origin.distance_to(target.hitbox.center) > target.hitbox.radius:
			continue
		if gap_to(origin, target) <= radius:
			reached.append(index)
		return reached
	var nearest_puzzle := -1
	for index in targets.size():
		var target := targets[index]
		if target.kind == CombatTarget.Kind.CAGE or gap_to(origin, target) > radius:
			continue
		if not PUZZLE_KINDS.has(target.kind):
			reached.append(index)
		elif nearest_puzzle < 0 or gap_to(origin, target) < gap_to(origin, targets[nearest_puzzle]):
			nearest_puzzle = index
	if nearest_puzzle >= 0:
		reached.append(nearest_puzzle)
	return reached


## Der Abstand der Mitte des Pulses zum nächsten Punkt des Ziels; bei einem Käfig, in dem die Figur
## sitzt, zur Wand.
static func gap_to(origin: Vector2, target: CombatTarget) -> float:
	var hitbox := target.hitbox
	if target.kind == CombatTarget.Kind.CAGE:
		return absf(hitbox.radius - origin.distance_to(hitbox.center))
	return PulseWave.get_gap(origin, hitbox.center, hitbox.radius)


## Der Punkt auf dem Rand des Ziels, der der Figur am nächsten ist (bei einem Käfig: auf der Wand);
## steht sie genau in der Mitte, der rechte Rand.
static func rim_towards(origin: Vector2, hitbox: CircleHitbox) -> Vector2:
	var direction := origin - hitbox.center
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	return hitbox.center + direction.normalized() * hitbox.radius


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.PULSE
