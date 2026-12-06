class_name DamageMeterCardProgress
extends RefCounted
## Wie weit eine Karten-Fähigkeit im Lauf gekommen ist (PRD Damage-Meter A6: „Karten-Fähigkeiten
## zeigen zusätzlich ihre erreichte Stufe und ihre Wandlung“), gelesen aus den gewählten Karten
## (`DamageMeterTally.get_card_picks`): die höchste Stufe der Karte, die die Zeile freischaltet, und
## die Wandlung, die genau diese Karte umbaut. Reine Funktionen; ohne Karten (Boss-Kampf, Start-
## Zauber) Stufe 0 und keine Wandlung.


## Die erreichte Stufe der Karte, die `owner_id` freischaltet; 0 ohne so eine Karte.
static func get_level(picks: Array[DamageMeterCardPick], owner_id: StringName) -> int:
	var level := 0
	for pick in picks:
		if pick.granted_owner_id == owner_id:
			level = maxi(level, pick.level)
	return level


## Die gewählte Wandlung der Karte, die `owner_id` freischaltet; null ohne Wandlung.
static func get_transformation(
	picks: Array[DamageMeterCardPick], owner_id: StringName
) -> DamageMeterCardPick:
	var base_ids: Array[String] = []
	for pick in picks:
		if pick.granted_owner_id == owner_id and not base_ids.has(pick.option_id):
			base_ids.append(pick.option_id)
	for pick in picks:
		if pick.is_transformation() and base_ids.has(pick.transforms_option_id):
			return pick
	return null
