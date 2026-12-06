class_name DamageTaken
extends RefCounted
## Was ein Treffer am Gegner im Dungeon angerichtet hat (`DungeonEnemy.take_damage`, PRD
## Damage-Meter A2): Ist er angekommen (ein schon sterbender oder nicht treffbarer Gegner nimmt
## nichts), wie viel davon ein Schild eines Elite-Affixes geschluckt hat, wie viel Leben er
## abgezogen hat (höchstens das Restleben), der Rest über das Leben hinaus (Overkill) und ob er
## tödlich war.
## Effektiv (E4, E12) sind abgezogenes Leben und geschluckter Schild. Nach `create` nie verändert.

## Ist der Treffer angekommen? `false`: Der Gegner starb schon oder war nicht treffbar.
var landed: bool = false
## Vom Schild eines Elite-Affixes geschluckt (zählt als effektiv, E12).
var shield_absorbed: float = 0.0
## Abgezogenes Leben, höchstens das Restleben vor dem Treffer.
var life_lost: float = 0.0
## Schaden über das Restleben hinaus.
var overkill: float = 0.0
## Hat der Treffer ihn sterben lassen?
var killed: bool = false


## Ein Treffer, der nicht angekommen ist (nichts geschluckt, nichts abgezogen).
static func missed() -> DamageTaken:
	return DamageTaken.new()


## Ein angekommener Treffer; negative Werte gelten als 0.
static func create(absorbed: float, lost: float, over: float, was_kill: bool) -> DamageTaken:
	var taken := DamageTaken.new()
	taken.landed = true
	taken.shield_absorbed = maxf(absorbed, 0.0)
	taken.life_lost = maxf(lost, 0.0)
	taken.overkill = maxf(over, 0.0)
	taken.killed = was_kill
	return taken


## Der effektive Schaden: abgezogenes Leben plus geschluckter Schild.
func get_effective() -> float:
	return life_lost + shield_absorbed
