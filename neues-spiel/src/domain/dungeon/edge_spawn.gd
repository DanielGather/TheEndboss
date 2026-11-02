class_name EdgeSpawn
extends RefCounted
## Wo ein neuer Gegner erscheint (`randomEdgeSpawnPosition` in DungeonWorld.ts in TheIdle): auf
## einer zufälligen Seite (oben, unten, links, rechts) an einem zufälligen Punkt entlang der Kante,
## `spawn_margin_px` außerhalb der Welt; der Gegner läuft dann hinein (`EnemySteering`). Reine
## Funktionen (Regel 5): `pick` würfelt zwei Zahlen (Seite, Ort entlang der Kante), der Kern
## `place_from_rolls` bekommt sie (Muster PATTERNS 35).


## Ein Spawnpunkt mit zwei Würfen aus `rng`: erst die Seite, dann der Ort.
static func pick(rng: RandomNumberGenerator, world_size: Vector2, margin: float) -> Vector2:
	var side_roll := rng.randf()
	var along_roll := rng.randf()
	return place_from_rolls(side_roll, along_roll, world_size, margin)


## Die Positionen eines Packs des Directors: `count` Gegner um einen Punkt am Rand der Seite `side`
## (Ort = `along_roll` mal Länge der Kante, `margin` außerhalb der Welt), jeder um bis zu
## `spread_px` gestreut (zwei Würfe je Gegner). Die Streuung folgt der Kante nicht: Sie kann einen
## Gegner leicht in die Welt oder weiter hinaus setzen, er läuft ohnehin hinein.
static func pick_pack(
	side: DirectorConfig.Side,
	along_roll: float,
	count: int,
	world_size: Vector2,
	margin: float,
	spread_px: float,
	rng: RandomNumberGenerator
) -> PackedVector2Array:
	var anchor := place_on_side(side, along_roll, world_size, margin)
	var positions := PackedVector2Array()
	for _member in count:
		var offset := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * spread_px
		positions.append(anchor + offset)
	return positions


## Der Punkt auf der Kante einer Seite: Ort = Wurf mal Länge der Kante.
static func place_on_side(
	side: DirectorConfig.Side, along_roll: float, world_size: Vector2, margin: float
) -> Vector2:
	match side:
		DirectorConfig.Side.TOP:
			return Vector2(along_roll * world_size.x, -margin)
		DirectorConfig.Side.BOTTOM:
			return Vector2(along_roll * world_size.x, world_size.y + margin)
		DirectorConfig.Side.LEFT:
			return Vector2(-margin, along_roll * world_size.y)
	return Vector2(world_size.x + margin, along_roll * world_size.y)


## Der Kern: Seite = Viertel des Wurfs (0 oben, 1 unten, 2 links, 3 rechts; ein Wurf von genau
## 1,0 ist die letzte Seite), Ort = Wurf mal Länge der Kante.
static func place_from_rolls(
	side_roll: float, along_roll: float, world_size: Vector2, margin: float
) -> Vector2:
	# Ein Wurf von 1,0 ergibt 4 und fällt wie 3 auf die rechte Seite.
	match floori(side_roll * 4.0):
		0:
			return Vector2(along_roll * world_size.x, -margin)
		1:
			return Vector2(along_roll * world_size.x, world_size.y + margin)
		2:
			return Vector2(-margin, along_roll * world_size.y)
	return Vector2(world_size.x + margin, along_roll * world_size.y)
