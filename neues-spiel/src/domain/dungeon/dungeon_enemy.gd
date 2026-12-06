@abstract class_name DungeonEnemy
extends RefCounted
## Ein lebender Gegner im Dungeon-Lauf (`EnemyInstance` in EnemyController.ts in TheIdle): Position
## (die Mitte der Hitbox), Leben, Blickrichtung und sein Angriff. Je Archetyp eine Unterklasse
## (`MeleeDungeonEnemy`, `RangedDungeonEnemy`, `MageDungeonEnemy`, Regel 4), die Bewegung und
## Angriff aus den Bausteinen `EnemySteering`, `MeleeAttack`, `RangedAttack` und `MageLaser`
## zusammensetzt; der Lauf fragt nie nach der Art. Die Szene liest den Zustand und zeichnet ihn nur.
##
## Schaden und Tod (M11, `applyDamage`): Das Leben sinkt; bei 0 oder darunter "stirbt der Gegner
## gleich" (`pendingDeath`): Er ist kein Ziel mehr, nimmt keinen Schaden mehr und wird zu Beginn des
## nächsten Schritts entfernt (`EnemyHorde`). Zustand eines Laufs, nie im Spielstand.

## Eindeutige Nummer im Lauf (die Szene ordnet Gegner und Bild damit zu).
var id: int
## Die Mitte der Hitbox in Welt-Einheiten.
var position: Vector2
## Das aktuelle Leben; 0 oder weniger = stirbt gleich.
var hp: float
var facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT
## Hat er sich im letzten Schritt bewegt? (Ohne Bewegung zeigt Walk Bild 1.)
var is_moving: bool = false
## Was ihn zum Elite macht (Affixe, Größe, Aussehen); `null` bei einem normalen Gegner.
var elite: EliteInfo = null
## Der Faktor der Größe (Bild und Hitbox): bei einem Elite `size_scale`, bei einer Kopie des
## Affixes "Teilend" kleiner, sonst 1.
var size_scale: float = 1.0
## War er schon einmal ganz in der Welt? Ab dann wird er in ihr gehalten (M4).
var has_entered_world: bool = false
## Die Fähigkeit, deren Treffer ihn sterben ließ (`AbilityHit.source_ability_id`); leer, solange er
## lebt oder wenn die Quelle nicht zuordenbar ist.
var killed_by_ability_id: StringName = &""
## Der Schaden des letzten Treffers vor dem Abzug durch Affixe (Runenwort Gewitterzelle).
var last_hit_damage: float = 0.0
## Tötete ihn ein Blitz-Treffer? Der schockt ihn nicht mehr, gilt für Gewitterzelle aber als Schock.
var killed_by_lightning: bool = false
## Versengt (Feuerball-Talent): wie lange noch (ms), wie viel mehr Schaden er nimmt (Prozent) und
## sein Farbton so lange. 0 ms = nicht versengt.
var scorch_remaining_ms: float = 0.0
var scorch_damage_taken_percent: float = 0.0
var scorch_tint: Color = Color.WHITE
## Zunder (Feuerball-Talent): Stapel auf dem Versengen, Prozent je Stapel und wann der nächste
## dazukommen kann (ms).
var tinder_stacks: int = 0
var tinder_percent_per_stack: float = 0.0
var tinder_wait_ms: float = 0.0
## Aufprall (Feuerball-Talent): so lange nimmt er keinen weiteren (ms).
var impact_cooldown_ms: float = 0.0
## Die Zustände aus den Elementen (Brand, Kälte, Schock).
var conditions: EnemyConditions = EnemyConditions.new()
## Ascheschleier, Gegenwind und Brennpunkt (Feuerball-Talente).
var marks: EnemyTalentMarks = EnemyTalentMarks.new()

var _affix_runtimes: Array[AffixRuntime] = []

## Die Config dieses Gegners.
@abstract func get_def() -> EnemyDef

## Ein Schritt des Angriffs (das gedeckelte Delta in Millisekunden) gegen die Figur.
@abstract func attack(delta_ms: float, player_hitbox: CircleHitbox) -> EnemyAttackResult

## Das Bild (0-basiert, Position im laufenden Clip), das die Szene zeigt.
@abstract func get_frame_index() -> int

## Der Schritt ohne das Halten in der Welt: die neue Position (oder die alte, wenn er steht).
@abstract func _step(delta_ms: float, player_position: Vector2, hysteresis: float) -> Vector2


## Der Trefferkreis (`hitRadiusPx`).
func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(position, get_hitbox_radius())


## Nur der Radius des Trefferkreises, ohne ein neues Objekt (läuft je Frame für jeden Gegner).
func get_hitbox_radius() -> float:
	var sprite := get_def().get_sprite()
	return sprite.hitbox_radius_px * sprite.scale * get_size_scale()


## Der Faktor der Größe (Bild und Hitbox).
func get_size_scale() -> float:
	return size_scale


## Der Zustand der Affixe (Schild, Teleport-Takt).
func get_affix_runtimes() -> Array[AffixRuntime]:
	return _affix_runtimes


## Macht ihn zum Elite: Affixe samt ihrem Zustand und die Größe.
func make_elite(elite_info: EliteInfo) -> void:
	elite = elite_info
	size_scale = elite_info.size_scale
	_affix_runtimes = elite_info.create_runtimes(hp)


## Lässt die Affixe laufen (Schild füllt sich, Teleport-Takt), das gedeckelte Delta in
## Millisekunden. `world_origin`: linke obere Ecke des Spielbereichs (`PlayArea`).
func advance_affixes(
	delta_ms: float,
	player_position: Vector2,
	world_size: Vector2,
	rng: RandomNumberGenerator,
	world_origin: Vector2 = Vector2.ZERO
) -> void:
	for runtime in _affix_runtimes:
		runtime.advance(self, delta_ms, player_position, world_size, rng, world_origin)


## Versengt ihn (Feuerball-Talent Versengen): Ein neuer Treffer frischt die Zeit auf; es gilt der
## stärkere Zuschlag.
func scorch(talents: FireballTalents) -> void:
	if not talents.has_scorch():
		return
	if is_scorched():
		_add_tinder_stack(talents.tinder)
	else:
		scorch_damage_taken_percent = 0.0
		tinder_stacks = 0
		tinder_wait_ms = talents.tinder.interval_ms if talents.tinder != null else 0.0
	scorch_remaining_ms = maxf(scorch_remaining_ms, talents.scorch_duration_ms)
	scorch_damage_taken_percent = maxf(
		scorch_damage_taken_percent, talents.scorch_damage_taken_percent
	)
	scorch_tint = talents.scorch_tint


func is_scorched() -> bool:
	return scorch_remaining_ms > 0.0


## Der Faktor auf jeden Schaden, den er nimmt (versengt mehr, sonst 1).
func get_damage_taken_factor() -> float:
	if not is_scorched():
		return 1.0
	var percent := scorch_damage_taken_percent + tinder_stacks * tinder_percent_per_stack
	return 1.0 + percent / 100.0


## Lässt Zustände wie Versengen, Brand, Kälte und Schock ablaufen (das gedeckelte Delta in
## Millisekunden). Gibt den fälligen Brandschaden zurück (0 ohne Brand); anwenden muss ihn der
## Aufrufer.
func advance_conditions(delta_ms: float) -> float:
	scorch_remaining_ms = maxf(0.0, scorch_remaining_ms - delta_ms)
	tinder_wait_ms = maxf(0.0, tinder_wait_ms - delta_ms)
	impact_cooldown_ms = maxf(0.0, impact_cooldown_ms - delta_ms)
	marks.advance(delta_ms)
	return conditions.advance(delta_ms)


## Der Farbton seiner Zustände: eingefroren, brennend, geschockt, unterkühlt, dann versengt, sonst
## Weiß.
func get_condition_tint() -> Color:
	var tint := conditions.get_tint()
	if tint != Color.WHITE:
		return tint
	if is_scorched():
		return scorch_tint
	return Color.WHITE


## Stößt ihn um `push` weg (Feuerball-Talent Rückstoß) und hält ihn in der Welt (ohne
## `keep_inside` nicht: unendliche Karte); wer fest steht (`is_fixed`), bleibt stehen.
func push_by(push: Vector2, world_size: Vector2, keep_inside: bool = true) -> void:
	if push == Vector2.ZERO or is_fixed():
		return
	position += push
	if keep_inside:
		contain(world_size)


## Stirbt er gleich (0 Leben oder weniger)?
func is_dying() -> bool:
	return hp <= 0.0


## Schaden am Gegner aus der Fähigkeit `source_id` (leer = nicht zuordenbar). Stirbt er schon,
## kommt der Treffer nicht an (`DamageTaken.missed`, er zählt nicht). Sonst schlucken die Schilde
## seiner Affixe zuerst, der Rest zieht Leben ab; was über das Restleben geht, ist Overkill
## (`DamageTaken`, für das Damage-Meter). Der Treffer, der ihn sterben lässt, bestimmt die Quelle
## seines Kills (`killed_by_ability_id`).
func take_damage(amount: float, source_id: StringName = &"") -> DamageTaken:
	if is_dying():
		return DamageTaken.missed()
	last_hit_damage = amount
	var remaining := amount
	for runtime in _affix_runtimes:
		remaining = runtime.absorb_damage(remaining)
	var hp_before := hp
	hp -= remaining
	if is_dying():
		killed_by_ability_id = source_id
	return DamageTaken.create(
		amount - remaining, minf(remaining, hp_before), remaining - hp_before, is_dying()
	)


## Steht er beim Auseinanderschieben fest (der Magier während Vorwarnung und Strahl)?
func is_fixed() -> bool:
	return false


## Ein Schritt der Bewegung (`updateMovement`): Schritt der Art, in der Welt halten (ohne
## `keep_inside` nicht: unendliche Karte), Bewegung und Blickrichtung nachführen. Eingefroren oder
## festgehalten (Schwarzes Loch) steht er; von Kälte und Gegenwind gilt die stärkere Verlangsamung.
## Lockt ihn eine Mine (Lockrune), läuft er gerade auf sie zu, auch ein Fernkämpfer.
func move(
	delta_ms: float,
	player_position: Vector2,
	world_size: Vector2,
	hysteresis: float,
	keep_inside: bool = true
) -> void:
	if conditions.chill.is_frozen() or marks.is_held():
		is_moving = false
		return
	var previous_position := position
	var speed_factor := minf(marks.get_speed_factor(), conditions.chill.get_speed_factor())
	var next := _step(delta_ms, player_position, hysteresis)
	if marks.is_lured():
		next = EnemySteering.chase(
			position, marks.lure_target, get_def().move_speed_px, delta_ms / 1000.0
		)
		if position.distance_to(marks.lure_target) <= position.distance_to(next):
			next = marks.lure_target
	position = position.lerp(next, speed_factor)
	if keep_inside:
		contain(world_size)
	is_moving = previous_position.distance_to(position) > 0.001
	facing = _resolve_facing(player_position.x - position.x)


## Hält ihn in der Welt, sobald er einmal ganz drin war (M4); auch nach dem Auseinanderschieben.
func contain(world_size: Vector2) -> void:
	var radius := get_hitbox_radius()
	if EnemySteering.is_inside_world(position, radius, world_size):
		has_entered_world = true
	position = EnemySteering.contain(position, radius, world_size, has_entered_world)


## Zunder: ein Stapel mehr, wenn die Wartezeit um ist und noch Platz ist.
func _add_tinder_stack(tinder: TinderEffect) -> void:
	if tinder == null or tinder_wait_ms > 0.0 or tinder_stacks >= tinder.max_stacks:
		return
	tinder_stacks += 1
	tinder_percent_per_stack = tinder.percent_per_stack
	tinder_wait_ms = tinder.interval_ms


## Die Blickrichtung zur Figur mit der Totzone der Sprite-Config (M6).
func _resolve_facing(player_dx: float) -> PlayerMovement.Facing:
	return PlayerMovement.resolve_facing_toward_aim(
		player_dx, facing, get_def().get_sprite().facing_deadzone_px
	)


## Gemeinsamer Anfang von `create`: Nummer, Position, volles Leben.
func _init_common(enemy_id: int, spawn_position: Vector2, enemy_def: EnemyDef) -> void:
	id = enemy_id
	position = spawn_position
	hp = enemy_def.hp
