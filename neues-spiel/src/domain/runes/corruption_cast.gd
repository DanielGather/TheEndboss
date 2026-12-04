class_name CorruptionCast
extends RefCounted
## Was die zweischneidigen Zusatzboni je Wurf des Start-Zaubers tun (PRD Barriere/Schwarzglut/
## Verderben 6.4; ein Wurf: PRD Kettenblitz/Pulsschlag 4.3). Dungeon (`DungeonSpellcaster`) und
## Boss-Kampf (`PlayerSpellcaster`) rufen es, wenn die Cast-Animation den Wurf freigibt. Reine
## Funktionen (Regel 5): Zufall nur aus dem übergebenen RNG. `shape` darf `null` sein (kein Bonus).


## Aderlass: zieht die Kosten des Wurfs vom Leben ab (nie tödlich, die Barriere zahlt nicht; mit
## Geisterhaut zahlt die Barriere, `PlayerVitals.pay_cast_cost`). Gibt zurück, ob der Wurf kommt:
## false nur, wenn Geisterhaut die Kosten nicht zahlen kann; ohne Aderlass oder ohne Figur true.
static func pay_cost(shape: CorruptionShape, vitals: PlayerVitals) -> bool:
	if vitals == null or shape == null or shape.cast_life_cost_share <= 0.0:
		return true
	return vitals.pay_cast_cost(shape.cast_life_cost_share)


## Instabil: Wie oft der Wurf kommt – 0 (fällt aus), 1 oder 2 (doppelt). Ohne Instabil immer 1, und
## der Zufall wird nicht berührt.
static func roll_copies(shape: CorruptionShape, rng: RandomNumberGenerator) -> int:
	if shape == null or (shape.double_cast_chance <= 0.0 and shape.fizzle_chance <= 0.0):
		return 1
	var roll := rng.randf()
	if roll < shape.fizzle_chance:
		return 0
	if roll < shape.fizzle_chance + shape.double_cast_chance:
		return 2
	return 1


## Der Zielpunkt der Kopie `copy_index` (0 = der Wurf selbst): Die zweite Kopie zielt um
## `double_cast_angle_deg` um `origin` gedreht.
static func aim_of_copy(
	aim_point: Vector2, origin: Vector2, copy_index: int, shape: CorruptionShape
) -> Vector2:
	if copy_index == 0 or shape == null:
		return aim_point
	return (
		origin + (aim_point - origin).rotated(deg_to_rad(shape.double_cast_angle_deg * copy_index))
	)


## Glaskern: Faktor auf den Schaden an der Figur (`PlayerVitals.damage_taken_factor`); ohne 1.
static func get_damage_taken_factor(shape: CorruptionShape) -> float:
	return shape.damage_taken_factor if shape != null else 1.0
