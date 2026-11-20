class_name ChestTier
extends RefCounted
## Die Stufen der Truhen (PRD_Beute_Fortschrittskette 8): Bronze, Silber, Gold. Alle Stufen nutzen
## dasselbe Bild; die Stufe zeigt sich am Leuchten (`ChestPickupConfig.get_glow_color`).

enum Tier { BRONZE, SILVER, GOLD }
