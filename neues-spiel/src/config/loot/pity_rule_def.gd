class_name PityRuleDef
extends Resource
## Eine Regel des Pech-Ausgleichs (PRD_Beute_Fortschrittskette 5): Nach `guarantee_after`
## Versuchen ohne Treffer ist der nächste Versuch garantiert. Steht in `pity_rules.tres`; Einträge
## einer Beute-Tabelle verweisen über `LootEntryDef.pity_key` auf sie.

## Eindeutiger Schlüssel, z. B. "crypt_iron_elite" (Eisenerz von Elites in der Krypta).
@export var key: String = ""
## Nach so vielen Versuchen ohne Treffer ist der nächste garantiert. Beispiel: 60 = spätestens der
## 61. Elite bringt Eisen.
@export var guarantee_after: int = 60
## Bleibt der Zähler über Läufe hinweg erhalten (im Spielstand)? Aus = nur für den laufenden Lauf.
@export var persistent: bool = true


## Prüft sich selbst (Regel 8).
func validate() -> Array[String]:
	var problems: Array[String] = []
	if key.is_empty():
		problems.append("key fehlt.")
	if guarantee_after < 1:
		problems.append("guarantee_after muss mindestens 1 sein (ist %d)." % guarantee_after)
	return problems
