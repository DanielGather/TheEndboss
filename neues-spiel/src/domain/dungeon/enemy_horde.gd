class_name EnemyHorde
extends RefCounted
## Alle Gegner eines Dungeon-Laufs mit ihren Pfeilen und Leichen (`EnemyController` in
## EnemyController.ts in TheIdle, ohne die Darstellung): Spawnen, Ziele, Schaden und ein Schritt in
## der Reihenfolge der Referenz (`update`): erst die Gestorbenen ernten, dann alle bewegen, dann
## auseinanderschieben und in der Welt halten, dann alle angreifen lassen, dann die Pfeile, dann die
## Leichen. Wann und wo gespawnt wird, entscheidet der Lauf (`SpawnSchedule`); die Szene zeigt die
## Gegner nur (`DungeonEnemies`). Zustand eines Laufs, nie im Spielstand.

## Entscheidet je Treffer (Schlag, Strahl, Pfeil, Explosion), ob er die Figur erreicht. Im Spiel
## `null`: Dort entscheidet die Position der Figur. Die Balancing-Simulation setzt einen, der das
## Ausweichen würfelt (`DodgeHitFilter`); ein ausgewichener Strahl bringt keinen Geisterbrand.
var hit_filter: PlayerHitFilter = null
## Der Spielbereich (PRD_Dungeon2_Friedhof 3.1). Leer = die feste Arena aus `world_size` (beim
## ersten Schritt angelegt); die Welt setzt auf der unendlichen Karte einen mitlaufenden.
var play_area: PlayArea = null
## Scherbenregen des Frostwebers (`DungeonRuleEffects.attach_player`): Taut ein Gegner auf, treffen
## seine Scherben die anderen (als Treffer in `HordeStep.burn_hits`). `null` = ohne.
var shatter_rain: ShatterRainRule = null
## Faktor auf den Schaden unterkühlter Gegner an der Figur (Frostweber; 1 = unverändert).
var chilled_damage_factor: float = 1.0

var _enemies: Array[DungeonEnemy] = []
var _arrows: Array[EnemyArrow] = []
var _corpses: Array[EnemyCorpse] = []
var _explosions: Array[DeathExplosion] = []
var _slime: SlimeField = SlimeField.new()
var _next_id: int = 1


## Spawnt einen Gegner an `position` (Mitte der Hitbox). Mit `randomize_walk_start` beginnt sein
## Walk-Clip zu einer zufälligen Zeit (ein Wurf, M13), sonst bei Bild 1. Mit `elite` ist es ein
## Elite.
func spawn(
	enemy_def: EnemyDef, position: Vector2, rng: RandomNumberGenerator, elite: EliteInfo = null
) -> DungeonEnemy:
	var sprite := enemy_def.get_sprite()
	var walk_start_ms := 0.0
	if sprite.randomize_walk_start:
		var walk_ms := SpriteSheetMath.get_animation_duration_ms(
			sprite.walk.frames.size(), sprite.walk.fps
		)
		walk_start_ms = rng.randf() * walk_ms
	var enemy := enemy_def.spawn_enemy(_take_id(), position, walk_start_ms)
	if elite != null:
		enemy.make_elite(elite)
	_enemies.append(enemy)
	return enemy


## Wie viele Gegner leben (auch die, die gerade sterben, bis zum nächsten Schritt).
func get_alive_count() -> int:
	return _enemies.size()


## Wie viele Gegner leben, je Config-ID (die Summe ist `get_alive_count`).
func count_alive_by_id() -> Dictionary[String, int]:
	var alive: Dictionary[String, int] = {}
	for enemy in _enemies:
		var enemy_id := enemy.get_def().id
		alive[enemy_id] = alive.get(enemy_id, 0) + 1
	return alive


## Wie viele Gegner dieser Config-ID leben (`countAliveByDef`, für `max_alive` der Wellen).
func count_alive_of(enemy_id: String) -> int:
	var count := 0
	for enemy in _enemies:
		if enemy.get_def().id == enemy_id:
			count += 1
	return count


## Die Gegner, die noch Ziel sein können (nicht die, die gerade sterben); die ID ist die Nummer als
## Text, der Radius der der Hitbox, dazu ob er geschockt ist.
func get_targets() -> Array[TargetCandidate]:
	var targets: Array[TargetCandidate] = []
	for enemy in _enemies:
		var goblin := enemy as TreasureGoblinDungeonEnemy
		if enemy.is_dying() or (goblin != null and not goblin.is_targetable()):
			continue
		var candidate := TargetCandidate.create(
			str(enemy.id),
			enemy.position,
			enemy.get_hitbox_radius(),
			enemy.conditions.shock.is_shocked()
		)
		candidate.is_frozen = enemy.conditions.chill.is_frozen()
		candidate.hp = enemy.hp
		candidate.cold = enemy.conditions.chill.chill
		targets.append(candidate)
	return targets


## Schaden am Gegner mit dieser Nummer aus der Fähigkeit `source_id` (leer = nicht zuordenbar):
## was er angerichtet hat (`DamageTaken`); nicht angekommen, wenn es ihn nicht gibt oder er schon
## stirbt.
func apply_damage(enemy_id: int, amount: float, source_id: StringName = &"") -> DamageTaken:
	var enemy := get_enemy(enemy_id)
	if enemy == null:
		return DamageTaken.missed()
	return enemy.take_damage(amount, source_id)


## Der Gegner mit dieser Nummer, oder `null`, wenn er nicht (mehr) lebt.
func get_enemy(enemy_id: int) -> DungeonEnemy:
	for enemy in _enemies:
		if enemy.id == enemy_id:
			return enemy
	return null


func get_enemies() -> Array[DungeonEnemy]:
	return _enemies


func get_arrows() -> Array[EnemyArrow]:
	return _arrows


func get_corpses() -> Array[EnemyCorpse]:
	return _corpses


## Die Schleimklumpen und Giftpfützen der Spucker.
func get_slime_field() -> SlimeField:
	return _slime


## Die Explosionen, die gerade warnen oder blitzen.
func get_explosions() -> Array[DeathExplosion]:
	return _explosions


## Nimmt einen Pfeil auf (er bekommt eine Nummer).
func add_arrow(arrow: EnemyArrow) -> void:
	arrow.id = _take_id()
	_arrows.append(arrow)


## Ein Schritt aller Gegner (das gedeckelte Delta in Millisekunden) gegen den Kreis der Figur. Der
## fällige Brandschaden kommt als Treffer zurück (`HordeStep.burn_hits`), die Welt wendet ihn an.
func update(
	delta_ms: float, player_hitbox: CircleHitbox, config: DungeonConfig, rng: RandomNumberGenerator
) -> HordeStep:
	var area := get_play_area(config)
	var origin := area.get_origin()
	var keep_inside := not area.follows_player
	var escapes := _reap_left()
	var deaths := _reap_dead()
	var burn_hits: Array[AbilityHit] = []
	for enemy in _enemies:
		enemy.advance_affixes(delta_ms, player_hitbox.center, config.world_size, rng, origin)
		var burn_damage := enemy.advance_conditions(delta_ms)
		if burn_damage > 0.0:
			burn_hits.append(_create_burn_hit(enemy, burn_damage))
		if enemy.conditions.chill.take_thaw() and shatter_rain != null:
			burn_hits.append_array(ShatterRain.hits_around(enemy, get_targets(), shatter_rain))
	for enemy in _enemies:
		enemy.move(
			delta_ms,
			player_hitbox.center,
			config.world_size,
			config.keep_distance_hysteresis_px,
			keep_inside
		)
	if config.enemies_collide_with_each_other:
		_separate(config.world_size, rng, keep_inside)
	_recycle_stragglers(area, config, rng)
	var spills: Array[Vector2] = []
	for enemy in _enemies:
		var goblin := enemy as TreasureGoblinDungeonEnemy
		if goblin != null:
			for spill in goblin.take_spills():
				spills.append(goblin.position)

	var damage := 0.0
	var debuffs: Array[HealingReductionDef] = []
	var melee_attacker_ids: Array[String] = []
	for enemy in _enemies:
		# Eingefroren greift er nicht an; ein laufender Angriff pausiert.
		if enemy.conditions.chill.is_frozen():
			continue
		var attack_result := enemy.attack(delta_ms, player_hitbox)
		var damage_factor := enemy.marks.get_damage_factor(enemy.is_scorched())
		if enemy.conditions.chill.is_chilled():
			damage_factor *= chilled_damage_factor
		var attack_damage := PlayerHitFilter.apply(
			hit_filter, attack_result.mechanic, attack_result.damage * damage_factor
		)
		damage += attack_damage
		if attack_damage > 0.0 and attack_result.mechanic == CombatMechanic.Kind.ENEMY_MELEE:
			melee_attacker_ids.append(str(enemy.id))
		if attack_result.debuff != null and attack_damage > 0.0:
			debuffs.append(attack_result.debuff)
		if attack_result.arrow != null:
			attack_result.arrow.damage *= damage_factor
			add_arrow(attack_result.arrow)
		if attack_result.glob != null:
			attack_result.glob.damage *= damage_factor
			_slime.add_glob(attack_result.glob)
	damage += _advance_arrows(delta_ms, player_hitbox, config)
	damage += _slime.advance(delta_ms, player_hitbox, hit_filter)
	damage += _advance_explosions(delta_ms, player_hitbox)
	_advance_corpses(delta_ms)
	var step := HordeStep.create(damage, deaths)
	step.debuffs = debuffs
	step.burn_hits = burn_hits
	step.spills = spills
	step.escapes = escapes
	step.melee_attacker_ids = melee_attacker_ids
	return step


## Der Spielbereich; ohne gesetzten die feste Arena aus `world_size`.
func get_play_area(config: DungeonConfig) -> PlayArea:
	if play_area == null:
		play_area = PlayArea.fixed(config.world_size)
	return play_area


## Auf der unendlichen Karte: Wer weit hinter dem mitlaufenden Bereich zurückbleibt (die Figur ist
## schneller als die meisten Gegner), erscheint wieder an seinem Rand, mit Leben, Elite und Zustand.
## Der Schatz-Goblin flieht nach eigenen Regeln und bleibt, wo er ist.
func _recycle_stragglers(area: PlayArea, config: DungeonConfig, rng: RandomNumberGenerator) -> void:
	for enemy in _enemies:
		if enemy is TreasureGoblinDungeonEnemy or not area.is_straggler(enemy.position):
			continue
		var local := EdgeSpawn.pick(rng, config.world_size, config.spawn_margin_px)
		enemy.position = area.get_origin() + local


## Ein Takt des Brandes (Feuer) als Treffer der Fähigkeit, die ihn entzündet hat.
func _create_burn_hit(enemy: DungeonEnemy, damage: float) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), damage)
	hit.is_burn = true
	hit.has_element_factor = true
	hit.element = Element.Kind.FIRE
	hit.lifesteal_coefficient = enemy.conditions.burn.lifesteal_coefficient
	hit.source_ability_id = enemy.conditions.burn.source_ability_id
	hit.meter_source = enemy.conditions.burn.meter_source
	return hit


func _take_id() -> int:
	var taken_id := _next_id
	_next_id += 1
	return taken_id


## Entfernt die Gegner, die den Lauf ohne Tod verlassen haben (der entkommene Schatz-Goblin), und
## gibt ihre letzten Positionen zurück. Der Goblin ist der einzige Gegner mit diesen Sonderregeln
## (kein Ziel beim Entkommen, Abschied ohne Tod, Spritzer, keine Abstoßung); die Horde fragt ihn
## direkt, weil `DungeonEnemy` schon an der Grenze von 20 öffentlichen Funktionen steht.
func _reap_left() -> Array[Vector2]:
	var escapes: Array[Vector2] = []
	var staying: Array[DungeonEnemy] = []
	for enemy in _enemies:
		var goblin := enemy as TreasureGoblinDungeonEnemy
		if goblin != null and goblin.has_left():
			escapes.append(enemy.position)
		else:
			staying.append(enemy)
	_enemies = staying
	return escapes


## Entfernt die Gestorbenen und legt ihre Leichen ab; über `max_corpses` geht die älteste.
func _reap_dead() -> Array[EnemyDeath]:
	var deaths: Array[EnemyDeath] = []
	var living: Array[DungeonEnemy] = []
	var dying: Array[DungeonEnemy] = []
	for enemy in _enemies:
		if not enemy.is_dying():
			living.append(enemy)
			continue
		dying.append(enemy)
		var splits: Array[SplitSpawn] = []
		if enemy.elite != null:
			_explosions.append_array(enemy.elite.create_death_explosions(enemy.position))
			splits = enemy.elite.create_splits(
				enemy.position, enemy.get_def(), enemy.has_entered_world
			)
		var death := EnemyDeath.create(enemy.position, enemy.get_def(), splits, enemy.elite != null)
		death.enemy_id = str(enemy.id)
		death.source_ability_id = enemy.killed_by_ability_id
		death.was_shocked = enemy.conditions.shock.is_shocked() or enemy.killed_by_lightning
		death.was_frozen = enemy.conditions.chill.is_frozen()
		death.last_hit_damage = enemy.last_hit_damage
		deaths.append(death)
		var max_corpses := enemy.get_def().get_sprite().max_corpses
		while not _corpses.is_empty() and _corpses.size() >= max_corpses:
			_corpses.pop_front()
		if max_corpses > 0:
			_corpses.append(EnemyCorpse.create(_take_id(), enemy))
	_enemies = living
	_spread_burns(dying)
	return deaths


## Lauffeuer: Der Brand jedes Gestorbenen springt auf seine nächsten Nachbarn. Sein Schaden je
## Takt enthält die Feuer-Resistenz des Toten; am Nachbarn gilt dessen eigene.
func _spread_burns(dying: Array[DungeonEnemy]) -> void:
	for dead in dying:
		var burn := dead.conditions.burn
		if not burn.is_burning() or burn.spread_count <= 0:
			continue
		var near: Array[DungeonEnemy] = []
		for enemy in _enemies:
			var distance := enemy.position.distance_to(dead.position)
			if distance - enemy.get_hitbox_radius() <= burn.spread_radius_px:
				near.append(enemy)
		near.sort_custom(_is_nearer.bind(dead.position))
		for enemy: DungeonEnemy in near.slice(0, burn.spread_count):
			enemy.conditions.burn.catch_from(
				burn, _get_fire_factor(enemy) / _get_fire_factor(dead), dead.position
			)


## Der Elementfaktor eines Feuer-Treffers an diesem Gegner (Schwäche oder Resistenz).
func _get_fire_factor(enemy: DungeonEnemy) -> float:
	return ElementResistances.get_factor_of(enemy.get_def().resistances, Element.Kind.FIRE)


func _is_nearer(first: DungeonEnemy, second: DungeonEnemy, center: Vector2) -> bool:
	return first.position.distance_squared_to(center) < second.position.distance_squared_to(center)


## Auseinanderschieben (M5) und danach erneut in der Welt halten: Ein dichter Haufen an der Kante
## könnte einen Gegner sonst über den Rand schieben.
func _separate(world_size: Vector2, rng: RandomNumberGenerator, keep_inside: bool) -> void:
	var colliding: Array[DungeonEnemy] = []
	for enemy in _enemies:
		if not enemy is TreasureGoblinDungeonEnemy:
			colliding.append(enemy)
	var positions := PackedVector2Array()
	var radii := PackedFloat32Array()
	var fixed_flags := PackedByteArray()
	for enemy in colliding:
		positions.append(enemy.position)
		radii.append(enemy.get_hitbox_radius())
		fixed_flags.append(1 if enemy.is_fixed() else 0)
	var moved := EnemySeparation.separate(positions, radii, fixed_flags, rng)
	for index in colliding.size():
		colliding[index].position = moved[index]
		if keep_inside:
			colliding[index].contain(world_size)


func _advance_arrows(delta_ms: float, player_hitbox: CircleHitbox, config: DungeonConfig) -> float:
	var damage := 0.0
	var flying: Array[EnemyArrow] = []
	for arrow in _arrows:
		arrow.advance(delta_ms / 1000.0)
		if arrow.is_hitting(player_hitbox):
			damage += PlayerHitFilter.apply(
				hit_filter, CombatMechanic.Kind.ENEMY_ARROW, arrow.damage
			)
			continue
		if arrow.has_left_world(
			config.world_size, config.arrow_exit_margin_px, get_play_area(config).get_origin()
		):
			continue
		flying.append(arrow)
	_arrows = flying
	return damage


## Lässt die Explosionen laufen; gibt den Schaden an der Figur zurück.
func _advance_explosions(delta_ms: float, player_hitbox: CircleHitbox) -> float:
	var damage := 0.0
	var remaining: Array[DeathExplosion] = []
	for explosion in _explosions:
		damage += PlayerHitFilter.apply(
			hit_filter,
			CombatMechanic.Kind.DEATH_EXPLOSION,
			explosion.advance(delta_ms, player_hitbox)
		)
		if not explosion.is_finished():
			remaining.append(explosion)
	_explosions = remaining
	return damage


func _advance_corpses(delta_ms: float) -> void:
	var remaining: Array[EnemyCorpse] = []
	for corpse in _corpses:
		corpse.advance(delta_ms)
		if not corpse.is_finished():
			remaining.append(corpse)
	_corpses = remaining
