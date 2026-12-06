class_name RuneMineArenaSpell
extends InstantArenaSpell
## Die Runenmine als Start-Zauber im Boss-Kampf (PRD Zauber, Auslöser, Runenwörter 4.4): `fire`
## wirft eine Mine zum Mauszeiger, höchstens `base_range_px` weit von der Mitte der Figur (sitzt sie
## im Käfig des Bosses, bleibt die Mine darin). Sie wird nach `arm_ms` scharf und explodiert, wenn
## Boss, Diener oder eine Käfigwand sie berühren, sonst von selbst nach `arena_fuse_ms`; über
## `max_mines` hinaus zündet die älteste (`RuneMineField`). Schaden und Krit sind beim Werfen
## gewürfelt.
##
## Getroffen wird wie vom Pulsschlag (`PulseArenaSpell.find_reached`): jedes Ziel, dessen Kreis in
## den Umkreis ragt; liegt die Mine im Käfig, nur die Wand; von Siegeln und Kristallen nur das
## nächste. Für Boss-Mechaniken, die Treffer zählen (Spiegelschild, Laternen, Siegel, Kristalle),
## zählt je Bild nur der erste Einschlag (auch wenn eine Kettenzündung mehrere Minen zündet); die
## übrigen sind Effekt-Treffer (`SpellImpact.is_repeat`) mit vollem Schaden und Lebensraub, und nur
## der gezählte gibt einen Stapel der Seelenernte. Flächen-Runen wie beim Pulsschlag (Umkreis,
## Verweilen; Strudel zählt die Ziele um den Zug näher), Kettenzündung aus dem `BossFireballBoost`.
## Minen verlassen die Arena nie (kein Fehlschuss). Zustand eines Kampfs.

## Ziele, deren Berührung eine scharfe Mine zündet. Die Käfigwand zählt dazu (Etappe 5): Eine Mine
## im Käfig liegt immer an ihm und zündet, sobald sie scharf ist, statt ihre Zündschnur abzuwarten.
const TRIGGER_KINDS: Array[CombatTarget.Kind] = [
	CombatTarget.Kind.BOSS, CombatTarget.Kind.ADD, CombatTarget.Kind.CAGE
]

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null

var _config: RuneMineConfig
var _field: RuneMineField = RuneMineField.new()
## Der liegende Boden der Rune Verweilen.
var _ground: EmberPuddleField = EmberPuddleField.new()
## Mitte und Umkreis der Explosionen seit dem letzten Abholen (für die Anzeige).
var _explosions: Array[AreaPulse] = []


## `boost` aus den Runen und Schlüsselknoten, mit dem Element der Runenmine als Grundlage.
static func create(config: RuneMineConfig, boost: BossFireballBoost) -> RuneMineArenaSpell:
	var spell := RuneMineArenaSpell.new()
	spell._config = config
	spell._use_boost(boost)
	spell._ground.meter_source = DamageMeterSource.create(
		DamageMeterSource.OWNER_RUNE_MINE, DamageMeterSource.PART_GROUND
	)
	return spell


## Der Takt des Werfens in Sekunden, vor der Verringerung.
func get_base_cooldown_s() -> float:
	return _config.base_cooldown_ms / 1000.0


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.RUNE_MINE


## Die Mine fliegt von der Mitte der Figur.
func get_origin(_muzzle: Vector2, body_center: Vector2) -> Vector2:
	return body_center


## Der Umkreis der Explosion mit Wirkungsbereich und Flächen-Zuschlägen.
func get_radius() -> float:
	return _config.explosion_radius_px * _boost.area_factor


## Wirft eine Mine von `origin` zum Zielpunkt (höchstens `base_range_px` weit, im Käfig bleibt sie
## darin). Gibt die Einschläge der Minen zurück, die dadurch zünden (die älteste über der
## Höchstzahl); meist leer.
func strike(
	origin: Vector2,
	aim_point: Vector2,
	targets: Array[CombatTarget],
	stats: SpellCombatStats,
	rng: RandomNumberGenerator
) -> Array[SpellImpact]:
	var landing := origin + (aim_point - origin).limit_length(_config.base_range_px)
	landing = _keep_in_cage(origin, landing, targets)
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
	var mine := RuneMine.create(landing, get_radius() * stats.area_scale, roll)
	return _explode_all(_field.lay(mine, _config.max_mines, _boost.trap_shape), targets)


## Ein Frame der Minen: Sie werden scharf, zünden bei Berührung durch Boss oder Diener oder nach
## ihrer Zündschnur (samt Kette). Gibt die Einschläge zurück (`target_index` zeigt in `targets`).
func tend(delta_ms: float, targets: Array[CombatTarget]) -> Array[SpellImpact]:
	var bodies: Array[CircleHitbox] = []
	for target in targets:
		if TRIGGER_KINDS.has(target.kind):
			bodies.append(target.hitbox)
	var detonated := _field.advance(
		delta_ms,
		_config.arm_ms,
		_config.arena_fuse_ms,
		_config.trigger_radius_px,
		bodies,
		_boost.trap_shape
	)
	return _explode_all(detonated, targets)


func advance_ground(
	delta_ms: float, targets: Array[CombatTarget]
) -> Array[BossConditions.BurnTick]:
	return PulseArenaSpell.tick_ground(_ground, delta_ms, targets)


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Die liegenden Minen, die älteste zuerst (für die Anzeige).
func get_mines() -> Array[RuneMine]:
	return _field.get_mines()


## Die Explosionen seit dem letzten Aufruf (für die Anzeige; ihre Treffer bleiben leer).
func take_explosions() -> Array[AreaPulse]:
	var explosions := _explosions
	_explosions = []
	return explosions


## Die Einschläge dieser Minen: je Ziel im Umkreis einer mit dem Schaden der Mine (Kettenzündung,
## Meisterschaften; Strudel zählt das Ziel näher). Nur der erste ist ein Treffer, nur er gibt einen
## Stapel der Seelenernte. Verweilen legt Boden (nicht im Käfig).
func _explode_all(mines: Array[RuneMine], targets: Array[CombatTarget]) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	var shape := _boost.area_shape
	for mine in mines:
		var damage := mine.get_damage(_boost.trap_shape)
		var reached := PulseArenaSpell.find_reached(mine.position, targets, mine.radius_px)
		for index in reached:
			var gap := PulseArenaSpell.gap_to(mine.position, targets[index])
			gap -= shape.get_pull_distance(gap)
			var factor := 1.0
			if specialization != null:
				factor = specialization.get_factor(gap, mine.radius_px, reached.size())
			factor *= _boost.rune_words.get_maelstrom_factor(gap, mine.radius_px)
			var impact := SpellImpact.create(
				index,
				PulseArenaSpell.rim_towards(mine.position, targets[index].hitbox),
				DamageRoll.create(damage * factor, mine.damage_roll.is_crit)
			)
			impact.is_repeat = not impacts.is_empty()
			impact.damage_roll.meter_source = DamageMeterSource.create(
				DamageMeterSource.OWNER_RUNE_MINE, DamageMeterSource.PART_DIRECT
			)
			impacts.append(impact)
		var is_caged := (
			not reached.is_empty() and targets[reached[0]].kind == CombatTarget.Kind.CAGE
		)
		if shape.ground != null and not is_caged:
			_ground.spawn_sized(
				mine.position,
				mine.radius_px,
				damage,
				shape.ground,
				_boost.element,
				_boost.rune_words.ground_growth_percent_per_s
			)
		_explosions.append(AreaPulse.create(mine.position, mine.radius_px, [] as Array[AbilityHit]))
	_harvest(mini(1, impacts.size()))
	return impacts


## Sitzt die Figur bei `origin` in einem Käfig, bleibt der Landepunkt in ihm (die Mine trifft dann
## nur die Wand).
static func _keep_in_cage(
	origin: Vector2, landing: Vector2, targets: Array[CombatTarget]
) -> Vector2:
	for target in targets:
		if target.kind != CombatTarget.Kind.CAGE:
			continue
		var cage := target.hitbox
		if origin.distance_to(cage.center) > cage.radius:
			continue
		# Knapp innerhalb der Wand, damit die Mine sicher im Käfig liegt (Rundung).
		return cage.center + (landing - cage.center).limit_length(maxf(cage.radius - 1.0, 0.0))
	return landing
