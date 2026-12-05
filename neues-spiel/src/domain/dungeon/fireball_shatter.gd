class_name FireballShatter
extends RefCounted
## Der Zerfall eines Feuerballs in Splitter (Feuerball-Talent "Splitterglut", PRD
## Feuerball-Talentbaum 5, neu): An der Stelle des Treffers fliegen die Splitter gleichmäßig im
## Kreis auseinander, der erste in Flugrichtung. Jeder Splitter ist ein kleiner Feuerball mit einem
## Anteil des Schadens, eigener Reichweite und Lebensraub-Koeffizient; den Gegner, an dem sein
## Feuerball zerfallen ist, trifft er nicht. Kein Zufall: dieselbe Lage gibt dieselben Splitter.


## Die Splitter von `parent`, der mit `hit_damage` getroffen hat (`get_shatter_count` sagt, wie
## viele).
static func split(parent: FireballFlight, hit_damage: float) -> Array[FireballFlight]:
	var shards: Array[FireballFlight] = []
	var count := parent.get_shatter_count()
	if count <= 0:
		return shards
	var spec := parent.talents.shatter
	var damage_percent := spec.damage_percent
	if parent.talents.seeking_shards != null:
		damage_percent = parent.talents.seeking_shards.damage_percent
	var base_angle := parent.velocity.angle()
	for shard_index in count:
		var shard := FireballFlight.launch(
			parent.position,
			base_angle + TAU * shard_index / count,
			spec.speed_px,
			DamageRoll.create(hit_damage * damage_percent / 100.0, false)
		)
		shard.shard_generation = parent.shard_generation + 1
		shard.talents = parent.talents
		shard.element = parent.element
		shard.status_power_bonus = parent.status_power_bonus
		shard.corruption = parent.corruption
		shard.max_range_px = spec.range_px
		shard.visual_scale = spec.visual_scale
		shard.lifesteal_coefficient = spec.lifesteal_coefficient
		shard.copy_struck_targets_from(parent)
		shards.append(shard)
	return shards


## Suchsplitter: dreht einen Splitter in dieser Zeit ein Stück auf sein Ziel zu. Er behält sein
## Ziel, bis er es trifft oder es stirbt.
static func seek(shard: FireballFlight, enemies: Array[TargetCandidate], delta_ms: float) -> void:
	if not shard.is_shard() or shard.talents == null or shard.talents.seeking_shards == null:
		return
	var effect := shard.talents.seeking_shards
	var target := _find_seek_target(shard, enemies, effect)
	shard.seek_target_id = target.id if target != null else ""
	if target == null or target.position == shard.position:
		return
	var max_turn := deg_to_rad(effect.turn_deg_per_s) * delta_ms / 1000.0
	var wanted := shard.velocity.angle_to(target.position - shard.position)
	shard.velocity = shard.velocity.rotated(clampf(wanted, -max_turn, max_turn))


## Das bisherige Ziel, sonst der nächste Gegner in Sicht, den der Splitter noch nicht getroffen hat.
static func _find_seek_target(
	shard: FireballFlight, enemies: Array[TargetCandidate], effect: SeekingShardsEffect
) -> TargetCandidate:
	var nearest := effect.radius_px
	var target: TargetCandidate = null
	for enemy in enemies:
		if shard.has_struck(enemy.id):
			continue
		if enemy.id == shard.seek_target_id:
			return enemy
		var distance := shard.position.distance_to(enemy.position) - enemy.radius
		if distance <= nearest:
			nearest = distance
			target = enemy
	return target
