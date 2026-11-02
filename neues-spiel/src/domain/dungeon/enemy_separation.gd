class_name EnemySeparation
extends RefCounted
## Gegner dürfen sich nicht überlappen (`resolveEnemyCollisions` und `separatePair` in
## EnemyController.ts in TheIdle, Mechanik M5 in PLAN.md, Schalter
## `DungeonConfig.enemies_collide_with_each_other`): Nach der Bewegung wird jedes überlappende Paar
## auseinandergeschoben. Eine reine Funktion (Regel 5); der Zufall für zwei Gegner auf demselben
## Punkt kommt als Generator herein.
##
## Ergebnis wie in der Referenz: alle Paare nacheinander, jedes mit den schon verschobenen
## Positionen der vorigen; kein vollständiges Auflösen in einem Schritt, dichte Haufen gleichen sich
## über ein paar Frames aus. Statt alle Paare zu prüfen (O(n²): bei 1000 Gegnern rund 500 000
## Prüfungen je Frame) schlägt ein Raster nur die Nachbarn vor, die sich überhaupt berühren können
## (Zellgröße = größter Durchmesser); die Paare kommen in derselben Reihenfolge und mit denselben
## aktuellen Positionen dran, das Ergebnis ist also dasselbe. Ein Magier im Strahl ist fest (sonst
## drifte der ortsfeste Strahl optisch von ihm weg): Der andere nimmt die ganze Überlappung, zwei
## feste bleiben, wie sie sind. Die Listen sind gleich lang und nach Gegner geordnet; als gepackte
## Arrays, weil die Schleife jeden Frame für alle Gegner läuft.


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
	if count < 2:
		return moved
	var cell_size := 2.0 * _find_largest(radii)
	if cell_size <= 0.0:
		return moved
	var grid := _build_grid(moved, cell_size)
	for first in count:
		var first_cell := _cell_of(moved[first], cell_size)
		var candidates := _find_candidates(grid, first_cell, first)
		var candidate_index := 0
		while candidate_index < candidates.size():
			var second := candidates[candidate_index]
			candidate_index += 1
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
			var previous_first := moved[first]
			var previous_second := moved[second]
			if is_first_fixed:
				moved[second] += normal * overlap
			elif is_second_fixed:
				moved[first] -= normal * overlap
			else:
				moved[first] -= normal * (overlap / 2.0)
				moved[second] += normal * (overlap / 2.0)
			_move_in_grid(grid, second, previous_second, moved[second], cell_size)
			_move_in_grid(grid, first, previous_first, moved[first], cell_size)
			# Wechselt der erste Gegner die Zelle, ändern sich seine Nachbarn: Die übrigen Kandidaten
			# kommen neu aus der neuen Nachbarschaft (nur die mit größerer Nummer als der zweite).
			var new_first_cell := _cell_of(moved[first], cell_size)
			if new_first_cell != first_cell:
				first_cell = new_first_cell
				candidates = _find_candidates(grid, first_cell, second)
				candidate_index = 0
	return moved


## Exakt gleiche Position (zwei Spawns am selben Punkt) hat keine sinnvolle Trennrichtung: eine
## zufällige statt einer Division durch 0.
static func _random_normal(rng: RandomNumberGenerator) -> Vector2:
	var angle := rng.randf() * TAU
	return Vector2(cos(angle), sin(angle))


static func _find_largest(radii: PackedFloat32Array) -> float:
	var largest := 0.0
	for radius in radii:
		largest = maxf(largest, radius)
	return largest


static func _cell_of(position: Vector2, cell_size: float) -> Vector2i:
	return Vector2i((position / cell_size).floor())


static func _build_grid(
	positions: PackedVector2Array, cell_size: float
) -> Dictionary[Vector2i, PackedInt32Array]:
	var grid: Dictionary[Vector2i, PackedInt32Array] = {}
	for index in positions.size():
		var cell := _cell_of(positions[index], cell_size)
		if not grid.has(cell):
			grid[cell] = PackedInt32Array()
		grid[cell].append(index)
	return grid


## Die Nummern aller Gegner in der Zelle und ihren acht Nachbarn, die größer sind als `after_index`,
## aufsteigend (die Reihenfolge der Referenz).
static func _find_candidates(
	grid: Dictionary[Vector2i, PackedInt32Array], center_cell: Vector2i, after_index: int
) -> PackedInt32Array:
	var candidates := PackedInt32Array()
	for step_x in range(-1, 2):
		for step_y in range(-1, 2):
			var members: PackedInt32Array = grid.get(
				center_cell + Vector2i(step_x, step_y), PackedInt32Array()
			)
			for member in members:
				if member > after_index:
					candidates.append(member)
	candidates.sort()
	return candidates


## Hält das Raster auf dem Stand der verschobenen Positionen.
static func _move_in_grid(
	grid: Dictionary[Vector2i, PackedInt32Array],
	index: int,
	from_position: Vector2,
	to_position: Vector2,
	cell_size: float
) -> void:
	var from_cell := _cell_of(from_position, cell_size)
	var to_cell := _cell_of(to_position, cell_size)
	if from_cell == to_cell:
		return
	var members := grid[from_cell]
	members.remove_at(members.find(index))
	grid[from_cell] = members
	if not grid.has(to_cell):
		grid[to_cell] = PackedInt32Array()
	grid[to_cell].append(index)
