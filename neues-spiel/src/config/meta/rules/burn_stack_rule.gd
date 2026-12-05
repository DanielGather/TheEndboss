class_name BurnStackRule
extends PassiveRuleDef
## Kernregel Scheiterhaufen (Pyromant, PRD Berufungen und Passivbaum 4.2): Brand stapelt ohne
## Obergrenze. Jeder Feuer-Treffer an einem brennenden Gegner addiert seinen Brandschaden je Takt
## zum laufenden Brand, statt nur den stärkeren zu behalten; erlischt der Brand, ist alles weg. Es
## bleibt eine Zahl je Gegner (`EnemyBurn.damage_per_tick`), keine Liste von Bränden. Quelle,
## Lebensraub und Farbe bleiben die des Brands, der zuerst brannte. Keine eigenen Werte.
