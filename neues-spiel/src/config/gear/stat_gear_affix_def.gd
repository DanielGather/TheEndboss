class_name StatGearAffixDef
extends GearAffixDef
## Ein Affix, der einen Charakterwert gibt (Leben, Kritische Trefferchance, Barriere ...). Die
## Bereiche stehen in der Einheit des Charakterwerts: Anteile als Dezimalzahl (0,02 = 2 %), alles
## andere als Zahl. Nur ein solcher Affix kann Grundwert eines Stücks sein.

@export_group("Charakterwert")
## Welchen Charakterwert das Stück bekommt.
@export var stat_key: Stats.StatKey = Stats.StatKey.MAX_HP
