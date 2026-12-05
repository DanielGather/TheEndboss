class_name RuneMineStartSpell
extends InstantStartSpell
## Die Runenmine als Start-Zauber im Dungeon (PRD Zauber, Auslöser, Runenwörter 4.4): Im Takt der
## Basisklasse (Abklingzeit, Salve) legt die Figur eine Mine an ihre Position, solange es irgendwo
## Gegner gibt; ein Legen ist ein Wurf (Aderlass, Instabil, Zauberecho, „jeder n-te Wurf“). Die Mine
## wird nach `arm_ms` scharf und explodiert, sobald ein Gegner sie berührt; über `max_mines` hinaus
## zündet die älteste (`RuneMineField`). Schaden und Krit sind beim Legen gewürfelt; die
## Explosion trifft jeden Gegner, dessen Trefferkreis in ihren Umkreis ragt, mit vollem Schaden (ein
## Treffer je Gegner).
##
## Flächen-Runen wie beim Pulsschlag: Der Umkreis wächst mit Wirkungsbereich und Flächen-Zuschlägen,
## Verweilen lässt die Explosion als brennenden Boden liegen, Strudel zieht die Getroffenen zur
## Mitte, Pulsieren verkürzt das Legen; Meisterschaften „Flächen“ wirken auf die Explosion.
## Kettenzündung (`TrapShape`) zündet Minen im Umkreis mit Zuschlag. Zustand eines Laufs.

## Meisterschaften „Flächen“ (innere Hälfte, Gedränge); `null` = keine.
var specialization: AreaSpecializationRule = null

var _config: RuneMineConfig
var _field: RuneMineField = RuneMineField.new()
## Der liegende Boden der Rune Verweilen.
var _ground: EmberPuddleField = EmberPuddleField.new()
## Die Kettenzündung der zuletzt gelegten Mine (gilt für alle liegenden).
var _trap: TrapShape = TrapShape.new()
## Die Explosionen seit dem letzten Abholen (für die Anzeige).
var _explosions: Array[AreaPulse] = []


## `crit_shots_after_blink` aus den Schlüsselknoten (`AbilityEffectTally`, 0 = ohne Blinkfeuer).
static func create(config: RuneMineConfig, crit_shots_after_blink: int) -> RuneMineStartSpell:
	var spell := RuneMineStartSpell.new()
	spell._config = config
	spell._blink_crits = BlinkCritShots.create(crit_shots_after_blink)
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.RUNE_MINE


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_RUNE_MINE


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.rune_mine


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_rune_mine(stats, get_cooldown(), get_radius(stats))


## Der Umkreis der Explosion mit diesen Werten: der der Config mal Wirkungsbereich und
## Flächen-Zuschlägen.
func get_radius(stats: EffectiveAbilityStats) -> float:
	return _config.explosion_radius_px * stats.area_factor


## Legt im Takt, solange es Gegner gibt, gleich wie weit weg (das Ziel gibt nur die Blickrichtung
## der Cast-Animation). Abklingzeit und Salve wie bei jedem Start-Zauber.
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	return auto_cast.advance(delta_ms, origin, enemies, stats.with_range(INF), while_no_target)


## Legt eine Mine an `origin` (die Figur) mit einem Wurf aus Schaden und Krit. Gibt die Treffer der
## Minen zurück, die dadurch zünden (die älteste über der Höchstzahl); meist leer.
func strike(
	stats: EffectiveAbilityStats,
	origin: Vector2,
	_first_target_id: String,
	enemies: Array[TargetCandidate],
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var roll := FireballDamage.roll_fireball_damage(_take_roll_stats(stats), rng)
	var mine := RuneMine.create(origin, get_radius(stats), roll)
	mine.ability_stats = stats
	_trap = stats.trap_shape
	return _explode_all(_field.lay(mine, _config.max_mines, _trap), enemies)


## Ein Bild der Minen und des Bodens: Minen werden scharf und zünden bei Berührung (samt Kette),
## der Boden der Rune Verweilen brennt. Gibt Explosionen und Takte zurück, der Runenmine zugeordnet.
func advance_ground(delta_ms: float, enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var bodies: Array[CircleHitbox] = []
	for enemy in enemies:
		bodies.append(CircleHitbox.create(enemy.position, enemy.radius))
	var detonated := _field.advance(
		delta_ms, _config.arm_ms, 0.0, _config.trigger_radius_px, bodies, _trap
	)
	var hits := AbilityHit.attribute_all(_ground.advance(delta_ms, enemies), get_source_id())
	hits.append_array(_explode_all(detonated, enemies))
	return hits


func get_ground() -> Array[EmberPuddle]:
	return _ground.get_puddles()


## Die liegenden Minen, die älteste zuerst (für die Anzeige).
func get_mines() -> Array[RuneMine]:
	return _field.get_mines()


## Die Explosionen seit dem letzten Aufruf (Mitte, Umkreis, Treffer; für die Anzeige).
func take_explosions() -> Array[AreaPulse]:
	var explosions := _explosions
	_explosions = []
	return explosions


## Die Explosionen dieser Minen: je Gegner im Umkreis ein Treffer mit dem Schaden der Mine (samt
## Kettenzündung und Meisterschaften), Strudel zieht zur Mitte, Verweilen legt Boden.
func _explode_all(mines: Array[RuneMine], enemies: Array[TargetCandidate]) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for mine in mines:
		var stats := mine.ability_stats
		var damage := mine.get_damage(_trap)
		var reached: Array[TargetCandidate] = []
		for enemy in enemies:
			if PulseWave.get_gap(mine.position, enemy.position, enemy.radius) <= mine.radius_px:
				reached.append(enemy)
		var mine_hits: Array[AbilityHit] = []
		for enemy in reached:
			var gap := PulseWave.get_gap(mine.position, enemy.position, enemy.radius)
			var factor := 1.0
			if specialization != null:
				factor = specialization.get_factor(gap, mine.radius_px, reached.size())
			factor *= stats.rune_words.get_maelstrom_factor(gap, mine.radius_px)
			var hit := AbilityHit.create(enemy.id, damage * factor, mine.damage_roll.is_crit)
			var to_center := mine.position - enemy.position
			if not to_center.is_zero_approx():
				hit.push = to_center.normalized() * stats.area_shape.get_pull_distance(gap)
			mine_hits.append(hit)
		if stats.area_shape.ground != null:
			_ground.spawn_sized(
				mine.position,
				mine.radius_px,
				damage,
				stats.area_shape.ground,
				stats.element,
				stats.rune_words.ground_growth_percent_per_s
			)
		_explosions.append(AreaPulse.create(mine.position, mine.radius_px, mine_hits))
		hits.append_array(_attribute(mine_hits, stats))
	return hits
