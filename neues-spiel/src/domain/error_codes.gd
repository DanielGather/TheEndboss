class_name ErrorCodes
extends RefCounted
## Alle Fehlercodes an einer Stelle (Regel 6). Der Wert ist immer gleich dem Namen, damit der
## Code im Log und im Spielstand stabil bleibt. Codes aus dem Referenzprojekt (TheIdle) werden
## 1:1 übernommen. Ein neuer Code kommt in der Phase dazu, die ihn zum ersten Mal erzeugt.

# Rezepte (eligibility.ts)
const RECIPE_LEVEL_TOO_LOW: String = "RECIPE_LEVEL_TOO_LOW"
const RECIPE_MISSING_MATERIALS: String = "RECIPE_MISSING_MATERIALS"
