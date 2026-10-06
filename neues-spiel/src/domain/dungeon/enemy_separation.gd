class_name EnemySeparation
extends RefCounted
## Gegner dürfen sich nicht überlappen (`resolveEnemyCollisions` und `separatePair` in
## EnemyController.ts in TheIdle, Mechanik M5 in PLAN.md, Schalter
## `DungeonConfig.enemies_collide_with_each_other`): Nach der Bewegung wird jedes überlappende Paar
## auseinandergeschoben. Eine reine Funktion (Regel 5); der Zufall für zwei Gegner auf demselben
## Punkt kommt als Generator herein.
##
## Wie in der Referenz: alle Paare nacheinander (O(n²), bei 150 Gegnern rund 11 000 Prüfungen),
## jedes mit den schon verschobenen Positionen der vorigen; kein vollständiges Auflösen in einem
## Schritt, dichte Haufen gleichen sich über ein paar Frames aus. Ein Magier im Strahl ist fest
## (sonst drifte der ortsfeste Strahl optisch von ihm weg): Der andere nimmt die ganze Überlappung,
## zwei feste bleiben, wie sie sind. Die Listen sind gleich lang und nach Gegner geordnet; als
## gepackte Arrays, weil die Schleife jeden Frame für alle Gegner läuft.


## Die Positionen nach dem Auseinanderschieben (die Eingabe bleibt unverändert). `fixed_flags` ist
## je Gegner 1 (fest) oder 0. Der Generator wird nur für Paare auf demselben Punkt benutzt (ein
## Wurf: der Winkel der Richtung).
static func separate(
	positions: PackedVector2Array,
	radii: PackedFloat32Array,
	fixed_flags: PackedByteArray,
	rng: RandomNumberGenerator
) -> PackedVector2Array:
	var moved := positions.duplicate()
	var count := moved.size()
	for first in count:
		for second in range(first + 1, count):
			var offset := moved[second] - moved[first]
			var min_distance := radii[first] + radii[second]
			var distance_squared := offset.length_squared()
			if distance_squared >= min_distance * min_distance:
				continue
			var is_first_fixed := fixed_flags[first] == 1
			var is_second_fixed := fixed_flags[second] == 1
			if is_first_fixed and is_second_fixed:
				continue

			var distance := sqrt(distance_squared)
			var normal := _random_normal(rng) if distance == 0.0 else offset / distance
			var overlap := min_distance - distance
			if is_first_fixed:
				moved[second] += normal * overlap
			elif is_second_fixed:
				moved[first] -= normal * overlap
			else:
				moved[first] -= normal * (overlap / 2.0)
				moved[second] += normal * (overlap / 2.0)
	return moved


## Exakt gleiche Position (zwei Spawns am selben Punkt) hat keine sinnvolle Trennrichtung: eine
## zufällige statt einer Division durch 0.
static func _random_normal(rng: RandomNumberGenerator) -> Vector2:
	var angle := rng.randf() * TAU
	return Vector2(cos(angle), sin(angle))
