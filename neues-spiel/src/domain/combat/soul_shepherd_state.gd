class_name SoulShepherdState
extends RefCounted
## Der Seelenhirte als Entscheidung (PRD Boss3_Seelenhirte, Abschnitte 2 bis 4 und 7): Leben,
## Phase, Bewegung, Knochenspeer, Grabfeld, Seelenbrand und Animation. Er ist der Koordinator; jede
## Mechanik steht in ihrer eigenen Klasse (`BossMover`, `ArcaneOrbAbility`, `GraveFieldAbility`,
## `Soulburn`, `SoulShepherdAnimation`), hier läuft nur ihre Reihenfolge. Die Szene
## (`SoulShepherdBoss`) zeigt ihn. Zustand eines Echtzeit-Laufs.
##
## Etappe 2: Die Phasen wechseln direkt bei 70 % und 40 % (die Seelenernte dazwischen kommt in
## Etappe 4). Der Schaden der Mechaniken wächst beim Kampfstart mit dem Leben der Figur, das Leben
## der Ziele mit ihrem Schaden (`EncounterScaling`); das Leben des Bosses bleibt fest.
##
## Etappe 3: Die Opferseele (`SacrificeSoulAbility`). Solange ein Portal offen ist oder eine Seele
## lebt, steht der Boss. Kommt sie an, heilt er sich und bekommt einen Stapel Seelenhunger:
## kürzere Abklingzeiten seiner Angriffe (nicht des Takts der Seele) und schnellere Speere.

var _gameplay: SoulShepherdGameplayConfig
var _visual: SoulShepherdVisualConfig
var _hp: float
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _mover: BossMoverState
## Die Speer-Configs mit dem skalierten Schaden, je Phase eine.
var _spear_configs: Array[WarlockArcaneOrbConfig] = []
var _spears: Array[ArcaneOrbAbility] = []
var _grave_field: GraveFieldAbility
var _souls: SacrificeSoulAbility
var _hunger_stacks: int = 0
var _soulburn: Soulburn
var _animation: SoulShepherdAnimation = SoulShepherdAnimation.new()


## Ein neuer Boss mit vollem Leben in Phase 1 auf dieser Position (Mitte des Körpers). `profile`
## ist die Figur beim Kampfstart; danach steht der Schaden der Mechaniken fest.
static func create(
	gameplay: SoulShepherdGameplayConfig,
	visual: SoulShepherdVisualConfig,
	start_position: Vector2,
	profile: PlayerCombatProfile
) -> SoulShepherdState:
	var boss := SoulShepherdState.new()
	boss._gameplay = gameplay
	boss._visual = visual
	boss._hp = gameplay.max_hp
	boss._mover = BossMoverState.create_at(start_position)
	for spear_config in gameplay.bone_spear:
		var scaled := spear_config.duplicate() as WarlockArcaneOrbConfig
		scaled.damage = boss._scale_damage(spear_config.damage, profile)
		boss._spear_configs.append(scaled)
		boss._spears.append(ArcaneOrbAbility.create(scaled))
	var grave_damage := boss._scale_damage(gameplay.grave_field.damage, profile)
	boss._grave_field = GraveFieldAbility.create(gameplay.grave_field, grave_damage)
	var soul_hp := boss._scale_target_hp(gameplay.sacrifice_soul.hp, profile)
	boss._souls = SacrificeSoulAbility.create(gameplay.sacrifice_soul, soul_hp)
	boss._soulburn = Soulburn.create(gameplay.scaling)
	return boss


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _gameplay.max_hp


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return _hp / _gameplay.max_hp


func is_defeated() -> bool:
	return _hp <= 0.0


func get_phase() -> BossPhase.Phase:
	return _phase


## Die Mitte des Körpers (der Anker im Bild).
func get_position() -> Vector2:
	return _mover.position


func get_velocity() -> Vector2:
	return _mover.velocity


## Der Kollisionskreis (Feuerball und Kontakt).
func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(_mover.position, _gameplay.hitbox_radius)


## Wo der Knochenspeer die Hand verlässt (mit dem Blick gespiegelt).
func _get_muzzle_position() -> Vector2:
	return _mover.position + _visual.get_muzzle_offset(_animation.facing_right)


## Der Knochenspeer je Phase (nur lesen; den Takt führt `advance`).
func get_spears() -> Array[ArcaneOrbAbility]:
	return _spears.duplicate()


## Das Grabfeld (nur lesen).
func get_grave_field() -> GraveFieldAbility:
	return _grave_field


## Die Opferseelen (nur lesen; Schaden an ihnen über `take_damage_on`).
func get_souls() -> SacrificeSoulAbility:
	return _souls


## Wie viele Stapel Seelenhunger der Boss hat.
func get_hunger_stacks() -> int:
	return _hunger_stacks


## Der Faktor des Seelenhungers auf die Abklingzeiten der Angriffe (1 ohne Stapel).
func get_cooldown_multiplier() -> float:
	return _gameplay.soul_hunger.get_cooldown_multiplier(_hunger_stacks)


## Alle Ziele des Feuerballs: der Boss (Nummer `boss_target_id`, solange er lebt) und die
## fliegenden Seelen.
func get_targets(boss_target_id: int) -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if not is_defeated():
		targets.append(CombatTarget.create(boss_target_id, get_hitbox(), CombatTarget.Kind.BOSS))
	targets.append_array(_souls.get_targets())
	return targets


## Schaden an einem Ziel: die Nummer des Bosses trifft ihn, jede andere eine Seele.
func take_damage_on(target_id: int, amount: float, boss_target_id: int) -> void:
	if target_id == boss_target_id:
		take_damage(amount)
		return
	_souls.damage_soul(target_id, amount)


## Heilt den Boss, höchstens bis zum vollen Leben. Ein besiegter Boss wird nicht geheilt.
func _heal(amount: float) -> void:
	if is_defeated():
		return
	_hp = minf(_gameplay.max_hp, _hp + amount)


## Seelenkälte und Seelenbrand (nur lesen).
func get_soulburn() -> Soulburn:
	return _soulburn


## Zustand und Blick des Körpers (nur lesen; `consume_restart` holt die Szene ab).
func get_animation() -> SoulShepherdAnimation:
	return _animation


## Der Faktor auf Regeneration und Lebensraub der Figur in diesem Augenblick.
func get_player_healing_multiplier() -> float:
	return _soulburn.get_healing_multiplier()


## Schaden am Boss: Das Leben sinkt höchstens bis 0, der Boss reagiert.
func take_damage(amount: float) -> void:
	_hp = maxf(0.0, _hp - amount)
	_animation.trigger_hurt(_visual.hurt_cooldown_ms)


## Ein Frame des Bosses. Reihenfolge: Opferseelen (ein neues Portal lässt den Boss sofort stehen),
## Bewegung, Phase, Uhr der Animation, Angriffe (sie starten auf der Position nach der Bewegung),
## Seelenbrand, zuletzt der Blick. Gibt den Schaden an der Figur zurück; ihn wendet der Aufrufer
## an.
func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	var arrivals := _souls.advance(delta_ms, _mover.position, arena_size, _phase, rng)
	for arrival in arrivals:
		_feed_on_soul()
	_move(delta_ms, player, arena_size, rng)
	_advance_phase()
	_animation.advance(
		delta_ms,
		SoulShepherdAnimation.is_moving(_mover.velocity, _visual.stationary_speed_threshold),
		_visual.get_throw_duration_ms(),
		_visual.get_hurt_duration_ms()
	)
	var damage := _advance_spears(delta_ms, player, arena_size)
	damage += _grave_field.advance(delta_ms, player, _phase, get_cooldown_multiplier())
	_soulburn.tick(delta_ms)
	if damage > 0.0:
		_soulburn.register_hit()
	_animation.resolve_facing(
		_mover.position, player.center, _mover.velocity.x, _visual.stationary_speed_threshold
	)
	return damage


## Alle Speere fliegen; werfen darf nur der der aktuellen Phase. Der Wurf lässt den Boss werfen.
func _advance_spears(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var damage := 0.0
	for index in _spears.size():
		var tick := _spears[index].advance(
			delta_ms,
			_get_muzzle_position(),
			player,
			arena_size,
			get_cooldown_multiplier(),
			_visual.get_throw_release_delay_ms(),
			true,
			_spear_configs[index].is_available_in(_phase, false)
		)
		if tick.did_cast:
			_animation.trigger_throw()
		damage += tick.damage_to_player
	return damage


## Die Bewegung: Solange ein Portal offen ist oder eine Seele lebt, steht der Boss („er ruft sie“).
func _move(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
	if _gameplay.stops_while_soul_alive and _souls.has_soul():
		_mover = BossMoverState.create_at(_mover.position)
		return
	_mover = BossMover.tick(
		_mover,
		delta_ms,
		arena_size,
		_gameplay.hitbox_radius,
		player,
		_gameplay.movement,
		1.0,
		false,
		rng
	)


## Eine Seele ist angekommen: Der Boss heilt `heal_percent_of_max_hp` und bekommt einen Stapel
## Seelenhunger (höchstens `max_stacks`); seine Speere werden schneller.
func _feed_on_soul() -> void:
	_heal(_gameplay.sacrifice_soul.heal_percent_of_max_hp / 100.0 * _gameplay.max_hp)
	var hunger := _gameplay.soul_hunger
	if not hunger.enabled or _hunger_stacks >= hunger.max_stacks:
		return
	_hunger_stacks += 1
	var speed_multiplier := hunger.get_spear_speed_multiplier(_hunger_stacks)
	for index in _spear_configs.size():
		_spear_configs[index].speed_px_per_sec = (
			_gameplay.bone_spear[index].speed_px_per_sec * speed_multiplier
		)


## Wechselt die Phase, wenn das Leben ihre Schwelle erreicht (einseitig). Der Speer der neuen Phase
## beginnt mit seiner vollen Abklingzeit.
func _advance_phase() -> void:
	var phase_before := _phase
	_phase = BossPhase.advance(_phase, get_hp_fraction(), _gameplay.get_phase_thresholds())
	if _phase == phase_before:
		return
	var index := _phase - 1
	if index < _spears.size():
		_spears[index] = ArcaneOrbAbility.create(_spear_configs[index])


## Das Leben eines Ziels mit der Ausrüstung der Figur (aus: der Grundwert).
func _scale_target_hp(base_hp: float, profile: PlayerCombatProfile) -> float:
	if not _gameplay.scaling.enabled:
		return base_hp
	return EncounterScaling.scale_target_hp(
		base_hp, profile, _gameplay.scaling.target_hp_scaling_share
	)


## Der Schaden einer Mechanik mit der Ausrüstung der Figur (aus: der Grundwert).
func _scale_damage(base_damage: float, profile: PlayerCombatProfile) -> float:
	if not _gameplay.scaling.enabled:
		return base_damage
	return EncounterScaling.scale_damage(
		base_damage, profile, _gameplay.scaling.damage_scaling_share
	)
