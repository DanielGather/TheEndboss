class_name LadderCell
extends RefCounted
## Eine Zelle der Balancing-Leiter (PRD Balancing-Leiter 10): wie eine Referenzfigur zu einem Inhalt
## (Dungeon-Stufe oder Boss-Stufe) passt. Nach `create` nie verändert.

## Name des Inhalts mit Stufe, z. B. "Krypta 2" oder "Warlock 3".
var content_name: String
## Die Zielstärke des Inhalts.
var target_power: float
## Stärke der Figur durch Zielstärke.
var ratio: float
## Die Bewertung wie im Dungeon.
var rating: RecommendedPower.Rating


static func create(
	name: String, player_power: float, target: float, config: RecommendedPowerConfig
) -> LadderCell:
	var cell := LadderCell.new()
	cell.content_name = name
	cell.target_power = target
	cell.ratio = player_power / target
	cell.rating = RecommendedPower.rate(player_power, target, config)
	return cell
