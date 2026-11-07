class_name ArtworkEffectPoolEntry
extends Resource
## Ein Eintrag im Effekt-Pool: ein Kunstwerk-Effekt und sein Gewicht bei der Ziehung.

## Der Effekt.
@export var effect: ArtworkEffectDef
## Gewicht bei der Ziehung. Die Wahrscheinlichkeit ist Gewicht geteilt durch die Summe aller
## Gewichte; bei lauter 1 ist jeder Effekt gleich wahrscheinlich.
@export var weight: int = 1
