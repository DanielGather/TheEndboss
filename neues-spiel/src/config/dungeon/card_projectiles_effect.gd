class_name CardProjectilesEffect
extends AdditionalProjectilesEffect
## Mechanik-Karte Mehrfachschuss (PRD Karten, Builds und Entwicklungen 7): ein Geschoss mehr je
## Wurf, für jeden Zauber mit Geschossen (nicht nur den Feuerball). Wirkt wie die Rune, nur der Text
## nennt Geschosse statt Feuerbälle.


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_extra_projectiles(count)
