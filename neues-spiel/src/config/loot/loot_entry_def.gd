class_name LootEntryDef
extends ItemDropDef
## Ein Eintrag einer Beute-Tabelle (`LootTableDef`, PRD_Beute_Fortschrittskette 4.1): Item, Chance
## in Prozent und Mengenbereich wie ein Gegner-Drop (`ItemDropDef`), dazu die Stufen, auf denen er
## gilt, sein Gewicht in der Auswahl-Gruppe und der Schlüssel des Pech-Ausgleichs. Eine eigene
## Klasse statt neuer Felder an `ItemDropDef`, weil die Gegner-Drops (`EnemyDrops`) diese Felder
## nicht kennen; ein Feld, das dort still nichts täte, gäbe es so gar nicht erst. Welche Felder
## gelten, sagt die Gruppe: garantiert nur Item und Menge, unabhängig zusätzlich die Chance (und
## `pity_key`), Auswahl zusätzlich das Gewicht. Die Stufen gelten in allen Gruppen.

@export_group("Stufe")
## Ab dieser Dungeon-Stufe gilt der Eintrag (1 = immer). Beispiel: 3 = Eisen erst ab Stufe 3.
@export var min_tier: int = 1
## Bis zu dieser Stufe gilt der Eintrag, sie eingeschlossen (0 = ohne Obergrenze).
@export var max_tier: int = 0

@export_group("Auswahl")
## Gewicht in der Auswahl-Gruppe der Tabelle, nur relativ zu den anderen Einträgen dort (85 und 15
## = 85 % und 15 %). 0 = wird nie gezogen. In den anderen Gruppen ohne Bedeutung.
@export var weight: float = 1.0

@export_group("Pech-Ausgleich")
## Schlüssel einer Regel in `pity_rules.tres` (z. B. "crypt_iron_elite"): Nach so vielen
## Fehlversuchen fällt der Eintrag sicher. Leer = kein Pech-Ausgleich. Nur bei unabhängigen
## Einträgen.
@export var pity_key: String = ""


## Gilt der Eintrag auf dieser Dungeon-Stufe?
func is_active_on_tier(tier: int) -> bool:
	return tier >= min_tier and (max_tier == 0 or tier <= max_tier)


## Prüft sich selbst (Regel 8): die Prüfungen eines Gegner-Drops, dann Stufen und Gewicht. Ob das
## Item und der Schlüssel existieren, prüft der Inhalt, der die Tabelle nutzt.
func validate() -> Array[String]:
	var problems: Array[String] = super()
	if min_tier < 1:
		problems.append("min_tier muss mindestens 1 sein (ist %d)." % min_tier)
	if max_tier != 0 and max_tier < min_tier:
		problems.append(
			(
				"max_tier (%d) muss 0 (ohne Grenze) oder mindestens min_tier (%d) sein."
				% [max_tier, min_tier]
			)
		)
	problems.append_array(ConfigChecks.find_non_negative_problems("weight", weight))
	return problems
