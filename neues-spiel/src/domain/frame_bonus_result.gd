class_name FrameBonusResult
extends RefCounted
## Ergebnis von `FrameBonusCalc.compute`: welchen Faktor jedes Item von seinem Rahmen bekommt und
## wie voll jeder Rahmen ist. Wird nie gespeichert, sondern aus dem aktiven Raster berechnet.

## Faktor aus Platzierungs- und Vollständigkeitsbonus je Item-Instanz (1.10 = +10 %). Nur Items im
## Rahmen stehen drin; `get_item_multiplier` gibt allen anderen 1.0.
var item_multiplier: Dictionary[String, float] = {}
## Instanz-ID des Rahmens, in dem das Item liegt (Item-Instanz -> Rahmen-Instanz).
var frame_of_item: Dictionary[String, String] = {}
## Füllstand je Rahmen (Rahmen-Instanz -> `FrameStatus`).
var frame_statuses: Dictionary[String, FrameStatus] = {}


## Der Faktor dieser Instanz: 1.0 = kein Rahmenbonus.
func get_item_multiplier(instance_id: String) -> float:
	return item_multiplier.get(instance_id, 1.0)
