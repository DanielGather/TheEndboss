class_name GoldOrbLootConfig
extends ExpOrbLootConfig
## Die Gold-Kugel der Goldader (PRD Barriere/Schwarzglut/Verderben 6.5): Sie fällt und fliegt wie
## ein EXP-Orb (Bild, Größe, Aufnahme, Bewegung und Obergrenze aus der Basis; über der Obergrenze
## nimmt eine neue Kugel das Gold der ältesten mit, damit nichts verloren geht). Dazu der Wert je
## Kugel, der mit der Dungeon-Stufe wächst. Steht als Sub-Resource in der `RuneCorruptionConfig`.

@export_group("Gold")
## Gold je Kugel auf Stufe 1 (mindestens 1). Beispiel: 3.
@export var gold_per_orb: int = 3
## So viel Gold mehr je Kugel für jede Dungeon-Stufe über 1 (mindestens 0). Beispiel: 1.
@export var gold_per_orb_per_tier: int = 1


## Gold je Kugel auf dieser Dungeon-Stufe (ab 1).
func get_gold_per_orb(tier: int) -> int:
	return gold_per_orb + gold_per_orb_per_tier * maxi(0, tier - 1)


func validate() -> Array[String]:
	var problems := super()
	if gold_per_orb < 1:
		problems.append("gold_per_orb muss mindestens 1 sein (ist %d)." % gold_per_orb)
	if gold_per_orb_per_tier < 0:
		problems.append(
			"gold_per_orb_per_tier darf nicht negativ sein (ist %d)." % gold_per_orb_per_tier
		)
	return problems
