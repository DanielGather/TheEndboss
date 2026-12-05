class_name OverhealBarrierRule
extends PassiveRuleDef
## Kernregel Überfluss (Blutmagier, PRD Berufungen und Passivbaum 4.4): Heilung über das volle Leben
## hinaus füllt die Barriere, bis zu einer Barriere von diesem Anteil des maximalen Lebens, auch
## ohne eigenen Barriere-Wert (die eine Ausnahme von „Heilung füllt die Barriere nicht“ aus PRD 3).
## Das Aufladen nach der Wartezeit füllt weiter nur bis zum eigenen Barriere-Wert. Im Dungeon und im
## Boss-Kampf.

@export_group("Barriere")
## Bis zu so viel Prozent des maximalen Lebens füllt Überheilung die Barriere. Beispiel: 30.
@export var max_barrier_life_percent: float = 30.0


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("max_barrier_life_percent", max_barrier_life_percent)
