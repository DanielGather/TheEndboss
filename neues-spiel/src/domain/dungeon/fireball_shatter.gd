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
	var base_angle := parent.velocity.angle()
	for shard_index in count:
		var shard := FireballFlight.launch(
			parent.position,
			base_angle + TAU * shard_index / count,
			spec.speed_px,
			DamageRoll.create(hit_damage * spec.damage_percent / 100.0, false)
		)
		shard.shard_generation = parent.shard_generation + 1
		shard.talents = parent.talents
		shard.max_range_px = spec.range_px
		shard.visual_scale = spec.visual_scale
		shard.lifesteal_coefficient = spec.lifesteal_coefficient
		shard.copy_struck_targets_from(parent)
		shards.append(shard)
	return shards
