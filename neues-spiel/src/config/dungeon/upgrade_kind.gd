class_name UpgradeKind
extends RefCounted
## Die Art einer Level-up-Option für die Auswahl (neu, ohne Vorbild in der Referenz): Der Spieler
## soll auf einen Blick sehen, ob er etwas Neues bekommt, eine Fähigkeit umbaut oder nur eine Zahl
## erhöht. Jeder Effekt nennt seine Art selbst (`AbilityUpgradeEffect.get_kind`).

enum Kind {
	## Schaltet eine neue Fähigkeit frei.
	NEW_ABILITY,
	## Verändert, wie eine Fähigkeit wirkt (mehr Projektile, Durchschlag, Explosion, Ring, Meteore).
	IMPROVEMENT,
	## Erhöht nur einen Wert (Schaden, Abklingzeit, Radius).
	STAT_BOOST,
}
