class_name FrostLanceForms
extends RefCounted
## Die Formen der Frostlanze als reine Rechnung (PRD Talentbäume der Zauber 7.1): die Geschosse des
## Eisspeer-Fächers und die Fläche einer Eiswand bzw. eines Eisrings des Gletschers (Kreis-
## Mathematik, Regel 10).


## Eisspeer-Fächer: so viele Lanzen je Geschoss (Sternfächer: die größere Zahl).
static func get_fan_count(talents: FrostLanceTalents) -> int:
	return maxi(1, talents.fan_count)


## Eisspeer-Fächer: Statt jedes Geschosses `plans` fliegen `get_fan_count` Lanzen in dieselbe
## Richtung, nacheinander (`fan_delay_ms`), je mit dem Anteil am Schaden; höchstens
## `fan_max_lances` je Wurf. Ohne Fächer die Pläne unverändert.
static func fan_plans(
	plans: Array[AbilityProjectilePlan], talents: FrostLanceTalents
) -> Array[AbilityProjectilePlan]:
	if talents.form != FrostLanceTalents.Form.FAN:
		return plans
	var share := talents.fan_damage_percent / 100.0
	var fan: Array[AbilityProjectilePlan] = []
	for plan in plans:
		for index in get_fan_count(talents):
			if fan.size() >= talents.fan_max_lances:
				return fan
			fan.append(
				AbilityProjectilePlan.create(
					plan.angle_offset_deg,
					plan.damage_multiplier * share,
					plan.delay_ms + index * talents.fan_delay_ms,
					plan.is_ring
				)
			)
	return fan


## Berührt ein Gegner (Mitte `position`, Radius `radius`) die Eiswand mit der Mitte `center`, quer
## zu `flight_direction`, mit Länge und Breite der Talente? Mit Eiskerker: berührt er den Eisring
## oder steht in ihm?
static func touches_wall(
	center: Vector2,
	flight_direction: Vector2,
	talents: FrostLanceTalents,
	position: Vector2,
	radius: float
) -> bool:
	if talents.ring_radius_px > 0.0:
		return center.distance_to(position) <= talents.ring_radius_px + radius
	var along_wall := flight_direction.orthogonal().normalized()
	var half_length := talents.wall_length_px / 2.0
	var offset := position - center
	var along := clampf(offset.dot(along_wall), -half_length, half_length)
	var nearest := center + along_wall * along
	return nearest.distance_to(position) <= talents.wall_width_px / 2.0 + radius
