class_name SelfBurnRule
extends PassiveRuleDef
## Selbstbrand (PRD Boss-Ressourcen und Unikate 5.4, Preis des Glutträgers): Die Figur verliert je
## Sekunde einen Anteil ihres maximalen Lebens (`PlayerVitals.tick`). Kein Treffer: an der Barriere
## vorbei, ohne Treffer-Effekte, ohne die Wartezeit der Barriere neu zu setzen, auch während der
## Unverwundbarkeit. Nie tödlich: Bei 1 Leben hört er auf. Mit Geisterhaut rechnet er mit dem Leben
## ohne Geisterhaut und die Barriere zahlt, bis sie leer ist. Regeneration und Lebensraub wirken
## normal dagegen. Der Anteil ist fest (Annahme A5: unabhängig von der Qualität des Stücks).

@export_group("Brand")
## So viel des maximalen Lebens geht je Sekunde verloren, als Anteil (0,015 = 1,5 %).
@export var life_share_per_s: float = 0.015


## Die Anteile aller Selbstbrand-Regeln in `rules` zusammen (0 = kein Brand).
static func total_share(rules: Array[PassiveRuleDef]) -> float:
	var share := 0.0
	for rule in rules:
		if rule is SelfBurnRule:
			share += (rule as SelfBurnRule).life_share_per_s
	return share


func validate() -> Array[String]:
	if not (life_share_per_s > 0.0 and life_share_per_s < 1.0):
		return (
			["life_share_per_s muss zwischen 0 und 1 liegen (ist %s)." % life_share_per_s]
			as Array[String]
		)
	return []
