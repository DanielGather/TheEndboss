class_name FrameBonusResult
extends RefCounted
## Ergebnis von `FrameBonusCalc.compute`: welchen Bonus jedes Item auf welche Werte von Rahmen
## bekommt, wie voll jeder Rahmen ist und ob das Raster voll umrahmt ist (PRD_Rahmen_Umrandung 3.3).
## Wird nie gespeichert, sondern aus dem aktiven Raster berechnet.

## Bonus je Wert und Item-Instanz (0,25 = +25 %), aus Typ, voller Fläche und vollem Raster
## zusammengezählt. Nur Items mit Bonus stehen drin.
var item_bonuses: Dictionary[String, StatBlock] = {}
## Instanz-ID des Rahmens, in dem das Item liegt (Item-Instanz -> Rahmen-Instanz).
var frame_of_item: Dictionary[String, String] = {}
## Füllstand und Typ je Rahmen (Rahmen-Instanz -> `FrameStatus`).
var frame_statuses: Dictionary[String, FrameStatus] = {}
## Wie viele Felder des aktiven Rasters in der Fläche eines Rahmens liegen.
var framed_cell_count: int = 0
## Liegt jedes Feld des aktiven Rasters in der Fläche eines Rahmens?
var is_grid_full: bool = false
## Bonus des voll umrahmten Rasters auf alle Werte (0 = nicht voll).
var full_grid_bonus: float = 0.0
## Fester Bonus der Typen mit Bonus je Feld (Weite, Nachwirkung) auf die Werte des Charakters
## (0,2 = +20 %), über alle Rahmen zusammengezählt.
var flat_bonus: StatBlock = StatBlock.new()


## Der Bonus dieser Instanz je Wert; `null` = kein Rahmenbonus.
func get_stat_bonus(instance_id: String) -> StatBlock:
	return item_bonuses.get(instance_id, null)
